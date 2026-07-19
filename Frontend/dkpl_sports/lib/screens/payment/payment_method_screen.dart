import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../services/api_client.dart';
import 'payment_webview_screen.dart';

class PaymentMethodScreen extends StatefulWidget {
  final String orderId;
  final double total;

  const PaymentMethodScreen({super.key, required this.orderId, required this.total});

  @override
  State<PaymentMethodScreen> createState() => _PaymentMethodScreenState();
}

class _PaymentMethodScreenState extends State<PaymentMethodScreen> {
  String _selected = 'cod';
  bool _isLoading = false;

  static const _methods = [
    {'key': 'cod', 'label': 'Thanh toán khi nhận hàng (COD)', 'icon': Icons.local_shipping_outlined},
    {'key': 'vnpay', 'label': 'VNPay', 'icon': Icons.credit_card_outlined},
    {'key': 'momo', 'label': 'Ví MoMo', 'icon': Icons.account_balance_wallet_outlined},
  ];

  String _formatVnd(double amount) {
    final parts = amount.toInt().toString().split('').reversed.toList();
    final formatted = <String>[];
    for (var i = 0; i < parts.length; i++) {
      if (i > 0 && i % 3 == 0) formatted.add('.');
      formatted.add(parts[i]);
    }
    return '${formatted.reversed.join()}đ';
  }

  Future<void> _confirm() async {
    setState(() => _isLoading = true);
    try {
      final raw = await ApiClient.instance.post('/api/payments/create', {
        'orderId': widget.orderId,
        'provider': _selected,
        'returnUrl': '',
      });
      final data = (raw is Map<String, dynamic>) ? raw : {};
      final result = (data['data'] is Map<String, dynamic>) ? data['data'] as Map<String, dynamic> : {};
      final paymentUrl = result['paymentUrl']?.toString();

      if (mounted) {
        if (_selected == 'cod') {
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Đặt hàng thành công! Thanh toán khi nhận hàng.'), backgroundColor: Colors.green),
          );
        } else if (paymentUrl != null && paymentUrl.isNotEmpty) {
          final success = await Navigator.push<bool>(
            context,
            MaterialPageRoute(builder: (_) => PaymentWebViewScreen(url: paymentUrl, orderId: widget.orderId)),
          );
          if (success == true && mounted) Navigator.pop(context, true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lỗi: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text('Phương thức thanh toán', style: TextStyle(color: AppColors.textDark)),
        iconTheme: const IconThemeData(color: AppColors.textDark),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Tổng tiền', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(_formatVnd(widget.total), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ..._methods.map((method) {
                  final key = method['key'] as String;
                  final label = method['label'] as String;
                  final icon = method['icon'] as IconData;
                  return GestureDetector(
                    onTap: () => setState(() => _selected = key),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _selected == key ? AppColors.primaryBlue : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(icon, color: _selected == key ? AppColors.primaryBlue : AppColors.textLight, size: 28),
                          const SizedBox(width: 16),
                          Expanded(child: Text(label, style: TextStyle(fontWeight: _selected == key ? FontWeight.bold : FontWeight.normal))),
                          if (_selected == key) const Icon(Icons.check_circle, color: AppColors.primaryBlue),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _confirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Xác nhận thanh toán', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
