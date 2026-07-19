import 'dart:io';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/constants/api_config.dart';
import '../core/user_session.dart';
import 'secure_storage_service.dart';
import 'api_client.dart';

class ProfileService {
  ProfileService._();
  static final ProfileService instance = ProfileService._();

  final ApiClient _api = ApiClient.instance;
  final SecureStorageService _storage = SecureStorageService.instance;

  Future<String?> updateProfile(Map<String, dynamic> dataToUpdate) async {
    try {
      final uid = UserSession().uid;
      if (uid == null || uid.isEmpty) return 'Chưa đăng nhập.';

      await _api.put('/api/users/$uid', dataToUpdate);
      UserSession().updateUser(dataToUpdate);
      return null;
    } catch (e) {
      return 'Lỗi cập nhật: $e';
    }
  }

  Future<String?> uploadAvatar(File imageFile) async {
    try {
      final uid = UserSession().uid;
      if (uid == null || uid.isEmpty) return 'Chưa đăng nhập.';

      final token = await _storage.getAccessToken();
      if (token == null || token.isEmpty) return 'Phiên đăng nhập đã hết hạn.';

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/users/$uid/avatar');
      final req = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(await http.MultipartFile.fromPath('avatar', imageFile.path));

      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final parsed = jsonDecode(res.body);
        final avatarRaw = parsed is Map<String, dynamic>
            ? parsed['avatar']?.toString()
            : null;
        final avatar = avatarRaw == null
            ? null
            : ApiConfig.resolveUrl(avatarRaw);

        if (avatar != null && avatar.isNotEmpty) {
          UserSession().updateUser({'avatar': avatar});
        }
        return null;
      }

      String detail = '';
      try {
        final parsedErr = jsonDecode(res.body);
        if (parsedErr is Map<String, dynamic>) {
          detail = (parsedErr['detail'] ?? parsedErr['message'] ?? '').toString();
        }
      } catch (_) {}
      if (detail.isEmpty) {
        detail = res.body;
      }
      return 'Upload ảnh thất bại: ${res.statusCode}${detail.isNotEmpty ? ' - $detail' : ''}';
    } catch (e) {
      return 'Upload ảnh thất bại: $e';
    }
  }
}
