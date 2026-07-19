import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/user_session.dart';
import '../../core/widgets/product_image.dart';
import '../../models/model_utils.dart';
import '../../services/api_client.dart';
import '../../services/order_service.dart';
import 'return_request_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  final UserSession _session = UserSession();
  final Set<String> _returnedOrderIds = {};
  bool _returnsLoading = true;

  @override
  void initState() {
    super.initState();
    _loadReturnedOrders();
  }

  String _normalizeStatus(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();
    return status == 'completed' ? 'delivered' : status;
  }

  bool _isDeliveredHistory(Map<String, dynamic> order) {
    final status = _normalizeStatus(
      order['effectiveStatus'] ?? order['status'],
    );
    return status == 'delivered' || status == 'review';
  }

  Future<void> _loadReturnedOrders() async {
    try {
      final list = await ApiClient.instance.getList('/api/returns/me');
      if (!mounted) return;
      setState(() {
        _returnedOrderIds
          ..clear()
          ..addAll(
            list
                .whereType<Map>()
                .map(
                  (item) =>
                      (item['orderId'] ?? item['OrderId'] ?? '').toString(),
                )
                .where((id) => id.isNotEmpty),
          );
        _returnsLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _returnsLoading = false);
    }
  }

  Future<void> _openReturnRequest(Map<String, dynamic> order) async {
    final orderId = (order['id'] ?? '').toString();
    if (orderId.isEmpty) return;

    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ReturnRequestScreen(
          orderId: orderId,
          orderCode: orderId.length >= 8
              ? orderId.substring(0, 8).toUpperCase()
              : orderId,
        ),
      ),
    );

    if (result == true && mounted) {
      setState(() => _returnedOrderIds.add(orderId));
    }
  }

  bool _canRequestReturn(Map<String, dynamic> order) {
    if (_returnsLoading) return false;
    final orderId = (order['id'] ?? '').toString();
    return orderId.isNotEmpty && !_returnedOrderIds.contains(orderId);
  }

  @override
  Widget build(BuildContext context) {
    final uid = _session.uid;
    if (uid == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Vui lòng đăng nhập để xem lịch sử mua hàng.',
            style: TextStyle(color: AppColors.textLight),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Lịch sử mua hàng',
          style: TextStyle(color: AppColors.textDark),
        ),
        iconTheme: const IconThemeData(color: AppColors.textDark),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: LocalOrderService.instance.getOrders(uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          final orders = (snapshot.data ?? [])
              .where(_isDeliveredHistory)
              .toList();
          if (orders.isEmpty) {
            return const Center(
              child: Text(
                'Chưa có đơn hàng đã giao.',
                style: TextStyle(color: AppColors.textLight),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final items = (order['items'] as List?) ?? [];
              final first = items.isNotEmpty ? items.first : null;
              final status = _normalizeStatus(
                order['effectiveStatus'] ?? order['status'],
              );

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(.05),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: first == null
                              ? const Icon(Icons.inventory_2_outlined)
                              : ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: ProductImage(
                                    src: first['image'],
                                    fit: BoxFit.contain,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Đơn #${order['id'] ?? ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${items.length} sản phẩm',
                                style: const TextStyle(
                                  color: AppColors.textLight,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                ModelUtils.formatVnd(
                                  (order['total'] as num?) ?? 0,
                                ),
                                style: const TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _statusChip(status),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child:
                          _returnedOrderIds.contains(
                            (order['id'] ?? '').toString(),
                          )
                          ? _returnRequestedChip()
                          : OutlinedButton.icon(
                              onPressed: _canRequestReturn(order)
                                  ? () => _openReturnRequest(order)
                                  : null,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange,
                                side: const BorderSide(color: Colors.orange),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 16,
                              ),
                              label: const Text('Đổi / Trả hàng'),
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _statusChip(String status) {
    String label = 'Chờ xác nhận';
    Color color = Colors.orange;

    if (status == 'shipping') {
      label = 'Đang giao';
      color = Colors.blue;
    } else if (status == 'delivered') {
      label = 'Đã giao';
      color = Colors.green;
    } else if (status == 'review') {
      label = 'Đã giao';
      color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _returnRequestedChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange.withOpacity(.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.hourglass_top_rounded, size: 14, color: Colors.orange),
          SizedBox(width: 6),
          Text(
            'Đã gửi yêu cầu đổi/trả',
            style: TextStyle(
              color: Colors.orange,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
