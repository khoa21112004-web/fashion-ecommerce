import 'api_client.dart';

class EventSaleSnapshot {
  final Set<String> productIds;
  final Map<String, int> discountPercentByProductId;

  const EventSaleSnapshot({
    required this.productIds,
    required this.discountPercentByProductId,
  });
}

class EventService {
  EventService._();
  static final EventService instance = EventService._();

  Future<EventSaleSnapshot> getActiveSaleSnapshot() async {
    final raw = await ApiClient.instance.get('/api/events');
    final list = (raw is List)
        ? raw
        : (raw is Map<String, dynamic> && raw['data'] is List)
            ? (raw['data'] as List)
            : const [];

    final now = DateTime.now();
    final ids = <String>{};
    final saleMap = <String, int>{};

    for (final item in list.whereType<Map<String, dynamic>>()) {
      final start = DateTime.tryParse(
        (item['startDate'] ?? item['StartDate'] ?? '').toString(),
      );
      final end = DateTime.tryParse(
        (item['endDate'] ?? item['EndDate'] ?? '').toString(),
      );
      if (start == null || end == null) continue;
      if (now.isBefore(start) || now.isAfter(end)) continue;

      final discount = int.tryParse(
            (item['discountPercent'] ?? item['DiscountPercent'] ?? 0)
                .toString(),
          ) ??
          0;

      final links =
          (item['eventProducts'] ?? item['EventProducts']) as List? ?? const [];
      for (final link in links.whereType<Map<String, dynamic>>()) {
        final pid = (link['productId'] ?? link['ProductId'] ?? '').toString();
        if (pid.isEmpty) continue;

        ids.add(pid);
        if (discount > 0) {
          final old = saleMap[pid] ?? 0;
          if (discount > old) saleMap[pid] = discount;
        }
      }
    }

    return EventSaleSnapshot(
      productIds: ids,
      discountPercentByProductId: saleMap,
    );
  }
}

