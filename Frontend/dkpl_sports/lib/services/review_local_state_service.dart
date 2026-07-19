import '../core/user_session.dart';
import '../models/product_review_model.dart';

class LocalSubmittedReview {
  final String uid;
  final String productId;
  final String orderId;
  final int rating;
  final String content;
  final String reviewerName;
  final String reviewerAvatar;
  final DateTime createdAt;
  bool serverSynced;

  LocalSubmittedReview({
    required this.uid,
    required this.productId,
    required this.orderId,
    required this.rating,
    required this.content,
    required this.reviewerName,
    required this.reviewerAvatar,
    required this.createdAt,
    this.serverSynced = false,
  });

  String get dedupeKey => '$uid|$orderId|$productId';
}

class OptimisticProductRating {
  final double rating;
  final int ratingCount;

  const OptimisticProductRating({
    required this.rating,
    required this.ratingCount,
  });
}

class ReviewLocalStateService {
  ReviewLocalStateService._();

  static final Map<String, LocalSubmittedReview> _reviews = {};
  static UserSession get _session => UserSession();

  static String _key({
    required String uid,
    required String orderId,
    required String productId,
  }) {
    return '$uid|$orderId|$productId';
  }

  static void saveSubmittedReview({
    required String uid,
    required String productId,
    required String orderId,
    required int rating,
    required String content,
    required String reviewerName,
    required String reviewerAvatar,
  }) {
    if (uid.trim().isEmpty ||
        productId.trim().isEmpty ||
        orderId.trim().isEmpty) {
      return;
    }

    _reviews[_key(
      uid: uid,
      orderId: orderId,
      productId: productId,
    )] = LocalSubmittedReview(
      uid: uid,
      productId: productId,
      orderId: orderId,
      rating: rating,
      content: content.trim(),
      reviewerName: reviewerName.trim(),
      reviewerAvatar: reviewerAvatar.trim(),
      createdAt: DateTime.now(),
    );
  }

  static bool isReviewed({
    required String uid,
    required String productId,
    required String orderId,
  }) {
    return _reviews.containsKey(
      _key(uid: uid, orderId: orderId, productId: productId),
    );
  }

  static void markServerSynced({
    required String uid,
    required String productId,
    required String orderId,
  }) {
    final review =
        _reviews[_key(uid: uid, orderId: orderId, productId: productId)];
    if (review == null) return;
    review.serverSynced = true;
  }

  static void removeSubmittedReview({
    required String uid,
    required String productId,
    required String orderId,
  }) {
    _reviews.remove(_key(uid: uid, orderId: orderId, productId: productId));
  }

  static Iterable<LocalSubmittedReview> _pendingReviewsForProduct(
    String productId,
  ) {
    final uid = _session.uid;
    if (uid == null || uid.trim().isEmpty) {
      return const <LocalSubmittedReview>[];
    }

    return _reviews.values.where(
      (review) =>
          review.uid == uid &&
          review.productId == productId &&
          !review.serverSynced,
    );
  }

  static List<ProductReviewModel> getLocalReviewsForProduct(String productId) {
    final uid = _session.uid;
    if (uid == null || uid.trim().isEmpty) return const [];

    final reviews = _reviews.values
        .where(
          (review) =>
              review.uid == uid &&
              review.productId == productId &&
              !review.serverSynced,
        )
        .map(
          (review) => ProductReviewModel(
            id: review.dedupeKey,
            productId: review.productId,
            orderId: review.orderId,
            userId: review.uid,
            reviewerName: review.reviewerName,
            reviewerAvatar: review.reviewerAvatar,
            rating: review.rating,
            content: review.content,
            createdAt: review.createdAt,
            isMine: true,
            isPending: !review.serverSynced,
          ),
        )
        .toList();

    reviews.sort((a, b) {
      final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      return right.compareTo(left);
    });

    return reviews;
  }

  static OptimisticProductRating applyProductRating({
    required String productId,
    required double baseRating,
    required int baseRatingCount,
  }) {
    final pendingReviews = _pendingReviewsForProduct(
      productId,
    ).toList(growable: false);

    if (pendingReviews.isEmpty) {
      return OptimisticProductRating(
        rating: baseRating,
        ratingCount: baseRatingCount,
      );
    }

    final sum = pendingReviews.fold<double>(
      0,
      (total, review) => total + review.rating,
    );
    final nextCount = baseRatingCount + pendingReviews.length;
    final double nextRating = nextCount <= 0
        ? 0.0
        : (((baseRating * baseRatingCount) + sum) / nextCount).toDouble();

    return OptimisticProductRating(rating: nextRating, ratingCount: nextCount);
  }
}
