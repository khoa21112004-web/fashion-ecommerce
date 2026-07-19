import '../core/constants/api_config.dart';
import 'model_utils.dart';

class ProductReviewModel {
  final String id;
  final String productId;
  final String orderId;
  final String userId;
  final String reviewerName;
  final String reviewerAvatar;
  final int rating;
  final String content;
  final DateTime? createdAt;
  final bool isMine;
  final bool isPending;

  const ProductReviewModel({
    required this.id,
    required this.productId,
    required this.orderId,
    required this.userId,
    required this.reviewerName,
    required this.reviewerAvatar,
    required this.rating,
    required this.content,
    required this.createdAt,
    this.isMine = false,
    this.isPending = false,
  });

  factory ProductReviewModel.fromMap(
    Map<String, dynamic> map, {
    String? currentUserId,
  }) {
    final nestedUser = map['user'] is Map
        ? Map<String, dynamic>.from(map['user'] as Map)
        : const <String, dynamic>{};
    final userId = _firstNonEmpty([
      map['userId'],
      map['customerId'],
      map['accountId'],
      nestedUser['id'],
    ]);

    return ProductReviewModel(
      id: _firstNonEmpty([map['id'], map['reviewId']]),
      productId: _firstNonEmpty([map['productId'], map['ProductId']]),
      orderId: _firstNonEmpty([map['orderId'], map['OrderId']]),
      userId: userId,
      reviewerName: _firstNonEmpty([
        map['reviewerName'],
        map['customerName'],
        map['fullName'],
        map['userName'],
        map['name'],
        nestedUser['fullName'],
        nestedUser['name'],
      ]),
      reviewerAvatar: ApiConfig.resolveUrl(
        _firstNonEmpty([
          map['reviewerAvatar'],
          map['avatar'],
          map['avatarUrl'],
          nestedUser['avatar'],
          nestedUser['avatarUrl'],
        ]),
      ),
      rating: ModelUtils.readDouble(map['rating'] ?? map['stars']).round(),
      content: _firstNonEmpty([
        map['content'],
        map['comment'],
        map['review'],
        map['description'],
      ]),
      createdAt: DateTime.tryParse(
        (map['createdAt'] ?? map['reviewedAt'] ?? map['updatedAt'] ?? '')
            .toString(),
      ),
      isMine: currentUserId != null &&
          currentUserId.trim().isNotEmpty &&
          currentUserId == userId,
      isPending: false,
    );
  }

  ProductReviewModel copyWith({
    String? id,
    String? productId,
    String? orderId,
    String? userId,
    String? reviewerName,
    String? reviewerAvatar,
    int? rating,
    String? content,
    DateTime? createdAt,
    bool? isMine,
    bool? isPending,
  }) {
    return ProductReviewModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      orderId: orderId ?? this.orderId,
      userId: userId ?? this.userId,
      reviewerName: reviewerName ?? this.reviewerName,
      reviewerAvatar: reviewerAvatar ?? this.reviewerAvatar,
      rating: rating ?? this.rating,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      isMine: isMine ?? this.isMine,
      isPending: isPending ?? this.isPending,
    );
  }

  String get dedupeKey {
    // Ưu tiên ID review thật để tránh trường hợp backend trả orderId bị trùng/thiếu.
    if (id.isNotEmpty) return id;
    if (userId.isNotEmpty && orderId.isNotEmpty && productId.isNotEmpty) {
      return '$userId|$orderId|$productId';
    }
    return '$reviewerName|$rating|$content|${createdAt?.toIso8601String() ?? ''}';
  }

  String get displayName {
    if (reviewerName.trim().isNotEmpty) return reviewerName.trim();
    return 'Khách hàng';
  }

  static String _firstNonEmpty(Iterable<dynamic> values) {
    for (final value in values) {
      final text = (value ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
    return '';
  }
}
