import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/user_session.dart';
import '../../core/widgets/product_image.dart';
import '../../models/model_utils.dart';
import '../../screens/reviews/write_review_screen.dart';
import '../../services/order_service.dart';
import '../../services/review_refresh_bus.dart';

class OrderStatusScreen extends StatefulWidget {
  final String status;
  final String title;

  const OrderStatusScreen({
    super.key,
    required this.status,
    required this.title,
  });

  @override
  State<OrderStatusScreen> createState() => _OrderStatusScreenState();
}

class _OrderStatusScreenState extends State<OrderStatusScreen> {
  final UserSession _session = UserSession();
  Future<List<Map<String, dynamic>>>? _ordersFuture;
  final Set<String> _cancellingOrderIds = {};

  String _itemProductId(Map<String, dynamic> item) {
    return (item['productId'] ?? item['ProductId'] ?? '').toString();
  }

  String _itemName(Map<String, dynamic> item) {
    return (item['name'] ?? item['productName'] ?? item['ProductName'] ?? '')
        .toString();
  }

  String _normalizeStatus(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();
    switch (status) {
      case 'completed':
        return 'delivered';
      default:
        return status;
    }
  }

  @override
  void initState() {
    super.initState();
    _reloadOrders();
    ReviewRefreshBus.tick.addListener(_handleRefreshBus);
  }

  @override
  void dispose() {
    ReviewRefreshBus.tick.removeListener(_handleRefreshBus);
    super.dispose();
  }

  void _handleRefreshBus() {
    _reloadOrders();
  }

  void _reloadOrders() {
    final uid = _session.uid;
    if (uid == null) return;
    setState(() {
      _ordersFuture = LocalOrderService.instance.getOrders(uid);
    });
  }

  Future<void> _openReturnRequest(Map<String, dynamic> order) async {}

  bool _canCancelOrder(Map<String, dynamic> order) {
    return widget.status == 'pending' &&
        _normalizeStatus(order['status']) == 'pending';
  }

  Future<void> _cancelOrder(Map<String, dynamic> order) async {
    final uid = _session.uid;
    final orderId = (order['id'] ?? '').toString();
    if (uid == null ||
        orderId.isEmpty ||
        _cancellingOrderIds.contains(orderId)) {
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hủy đơn hàng'),
        content: const Text(
          'Bạn chỉ có thể hủy khi đơn còn chờ xác nhận. Xác nhận hủy đơn này?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Không'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hủy đơn', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    setState(() => _cancellingOrderIds.add(orderId));
    try {
      await LocalOrderService.instance.cancelOrder(uid: uid, orderId: orderId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đã hủy đơn hàng.'),
          backgroundColor: Colors.green,
        ),
      );
      _reloadOrders();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _cancellingOrderIds.remove(orderId));
      }
    }
  }

  Future<void> _openWriteReview({
    required Map<String, dynamic> order,
    required Map<String, dynamic> item,
  }) async {
    final productId = _itemProductId(item);
    final orderId = (order['id'] ?? '').toString();
    final productName = _itemName(item);

    if (productId.isEmpty || orderId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không tìm thấy thông tin sản phẩm để đánh giá.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WriteReviewScreen(
          productId: productId,
          productName: productName,
          orderId: orderId,
        ),
      ),
    );

    if (created == true) {
      _reloadOrders();
    }
  }

  bool _canReviewOrderItem(
    Map<String, dynamic> order,
    Map<String, dynamic> item,
  ) {
    final status = _normalizeStatus(order['status']);
    final productId = _itemProductId(item);
    final isReviewed = ModelUtils.readBool(item['isReviewed']);

    if (productId.isEmpty || isReviewed) return false;
    return status == 'delivered' || status == 'review';
  }

  bool _matchesStatus(Map<String, dynamic> order) {
    final status = _normalizeStatus(order['status']);

    if (widget.status == 'review') {
      return ModelUtils.readBool(order['showInReviewStatus']);
    }

    if (widget.status == 'delivered') {
      return status == 'delivered' || status == 'review';
    }

    return status == widget.status;
  }

  @override
  Widget build(BuildContext context) {
    final uid = _session.uid;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.title,
          style: const TextStyle(color: AppColors.textDark),
        ),
        iconTheme: const IconThemeData(color: AppColors.textDark),
      ),
      body: uid == null
          ? const Center(
              child: Text(
                'Vui lòng đăng nhập để xem đơn hàng.',
                style: TextStyle(color: AppColors.textLight),
              ),
            )
          : FutureBuilder<List<Map<String, dynamic>>>(
              future: _ordersFuture,
              builder: (context, snapshot) {
                final orders = (snapshot.data ?? [])
                    .where(_matchesStatus)
                    .toList();

                if (snapshot.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  );
                }

                if (orders.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 48,
                            color: AppColors.textLight,
                          ),
                          SizedBox(height: 12),
                          Text(
                            'Chưa có đơn hàng ở trạng thái này.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textLight),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Hãy đặt hàng để trải nghiệm dịch vụ tốt nhất từ DKPL Sports.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textLight),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final items = (order['items'] as List?) ?? [];

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Đơn #${order['id']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          ...items
                              .whereType<Map>()
                              .where((rawItem) {
                                if (widget.status != 'review') return true;
                                return !ModelUtils.readBool(
                                  rawItem['isReviewed'],
                                );
                              })
                              .map((rawItem) {
                                final item = Map<String, dynamic>.from(rawItem);
                                final canReview = _canReviewOrderItem(
                                  order,
                                  item,
                                );
                                final isReviewed = ModelUtils.readBool(
                                  item['isReviewed'],
                                );
                                final itemImage = (item['image'] ?? '')
                                    .toString();

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 54,
                                        height: 54,
                                        decoration: BoxDecoration(
                                          color: AppColors.background,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          child: ProductImage(
                                            src: itemImage,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              _itemName(item),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'x${item['quantity']}  •  ${ModelUtils.formatVnd((item['price'] as num?) ?? 0)}',
                                              style: const TextStyle(
                                                color: AppColors.textLight,
                                                fontSize: 12,
                                              ),
                                            ),
                                            if ((item['size'] ?? '')
                                                .toString()
                                                .isNotEmpty) ...[
                                              const SizedBox(height: 4),
                                              Text(
                                                'Size: ${item['size']}',
                                                style: const TextStyle(
                                                  color: AppColors.textLight,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 8),
                                            if (isReviewed &&
                                                widget.status != 'review')
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 6,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.green
                                                      .withValues(alpha: .1),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        999,
                                                      ),
                                                ),
                                                child: const Text(
                                                  'Đã đánh giá',
                                                  style: TextStyle(
                                                    color: Colors.green,
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              )
                                            else if (canReview)
                                              OutlinedButton.icon(
                                                onPressed: () =>
                                                    _openWriteReview(
                                                      order: order,
                                                      item: item,
                                                    ),
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      AppColors.primaryBlue,
                                                  side: const BorderSide(
                                                    color:
                                                        AppColors.primaryBlue,
                                                  ),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12,
                                                        ),
                                                  ),
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 10,
                                                      ),
                                                ),
                                                icon: const Icon(
                                                  Icons.rate_review_outlined,
                                                  size: 16,
                                                ),
                                                label: const Text(
                                                  'Đánh giá ngay',
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                          const SizedBox(height: 10),
                          Text(
                            'Địa chỉ: ${order['address']}',
                            style: const TextStyle(
                              color: AppColors.textLight,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Thanh toán: ${order['paymentMethod']}',
                            style: const TextStyle(
                              color: AppColors.textLight,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Tổng: ${ModelUtils.formatVnd((order['total'] as num?) ?? 0)}',
                            style: const TextStyle(
                              color: AppColors.primaryBlue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (_canCancelOrder(order)) ...[
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed:
                                    _cancellingOrderIds.contains(
                                      (order['id'] ?? '').toString(),
                                    )
                                    ? null
                                    : () => _cancelOrder(order),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.red,
                                  side: const BorderSide(color: Colors.red),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon:
                                    _cancellingOrderIds.contains(
                                      (order['id'] ?? '').toString(),
                                    )
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.cancel_outlined,
                                        size: 16,
                                      ),
                                label: const Text('Hủy đơn'),
                              ),
                            ),
                          ],
                          if (widget.status == '_return_disabled') ...[
                            const SizedBox(height: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.hourglass_top_rounded,
                                    size: 13,
                                    color: Colors.orange,
                                  ),
                                  SizedBox(width: 5),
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
                            ),
                          ] else if (widget.status == '_return_disabled') ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => _openReturnRequest(order),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.orange,
                                side: const BorderSide(color: Colors.orange),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 9,
                                ),
                              ),
                              icon: const Icon(
                                Icons.swap_horiz_rounded,
                                size: 16,
                              ),
                              label: const Text(
                                'Đổi / Trả hàng',
                                style: TextStyle(fontSize: 13),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
