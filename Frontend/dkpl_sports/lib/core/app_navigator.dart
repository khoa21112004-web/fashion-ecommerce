import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';

class AppNavigator {
  AppNavigator._();

  static final key = GlobalKey<NavigatorState>();
  static bool _isRedirectingToLogin = false;

  static void goToLogin({String? message}) {
    final navigator = key.currentState;
    final context = key.currentContext;
    if (navigator == null || context == null || _isRedirectingToLogin) return;

    _isRedirectingToLogin = true;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          message ?? 'Tài khoản đã bị khóa. Vui lòng đăng nhập lại.',
        ),
        backgroundColor: Colors.red,
      ),
    );

    navigator.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isRedirectingToLogin = false;
    });
  }
}
