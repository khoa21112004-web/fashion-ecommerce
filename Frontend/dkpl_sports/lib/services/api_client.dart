import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_navigator.dart';
import '../core/constants/api_config.dart';
import '../core/user_session.dart';
import 'secure_storage_service.dart';

class ApiClient {
  ApiClient._();

  static final ApiClient instance = ApiClient._();
  static const _timeout = Duration(seconds: 12);

  final _storage = SecureStorageService.instance;
  static const String _sessionUserIdKey = 'session_user_id';

  // Được set bởi AuthService sau khi login/refresh để tránh vòng lặp
  bool _isRefreshing = false;

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    return Uri.parse(
      '${ApiConfig.baseUrl}$normalized',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);
  }

  Future<Map<String, String>> _headers({bool withAuth = true}) async {
    final base = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth) {
      final token = await _storage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        base['Authorization'] = 'Bearer $token';
      }
    }
    return base;
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? query,
  }) async {
    final data = await get(path, query: query);
    if (data is List<dynamic>) return data;
    if (data is Map<String, dynamic> && data['data'] is List) {
      return data['data'];
    }
    return const [];
  }

  Future<Map<String, dynamic>> getMap(
    String path, {
    Map<String, String>? query,
  }) async {
    final data = await get(path, query: query);
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map<String, dynamic>) {
        return data['data'] as Map<String, dynamic>;
      }
      return data;
    }
    return <String, dynamic>{};
  }

  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    final res = await http
        .get(_uri(path, query), headers: await _headers())
        .timeout(_timeout);
    return _handleResponse(res, () => get(path, query: query));
  }

  Future<dynamic> post(
    String path,
    Map<String, dynamic> body, {
    bool withAuth = true,
  }) async {
    final res = await http
        .post(
          _uri(path),
          headers: await _headers(withAuth: withAuth),
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    return _handleResponse(res, () => post(path, body, withAuth: withAuth));
  }

  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    final res = await http
        .put(_uri(path), headers: await _headers(), body: jsonEncode(body))
        .timeout(_timeout);
    return _handleResponse(res, () => put(path, body));
  }

  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    final res = await http
        .patch(_uri(path), headers: await _headers(), body: jsonEncode(body))
        .timeout(_timeout);
    return _handleResponse(res, () => patch(path, body));
  }

  Future<void> delete(String path) async {
    final res = await http
        .delete(_uri(path), headers: await _headers())
        .timeout(_timeout);
    _decodeRaw(res, allowEmpty: true);
  }

  // Xử lý 401: thử refresh rồi retry 1 lần
  Future<dynamic> _handleResponse(
    http.Response res,
    Future<dynamic> Function() retry,
  ) async {
    if (res.statusCode == 401 && !_isRefreshing) {
      final refreshed = await _tryRefresh();
      if (refreshed) return retry();
    }
    return _decodeRaw(res);
  }

  Future<bool> _tryRefresh() async {
    _isRefreshing = true;
    try {
      final refreshToken = await _storage.getRefreshToken();
      final accessToken = await _storage.getAccessToken();
      if (refreshToken == null || refreshToken.isEmpty) return false;

      final res = await http
          .post(
            _uri('/api/auth/refresh'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({
              'accessToken': accessToken ?? '',
              'refreshToken': refreshToken,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode >= 200 && res.statusCode < 300) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final newAccess = data['accessToken']?.toString() ?? '';
        final newRefresh = data['refreshToken']?.toString() ?? '';
        if (newAccess.isNotEmpty) {
          await _storage.saveTokens(
            accessToken: newAccess,
            refreshToken: newRefresh,
          );
          return true;
        }
      }
      // Refresh thất bại → xóa token, app sẽ redirect về Login
      await _storage.clearTokens();
      return false;
    } catch (_) {
      await _storage.clearTokens();
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  dynamic _decodeRaw(http.Response res, {bool allowEmpty = false}) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (allowEmpty || res.body.trim().isEmpty) return null;
      return jsonDecode(res.body);
    }

    final body = res.body.trim();
    String message = 'HTTP ${res.statusCode}';
    if (body.isNotEmpty) {
      try {
        final parsed = jsonDecode(body);
        if (parsed is Map<String, dynamic>) {
          message = (parsed['message'] ?? parsed['title'] ?? body).toString();
        } else {
          message = body;
        }
      } catch (_) {
        message = body;
      }
    }
    if (res.statusCode == 403 && _isAccountLockedMessage(message)) {
      unawaited(_forceLogoutForLockedAccount(message));
    }

    throw Exception(message);
  }

  bool _isAccountLockedMessage(String message) {
    final normalized = message.toLowerCase();
    return normalized.contains('khóa') ||
        normalized.contains('khoa') ||
        normalized.contains('bị khóa') ||
        normalized.contains('bi khoa');
  }

  Future<void> _forceLogoutForLockedAccount(String message) async {
    UserSession().clearUser();
    await _storage.clearTokens();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_sessionUserIdKey);
    AppNavigator.goToLogin(message: message);
  }
}
