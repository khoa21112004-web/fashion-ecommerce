import '../models/model_utils.dart';
import '../models/product_review_model.dart';
import '../core/user_session.dart';
import 'api_client.dart';
import 'order_service.dart';
import 'product_repository.dart';
import 'review_local_state_service.dart';
import 'review_refresh_bus.dart';

class ReviewEligibility {
  final bool canReview;
  final bool hasPurchased;
  final bool hasReviewed;
  final String? orderId;

  const ReviewEligibility({
    required this.canReview,
    required this.hasPurchased,
    required this.hasReviewed,
    required this.orderId,
  });
}

class ReviewService {
  ReviewService._();

  static final ReviewService instance = ReviewService._();
  static const Set<String> _reviewableStatuses = {'delivered', 'review'};
  final Map<String, List<ProductReviewModel>> _reviewCache = {};
  final Map<String, DateTime> _lastFetchTime = {};
  static const Duration _cacheDuration = Duration(minutes: 5);

  // Hàm xóa cache (Dùng khi có thay đổi dữ liệu hoặc pull-to-refresh)
  void clearCache([String? productId]) {
    if (productId != null) {
      _reviewCache.remove(productId);
      _lastFetchTime.remove(productId);
    } else {
      _reviewCache.clear();
      _lastFetchTime.clear();
    }
  }

  Future<ReviewEligibility> getEligibility({
    required String uid,
    required String productId,
  }) async {
    final orders = await LocalOrderService.instance.getOrders(uid);

    bool hasPurchased = false;
    bool hasReviewed = false;
    String? reviewableOrderId;

    for (final order in orders) {
      final status = ((order['effectiveStatus'] ?? order['status']) ?? '')
          .toString()
          .toLowerCase();
      final orderId = (order['id'] ?? '').toString();
      final items = (order['items'] as List?) ?? const [];

      for (final raw in items.whereType<Map>()) {
        final item = Map<String, dynamic>.from(raw);
        final itemProductId = (item['productId'] ?? '').toString();
        if (itemProductId != productId) continue;

        hasPurchased = true;

        final isReviewed = ModelUtils.readBool(
          item['isReviewed'] ?? item['reviewed'] ?? item['hasReview'],
        );
        if (isReviewed) {
          hasReviewed = true;
          continue;
        }

        if (_reviewableStatuses.contains(status) &&
            orderId.isNotEmpty &&
            reviewableOrderId == null) {
          reviewableOrderId = orderId;
        }
      }
    }

    if (!hasReviewed && reviewableOrderId != null) {
      return ReviewEligibility(
        canReview: true,
        hasPurchased: true,
        hasReviewed: false,
        orderId: reviewableOrderId,
      );
    }

    return ReviewEligibility(
      canReview: false,
      hasPurchased: hasPurchased,
      hasReviewed: hasReviewed,
      orderId: null,
    );
  }

  Future<void> submitReview({
    required String productId,
    required String orderId,
    required int rating,
    required String content,
  }) async {
    await ApiClient.instance.post('/api/reviews', {
      'productId': productId,
      'orderId': orderId,
      'rating': rating,
      'content': content.trim(),
    });

    final uid = UserSession().uid;
    if (uid != null && uid.trim().isNotEmpty) {
      ReviewLocalStateService.removeSubmittedReview(
        uid: uid,
        productId: productId,
        orderId: orderId,
      );
    }

    ProductRepository.clearCache();

    // TỐI ƯU: Xóa cache của sản phẩm này để lần sau lấy dữ liệu mới nhất
    clearCache(productId);

    ReviewRefreshBus.notifyChanged();
  }

  Future<List<ProductReviewModel>> getProductReviews({
    required String productId,
    bool forceRefresh = false, // Thêm tham số ép buộc tải lại (pull-to-refresh)
  }) async {
    final currentUserId = UserSession().uid?.trim();
    final now = DateTime.now();

    // ==========================================
    // TỐI ƯU: Kiểm tra Cache trước khi gọi API
    // ==========================================
    if (!forceRefresh && _reviewCache.containsKey(productId)) {
      final lastFetch = _lastFetchTime[productId];
      if (lastFetch != null && now.difference(lastFetch) < _cacheDuration) {
        // Nếu cache còn hạn, trả về ngay lập tức trộn với review local
        return _mergeLocalReviews(
          productId: productId,
          serverReviews: _reviewCache[productId]!,
        );
      }
    }

    final requests = <Future<dynamic> Function()>[
      () => ApiClient.instance.get('/api/reviews/product/$productId'),
      () => ApiClient.instance.get(
        '/api/reviews',
        query: {'productId': productId},
      ),
      () => ApiClient.instance.get('/api/products/$productId/reviews'),
    ];

    for (final request in requests) {
      try {
        final raw = await request();
        final reviews = _parseReviews(
          raw,
          productId: productId,
          currentUserId: currentUserId,
        );
        if (reviews.isEmpty && !_isRecognizedReviewPayload(raw)) {
          continue;
        }

        // ==========================================
        // TỐI ƯU: Lưu kết quả thành công vào Cache
        // ==========================================
        _reviewCache[productId] = reviews;
        _lastFetchTime[productId] = now;

        return _mergeLocalReviews(productId: productId, serverReviews: reviews);
      } catch (_) {
        continue;
      }
    }

    return _mergeLocalReviews(productId: productId, serverReviews: const []);
  }

  List<ProductReviewModel> _parseReviews(
    dynamic raw, {
    required String productId,
    required String? currentUserId,
  }) {
    final items = _extractReviewItems(raw);
    final reviews = items
        .map(
          (item) =>
              ProductReviewModel.fromMap(item, currentUserId: currentUserId),
        )
        .where(
          (review) =>
              review.rating > 0 &&
              (review.productId.isEmpty || review.productId == productId),
        )
        .toList();

    reviews.sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    return reviews;
  }

  List<Map<String, dynamic>> _extractReviewItems(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (raw is Map<String, dynamic>) {
      final candidates = [
        raw['data'],
        raw['items'],
        raw['reviews'],
        raw['result'],
      ];

      for (final candidate in candidates) {
        if (candidate is List) {
          return candidate
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }

        if (candidate is Map<String, dynamic>) {
          final nested = _extractReviewItems(candidate);
          if (nested.isNotEmpty) return nested;
        }
      }

      if (_looksLikeReview(raw)) {
        return [raw];
      }
    }

    return const [];
  }

  bool _looksLikeReview(Map<String, dynamic> raw) {
    return raw.containsKey('rating') ||
        raw.containsKey('stars') ||
        raw.containsKey('content') ||
        raw.containsKey('comment');
  }

  bool _isRecognizedReviewPayload(dynamic raw) {
    if (raw is List) return true;
    if (raw is Map<String, dynamic>) {
      return raw.containsKey('data') ||
          raw.containsKey('items') ||
          raw.containsKey('reviews') ||
          raw.containsKey('result') ||
          _looksLikeReview(raw);
    }
    return false;
  }

  List<ProductReviewModel> _mergeLocalReviews({
    required String productId,
    required List<ProductReviewModel> serverReviews,
  }) {
    final merged = [...serverReviews];
    final seen = merged.map((review) => review.dedupeKey).toSet();
    final localReviews = ReviewLocalStateService.getLocalReviewsForProduct(
      productId,
    );

    for (final localReview in localReviews) {
      if (seen.contains(localReview.dedupeKey) ||
          _hasMatchingServerReview(localReview, serverReviews)) {
        ReviewLocalStateService.markServerSynced(
          uid: localReview.userId,
          productId: localReview.productId,
          orderId: localReview.orderId,
        );
        continue;
      }
      merged.insert(0, localReview);
      seen.add(localReview.dedupeKey);
    }

    merged.sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    return merged;
  }

  bool _hasMatchingServerReview(
    ProductReviewModel localReview,
    List<ProductReviewModel> serverReviews,
  ) {
    return serverReviews.any((serverReview) {
      final sameOrderProduct =
          localReview.orderId.isNotEmpty &&
          serverReview.orderId == localReview.orderId &&
          serverReview.productId == localReview.productId;
      final sameUser =
          localReview.userId.isNotEmpty &&
          serverReview.userId == localReview.userId;

      if (sameOrderProduct && sameUser) return true;

      final sameContent =
          serverReview.rating == localReview.rating &&
          serverReview.content.trim() == localReview.content.trim();
      return sameOrderProduct && sameContent;
    });
  }
}
