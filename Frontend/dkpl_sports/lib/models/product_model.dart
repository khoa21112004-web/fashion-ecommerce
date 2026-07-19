import 'model_utils.dart';
import 'product_variant_model.dart';

class ProductModel {
  final String id;
  final String name;
  final String description;
  final String categoryId;
  final String categoryName;
  final String brandId;
  final String brandName; // MỚI THÊM
  final String sportId;
  final String sportName; // MỚI THÊM
  final String image;
  final bool isActive;
  final double minPrice;
  final double maxPrice;
  final double rating;
  final int ratingCount;
  final int sold;
  final bool isEvent;
  final int? salePercent;
  final double? salePrice;
  final double? originalPrice;
  final String? materialName;
  final String? neckStyleName;
  final String? sleeveStyleName;
  final List<String> images;
  final List<ProductVariantModel> variants;

  ProductModel({
    required this.id,
    required this.name,
    required this.description,
    required this.categoryId,
    required this.categoryName,
    required this.brandId,
    required this.brandName, // MỚI THÊM
    required this.sportId,
    required this.sportName, // MỚI THÊM
    required this.image,
    required this.isActive,
    required this.minPrice,
    required this.maxPrice,
    required this.rating,
    required this.ratingCount,
    required this.sold,
    this.isEvent = false,
    this.salePercent,
    this.salePrice,
    this.originalPrice,
    this.materialName,
    this.neckStyleName,
    this.sleeveStyleName,
    required this.images,
    required this.variants,
  });

  factory ProductModel.fromMap(
    Map<String, dynamic> json, {
    List<String> images = const [],
    List<ProductVariantModel> variants = const [],
  }) {
    final thumbnail = (json['thumbnail'] ?? '').toString();
    // Mặc định API C# sẽ parse tên biến thành camelCase (ví dụ: ProductImages -> productImages)
    final image = thumbnail.isNotEmpty ? thumbnail : (images.isNotEmpty ? images.first : '');
    
    return ProductModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      
      categoryId: (json['categoryId'] ?? '').toString(),
      categoryName: (json['categoryName'] ?? '').toString(),
      
      brandId: (json['brandId'] ?? '').toString(),
      brandName: (json['brandName'] ?? '').toString(), // MỚI THÊM
      
      sportId: (json['sportId'] ?? '').toString(),
      sportName: (json['sportName'] ?? '').toString(), // MỚI THÊM
      
      image: image,
      isActive: ModelUtils.readBool(json['isActive'], fallback: true),
      minPrice: ModelUtils.readDouble(json['minPrice']),
      maxPrice: ModelUtils.readDouble(json['maxPrice']),
      
      // Các trường này giờ đã có data thật từ Backend
      rating: ModelUtils.readDouble(json['rating']),
      ratingCount: ModelUtils.readInt(json['ratingCount']),
      sold: ModelUtils.readInt(json['sold']),
      isEvent: ModelUtils.readBool(json['isEvent'] ?? json['IsEvent']),
      salePercent: ModelUtils.readInt(json['salePercent'] ?? json['SalePercent']),
      salePrice: (json['salePrice'] ?? json['SalePrice'] as num?)?.toDouble(),
      originalPrice:
          (json['originalPrice'] ?? json['OriginalPrice'] as num?)?.toDouble(),
      
      materialName: json['materialName']?.toString(),
      neckStyleName: json['neckStyleName']?.toString(),
      sleeveStyleName: json['sleeveStyleName']?.toString(),
      images: images,
      variants: variants,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'categoryId': categoryId,
      'categoryName': categoryName,
      'brandId': brandId,
      'brandName': brandName,
      'sportId': sportId,
      'sportName': sportName,
      'image': image,
      'isActive': isActive,
      'minPrice': minPrice,
      'maxPrice': maxPrice,
      'rating': rating,
      'ratingCount': ratingCount,
      'sold': sold,
      'isEvent': isEvent,
      'salePercent': salePercent,
      'salePrice': salePrice,
      'originalPrice': originalPrice,
      'materialName': materialName,
      'neckStyleName': neckStyleName,
      'sleeveStyleName': sleeveStyleName,
    };
  }

  List<String> get gallery {
    if (images.isNotEmpty) return images;
    if (image.isNotEmpty) return [image];
    return const [];
  }

  ProductVariantModel get defaultVariant {
    if (variants.isEmpty) return ProductVariantModel.empty;
    return variants.first;
  }

  double get basePrice {
    if (minPrice > 0 && maxPrice > 0) {
      return minPrice == maxPrice ? minPrice : minPrice;
    }
    return defaultVariant.price;
  }

  bool get isOnSale =>
      isEvent &&
      (salePercent ?? 0) > 0 &&
      (salePrice ?? 0) > 0 &&
      (originalPrice ?? basePrice) > (salePrice ?? 0);

  double get price => isOnSale ? (salePrice ?? basePrice) : basePrice;

  double get oldPrice => isOnSale ? (originalPrice ?? basePrice) : basePrice;

  double applySaleFor(double original) {
    final percent = salePercent ?? 0;
    if (percent <= 0 || percent >= 100) return original;
    return original * (100 - percent) / 100;
  }

  String get size => defaultVariant.size;

  int get quantity {
    if (variants.isEmpty) return 0;
    return variants.fold<int>(0, (sum, v) => sum + v.quantity);
  }
}
