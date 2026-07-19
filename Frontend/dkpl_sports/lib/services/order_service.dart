import '../core/constants/api_config.dart';
import '../models/model_utils.dart';
import 'api_client.dart';
import 'product_repository.dart';
import 'review_local_state_service.dart';

class LocalOrderService {
  LocalOrderService._();
  static final LocalOrderService instance = LocalOrderService._();

  final ApiClient _api = ApiClient.instance;

  String _normalizeStatus(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();
    switch (status) {
      case 'completed':
        return 'delivered';
      default:
        return status;
    }
  }

  bool _isReviewableStatus(String status) {
    final normalized = _normalizeStatus(status);
    return normalized == 'delivered' || normalized == 'review';
  }

  String _firstNonEmpty(Iterable<dynamic> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  dynamic _pick(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      if (source.containsKey(key) && source[key] != null) {
        return source[key];
      }
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getOrders(String uid) async {
    final ordersRaw = await _api.getList('/api/orders/user/$uid');

    final orders =
        ordersRaw
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
          ..sort((a, b) {
            final aTime =
                DateTime.tryParse(
                  _firstNonEmpty([
                    _pick(a, ['createdAt', 'CreatedAt']),
                  ]),
                ) ??
                DateTime.fromMillisecondsSinceEpoch(0);
            final bTime =
                DateTime.tryParse(
                  _firstNonEmpty([
                    _pick(b, ['createdAt', 'CreatedAt']),
                  ]),
                ) ??
                DateTime.fromMillisecondsSinceEpoch(0);
            return bTime.compareTo(aTime);
          });

    final products = await ProductRepository.loadProducts();
    final variantInfo = <String, Map<String, dynamic>>{};
    for (final product in products) {
      for (final variant in product.variants) {
        variantInfo[variant.id] = {'product': product, 'variant': variant};
      }
    }

    return orders.map((orderData) {
      final orderId = _firstNonEmpty([
        _pick(orderData, ['id', 'Id']),
      ]);
      final rawStatus = _normalizeStatus(
        _pick(orderData, ['status', 'Status']),
      );
      final rawItems =
          (_pick(orderData, ['items', 'Items']) as List?) ?? const [];

      final items = rawItems.whereType<Map>().map((raw) {
        final mapItem = Map<String, dynamic>.from(raw);
        final variantId = _firstNonEmpty([
          _pick(mapItem, ['variantId', 'VariantId']),
        ]);

        final info = variantInfo[variantId];

        String itemImage = _firstNonEmpty([
          _pick(mapItem, ['image', 'Image']),
        ]);
        if (itemImage.isEmpty) {
          itemImage = info?['product']?.image ?? '';
        }
        itemImage = ApiConfig.resolveUrl(itemImage);

        final productId = _firstNonEmpty([
          _pick(mapItem, ['productId', 'ProductId']),
          info?['product']?.id,
          info?['variant']?.productId,
        ]);

        final reviewedFromApi = ModelUtils.readBool(
          _pick(mapItem, ['isReviewed', 'reviewed', 'hasReview']),
        );
        final reviewedLocal =
            productId.isNotEmpty &&
            orderId.isNotEmpty &&
            ReviewLocalStateService.isReviewed(
              uid: uid,
              productId: productId,
              orderId: orderId,
            );

        return {
          ...mapItem,
          'orderId': orderId,
          'variantId': variantId,
          'productId': productId,
          'name':
              _pick(mapItem, ['productName', 'ProductName']) ??
              info?['product']?.name ??
              'San pham',
          'image': itemImage,
          'size':
              _pick(mapItem, ['size', 'Size']) ?? info?['variant']?.size ?? '',
          'quantity': ModelUtils.readInt(
            _pick(mapItem, ['quantity', 'Quantity']),
            fallback: 1,
          ),
          'price': ModelUtils.readDouble(_pick(mapItem, ['price', 'Price'])),
          'isReviewed': reviewedFromApi || reviewedLocal,
        };
      }).toList();

      String orderThumb = _firstNonEmpty([
        _pick(orderData, ['image', 'Image']),
      ]);
      if (orderThumb.isEmpty && items.isNotEmpty) {
        orderThumb = (items.first['image'] ?? '').toString();
      }
      orderThumb = ApiConfig.resolveUrl(orderThumb);

      final hasReviewableItems =
          _isReviewableStatus(rawStatus) &&
          items.any(
            (item) =>
                (item['productId'] ?? '').toString().isNotEmpty &&
                !ModelUtils.readBool(item['isReviewed']),
          );

      final total = ModelUtils.readDouble(_pick(orderData, ['total', 'Total']));

      return {
        ...orderData,
        'id': orderId,
        'status': rawStatus,
        'items': items,
        'image': orderThumb,
        'total': total,
        'effectiveStatus': rawStatus,
        'showInReviewStatus': hasReviewableItems,
        'address': _firstNonEmpty([
          _pick(orderData, ['address', 'Address']),
        ]),
        'paymentMethod': _firstNonEmpty([
          _pick(orderData, ['paymentMethod', 'PaymentMethod']),
        ]),
      };
    }).toList();
  }

  Future<void> addOrder({
    required String uid,
    required Map<String, dynamic> order,
  }) async {
    final orderId = (order['id'] ?? '').toString();
    if (orderId.isEmpty) {
      throw Exception('Thieu id don hang');
    }

    final orderPayload = {
      'id': orderId,
      'userId': uid,
      'addressId': order['addressId'],
      'total': order['total'],
      'status': order['status'] ?? 'pending',
      'paymentMethod': order['paymentMethod'] ?? '',
      'expectedDelivery': order['expectedDelivery'],
      'createdAt': DateTime.now().toIso8601String(),
      'voucherCode': order['voucherCode'],
    };
    final items = (order['items'] as List?) ?? const [];
    final itemPayload = <Map<String, dynamic>>[];
    for (final raw in items.whereType<Map>()) {
      final map = Map<String, dynamic>.from(raw);
      final itemId = (map['id'] ?? '${orderId}_${map['variantId']}').toString();
      itemPayload.add({
        'id': itemId,
        'variantId': map['variantId'],
        'quantity': map['quantity'],
        'price': map['price'],
      });
    }
    await _api.post('/api/orders', {...orderPayload, 'items': itemPayload});
  }

  Future<void> cancelOrder({
    required String uid,
    required String orderId,
  }) async {
    if (uid.trim().isEmpty || orderId.trim().isEmpty) {
      throw Exception('Thiếu thông tin đơn hàng');
    }
    await _api.patch('/api/orders/$orderId/cancel', {'userId': uid});
  }

  Future<Map<String, int>> getStatusCounts(String uid) async {
    final orders = await getOrders(uid);
    int pending = 0;
    int shipping = 0;
    int delivered = 0;
    int review = 0;

    for (final order in orders) {
      final status = _normalizeStatus(order['status']);

      switch (status) {
        case 'pending':
          pending++;
          break;
        case 'shipping':
          shipping++;
          break;
        case 'delivered':
        case 'review':
          delivered++;
          break;
      }

      if (ModelUtils.readBool(order['showInReviewStatus'])) {
        review++;
      }
    }

    return {
      'pending': pending,
      'shipping': shipping,
      'delivered': delivered,
      'review': review,
    };
  }
}
