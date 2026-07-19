import 'package:shared_preferences/shared_preferences.dart';

import '../core/user_session.dart';
import 'api_client.dart';
import 'secure_storage_service.dart';

class LocalAuthResult {
  final bool success;
  final String message;

  LocalAuthResult({required this.success, required this.message});
}

class LocalAuthService {
  LocalAuthService._();
  static final LocalAuthService instance = LocalAuthService._();

  static const String _sessionUserIdKey = 'session_user_id';

  final ApiClient _api = ApiClient.instance;
  final SecureStorageService _storage = SecureStorageService.instance;

  bool _isValidEmail(String email) {
    return RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    ).hasMatch(email);
  }

  bool _isValidPhone(String phone) {
    return RegExp(r'^[0-9]{10}$').hasMatch(phone);
  }

  Future<LocalAuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final raw = await _api.post('/api/auth/login', {
        'email': email.trim().toLowerCase(),
        'password': password,
      }, withAuth: false);

      final data = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
      final success = data['success'] == true;
      final user = (data['user'] is Map<String, dynamic>)
          ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
          : <String, dynamic>{};

      if (!success || user.isEmpty) {
        return LocalAuthResult(
          success: false,
          message: (data['message'] ?? 'Email hoặc mật khẩu không chính xác')
              .toString(),
        );
      }

      final isActive = (user['isActive'] as bool?) ?? true;
      if (!isActive) {
        return LocalAuthResult(
          success: false,
          message: 'Tài khoản của bạn đã bị khóa.',
        );
      }

      await _saveSession(data, user);
      return LocalAuthResult(
        success: true,
        message: (data['message'] ?? 'Đăng nhập thành công').toString(),
      );
    } catch (e) {
      return LocalAuthResult(
        success: false,
        message: e.toString().replaceFirst("Exception: ", ""),
      );
    }
  }

  Future<LocalAuthResult> register({
    required String email,
    required String password,
    required String name,
    required String phone,
  }) async {
    try {
      final normalizedEmail = email.trim().toLowerCase();
      if (!_isValidEmail(normalizedEmail)) {
        return LocalAuthResult(
          success: false,
          message: 'Email không đúng định dạng.',
        );
      }

      final normalizedPhone = phone.trim();
      if (!_isValidPhone(normalizedPhone)) {
        return LocalAuthResult(success: false, message: 'SĐT không hợp lệ.');
      }

      final raw = await _api.post('/api/auth/register', {
        'fullName': name,
        'email': normalizedEmail,
        'password': password,
        'phone': normalizedPhone,
      }, withAuth: false);

      final data = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
      final success = data['success'] == true;
      final user = (data['user'] is Map<String, dynamic>)
          ? Map<String, dynamic>.from(data['user'] as Map<String, dynamic>)
          : <String, dynamic>{};

      if (!success || user.isEmpty) {
        return LocalAuthResult(
          success: false,
          message: (data['message'] ?? 'Đăng ký thất bại').toString(),
        );
      }

      await _saveSession(data, user);
      return LocalAuthResult(
        success: true,
        message: (data['message'] ?? 'Đăng ký thành công').toString(),
      );
    } catch (e) {
      return LocalAuthResult(
        success: false,
        message:
            'Đăng ký thất bại: ${e.toString().replaceFirst("Exception: ", "")}',
      );
    }
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken != null && refreshToken.isNotEmpty) {
        await _api.post('/api/auth/logout', {'refreshToken': refreshToken});
      }
    } catch (_) {}

    UserSession().clearUser();
    await _storage.clearTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);
  }

  Future<LocalAuthResult> resetPassword(String email) async {
    try {
      final raw = await _api.post('/api/auth/forgot-password', {
        'email': email.trim().toLowerCase(),
      }, withAuth: false);
      final data = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
      return LocalAuthResult(
        success: data['success'] == true,
        message: (data['message'] ?? 'Mã xác nhận đã được gửi đến email.')
            .toString(),
      );
    } catch (e) {
      return LocalAuthResult(
        success: false,
        message: e.toString().replaceFirst("Exception: ", ""),
      );
    }
  }

  Future<LocalAuthResult> verifyResetCode({
    required String email,
    required String code,
  }) async {
    try {
      final raw = await _api.post('/api/auth/verify-reset-code', {
        'email': email.trim().toLowerCase(),
        'code': code.trim(),
      }, withAuth: false);
      final data = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
      return LocalAuthResult(
        success: data['success'] == true,
        message: (data['message'] ?? 'Mã xác nhận hợp lệ.').toString(),
      );
    } catch (e) {
      return LocalAuthResult(
        success: false,
        message: e.toString().replaceFirst("Exception: ", ""),
      );
    }
  }

  Future<LocalAuthResult> confirmResetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    try {
      final raw = await _api.post('/api/auth/reset-password', {
        'email': email.trim().toLowerCase(),
        'code': code.trim(),
        'newPassword': newPassword,
      }, withAuth: false);
      final data = (raw is Map<String, dynamic>) ? raw : <String, dynamic>{};
      return LocalAuthResult(
        success: data['success'] == true,
        message: (data['message'] ?? 'Đặt lại mật khẩu thành công.').toString(),
      );
    } catch (e) {
      return LocalAuthResult(
        success: false,
        message: e.toString().replaceFirst("Exception: ", ""),
      );
    }
  }

  Future<void> updateUserFields({
    required String uid,
    required Map<String, dynamic> fields,
  }) async {
    await _api.put('/api/users/$uid', fields);
    UserSession().updateUser(fields);
  }

  Future<bool> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString(_sessionUserIdKey);
    if (uid == null || uid.trim().isEmpty) return false;

    final token = await _storage.getAccessToken();
    if (token == null || token.isEmpty) return false;

    try {
      final data = await _api.getMap('/api/users/$uid');
      if (data.isEmpty) return false;
      final isActive = (data['isActive'] as bool?) ?? true;
      if (!isActive) {
        await logout();
        return false;
      }
      UserSession().saveUser(data);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _saveSession(
    Map<String, dynamic> response,
    Map<String, dynamic> user,
  ) async {
    final accessToken = response['accessToken']?.toString() ?? '';
    final refreshToken = response['refreshToken']?.toString() ?? '';
    if (accessToken.isNotEmpty) {
      await _storage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    }
    UserSession().saveUser(user);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sessionUserIdKey, (user['id'] ?? '').toString());
  }
}
