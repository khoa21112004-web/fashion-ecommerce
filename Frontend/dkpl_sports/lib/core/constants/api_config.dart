import 'package:flutter/foundation.dart';

class ApiConfig {
  ApiConfig._();

  static const String _androidBaseUrl =
      'https://dkpzgg66-7188.asse.devtunnels.ms';
  static const String _localBaseUrl = 'http://192.168.1.4:5111';

  static String get baseUrl {
    if (kIsWeb) {
      return _localBaseUrl;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return _androidBaseUrl;
      default:
        return _localBaseUrl;
    }
  }

  static String resolveUrl(String path) {
    if (path.isEmpty) return path;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }

    final normalized = path.startsWith('/') ? path : '/$path';
    return '$baseUrl$normalized';
  }
}
