import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/voucher_model.dart';
import '../../services/voucher_service.dart';
import '../../models/model_utils.dart';

class VoucherScreen extends StatefulWidget {
  const VoucherScreen({super.key});

  @override
  State<VoucherScreen> createState() => _VoucherScreenState();
}

class _VoucherScreenState extends State<VoucherScreen> {
  bool _isLoading = false;
  List<VoucherModel> _vouchers = [];

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    setState(() => _isLoading = true);
    try {
      final list = await VoucherService.instance.getAllVouchers();
      if (mounted) {
        setState(() {
          _vouchers = list;
        });
      }
    } catch (e) {
      debugPrint("Lỗi tải voucher: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Kho Voucher',
          style: TextStyle(color: AppColors.textDark),
        ),
        iconTheme: const IconThemeData(color: AppColors.textDark),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            )
          : _vouchers.isEmpty
          ? const Center(child: Text("Không có mã giảm giá nào."))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _vouchers.length,
              itemBuilder: (context, index) {
                final v = _vouchers[index];
                return _VoucherCard(voucher: v);
              },
            ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  final VoucherModel voucher;
  const _VoucherCard({required this.voucher});

  @override
  Widget build(BuildContext context) {
    const active = true;
    final bool isPercent = voucher.discount <= 100;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? AppColors.primaryBlue : Colors.grey.shade300,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: active
                  ? AppColors.primaryBlue.withOpacity(.1)
                  : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              Icons.confirmation_number_outlined,
              color: active ? AppColors.primaryBlue : Colors.grey,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  voucher.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: active ? AppColors.textDark : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  voucher.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: active ? AppColors.textLight : Colors.grey.shade500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Giảm ${isPercent ? '${voucher.discount}%' : ModelUtils.formatVnd(voucher.discount)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: active ? Colors.red.shade400 : Colors.grey.shade500,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: active ? AppColors.primaryBlue : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              voucher.code,
              style: TextStyle(
                color: active ? Colors.white : Colors.grey.shade700,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
