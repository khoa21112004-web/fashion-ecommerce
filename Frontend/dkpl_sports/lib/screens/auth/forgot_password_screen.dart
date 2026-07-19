import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_colors.dart';
import '../../core/widgets/custom_button.dart';
import '../../core/widgets/custom_textfield.dart';
import '../../services/auth_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _step = 0;
  bool _isLoading = false;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      _showError('Vui lòng nhập email hợp lệ.');
      return;
    }

    setState(() => _isLoading = true);
    final result = await LocalAuthService.instance.resetPassword(email);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _showError(result.message);
      return;
    }

    setState(() => _step = 1);
    _showSuccess(result.message);
  }

  Future<void> _verifyCode() async {
    final code = _codeController.text.trim();
    if (code.length != 6) {
      _showError('Vui lòng nhập mã xác nhận gồm 6 số.');
      return;
    }

    setState(() => _isLoading = true);
    final result = await LocalAuthService.instance.verifyResetCode(
      email: _emailController.text.trim(),
      code: code,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _showError(result.message);
      return;
    }

    setState(() => _step = 2);
    _showSuccess(result.message);
  }

  Future<void> _confirmResetPassword() async {
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (newPassword.length < 6) {
      _showError('Mật khẩu mới phải có ít nhất 6 ký tự.');
      return;
    }
    if (newPassword != confirmPassword) {
      _showError('Mật khẩu xác nhận không khớp.');
      return;
    }

    setState(() => _isLoading = true);
    final result = await LocalAuthService.instance.confirmResetPassword(
      email: _emailController.text.trim(),
      code: _codeController.text.trim(),
      newPassword: newPassword,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!result.success) {
      _showError(result.message);
      return;
    }

    _showSuccess(result.message);
    Navigator.pop(context);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.of(context).viewInsets.bottom;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + keyboardInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lock_reset,
                size: 82,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(height: 18),
              const Text(
                'Quên mật khẩu?',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _subtitle,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: AppColors.textLight,
                ),
              ),
              const SizedBox(height: 28),
              _StepIndicator(step: _step),
              const SizedBox(height: 22),
              _buildStepContent(),
            ],
          ),
        ),
      ),
    );
  }

  String get _subtitle {
    switch (_step) {
      case 1:
        return 'Nhập mã gồm 6 số đã được gửi đến ${_emailController.text.trim()}.';
      case 2:
        return 'Mã xác nhận hợp lệ. Hãy tạo mật khẩu mới để đăng nhập lại.';
      default:
        return 'Nhập email đã đăng ký, chúng tôi sẽ gửi mã xác nhận để bạn đặt lại mật khẩu.';
    }
  }

  Widget _buildStepContent() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: CircularProgressIndicator(color: AppColors.primaryBlue),
        ),
      );
    }

    switch (_step) {
      case 1:
        return Column(
          children: [
            _buildCodeField(),
            const SizedBox(height: 14),
            CustomButton(text: 'Xác nhận mã', onPressed: _verifyCode),
            TextButton(
              onPressed: _sendCode,
              child: const Text(
                'Gửi lại mã',
                style: TextStyle(color: AppColors.primaryBlue),
              ),
            ),
          ],
        );
      case 2:
        return Column(
          children: [
            CustomTextField(
              label: 'Mật khẩu mới',
              icon: Icons.lock_outline,
              isPassword: true,
              obscureText: _obscureNewPassword,
              controller: _newPasswordController,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNewPassword ? Icons.visibility_off : Icons.visibility,
                ),
                onPressed: () =>
                    setState(() => _obscureNewPassword = !_obscureNewPassword),
              ),
            ),
            CustomTextField(
              label: 'Xác nhận mật khẩu',
              icon: Icons.lock_outline,
              isPassword: true,
              obscureText: _obscureConfirmPassword,
              controller: _confirmPasswordController,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirmPassword
                      ? Icons.visibility_off
                      : Icons.visibility,
                ),
                onPressed: () => setState(
                  () => _obscureConfirmPassword = !_obscureConfirmPassword,
                ),
              ),
            ),
            const SizedBox(height: 16),
            CustomButton(
              text: 'Đặt lại mật khẩu',
              onPressed: _confirmResetPassword,
            ),
          ],
        );
      default:
        return Column(
          children: [
            CustomTextField(
              label: 'Email',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              controller: _emailController,
            ),
            const SizedBox(height: 16),
            CustomButton(text: 'Gửi mã xác nhận', onPressed: _sendCode),
          ],
        );
    }
  }

  Widget _buildCodeField() {
    return TextField(
      controller: _codeController,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      maxLength: 6,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      style: const TextStyle(
        fontSize: 26,
        fontWeight: FontWeight.w700,
        letterSpacing: 8,
        color: AppColors.textDark,
      ),
      decoration: InputDecoration(
        counterText: '',
        labelText: 'Mã xác nhận',
        prefixIcon: const Icon(
          Icons.verified_user_outlined,
          color: AppColors.primaryBlue,
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.primaryBlue,
            width: 1.5,
          ),
        ),
        labelStyle: const TextStyle(color: AppColors.textLight),
      ),
    );
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;

  const _StepIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(0, 'Email'),
        _line(),
        _dot(1, 'Mã'),
        _line(),
        _dot(2, 'Mật khẩu'),
      ],
    );
  }

  Widget _dot(int index, String label) {
    final active = step >= index;
    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: active ? AppColors.primaryBlue : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? AppColors.primaryBlue : Colors.grey.shade300,
            ),
          ),
          child: Icon(
            active ? Icons.check : Icons.circle,
            size: active ? 18 : 8,
            color: active ? Colors.white : Colors.grey.shade400,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? AppColors.primaryBlue : AppColors.textLight,
          ),
        ),
      ],
    );
  }

  Widget _line() {
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 22),
        color: Colors.grey.shade300,
      ),
    );
  }
}
