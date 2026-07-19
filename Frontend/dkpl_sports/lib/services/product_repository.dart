import '../core/constants/api_config.dart';
import '../models/product_model.dart';
import '../models/product_variant_model.dart';
import 'api_client.dart';
import 'event_service.dart';

class ProductRepository {
  static List<ProductModel>? _cache;
  static DateTime? _cacheTime;
  static const _cacheTtl = Duration(seconds: 30);

  static List<ProductModel> get cache => _cache ?? const [];

  static final ApiClient _api = ApiClient.instance;

  static Future<List<ProductModel>> loadProducts() async {
    final now = DateTime.now();
    if (_cache != null &&
        _cacheTime != null &&
        now.difference(_cacheTime!) < _cacheTtl) {
      return _cache!;
    }

    final catalogRaw = await _api.getList('/api/products');
    EventSaleSnapshot? saleSnapshot;
    try {
      saleSnapshot = await EventService.instance.getActiveSaleSnapshot();
    } catch (_) {
      saleSnapshot = null;
    }
    final products = <ProductModel>[];

    for (final raw in catalogRaw.whereType<Map<String, dynamic>>()) {
      if (raw.isEmpty) continue;

      final imagesRaw = (raw['productImages'] as List?) ?? const [];
      final images = imagesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => ApiConfig.resolveUrl(e['imageUrl']?.toString() ?? ''))
          .where((e) => e.isNotEmpty)
          .toList();

      final variantsRaw = (raw['productVariants'] as List?) ?? const [];
      final variants = variantsRaw
          .whereType<Map<String, dynamic>>()
          .map(ProductVariantModel.fromMap)
          .toList();

      final merged = Map<String, dynamic>.from(raw);
      final pid = (merged['id'] ?? '').toString();
      if (pid.isNotEmpty && saleSnapshot != null) {
        final percent = saleSnapshot.discountPercentByProductId[pid] ?? 0;
        if (percent > 0 && percent < 100) {
          final base = variants.isNotEmpty
              ? variants.map((v) => v.price).reduce((a, b) => a < b ? a : b)
              : ((merged['minPrice'] as num?)?.toDouble() ?? 0);
          if (base > 0) {
            merged['isEvent'] = true;
            merged['salePercent'] = percent;
            merged['originalPrice'] = base;
            merged['salePrice'] = (base * (100 - percent) / 100);
          }
        }
      }

      products.add(
        ProductModel.fromMap(merged, images: images, variants: variants),
      );
    }

    _cache = products;
    _cacheTime = DateTime.now();
    return products;
  }

  static Future<List<String>> getProductImages(String productId) async {
    try {
      final rawData = await _api.getList(
        '/api/productimages/product/$productId',
      );

      return rawData
          .whereType<Map<String, dynamic>>()
          .map((e) => ApiConfig.resolveUrl(e['imageUrl']?.toString() ?? ''))
          .where((e) => e.isNotEmpty)
          .toList();
    } catch (e) {
      print('Loi tai anh cho san pham $productId: $e');
      return [];
    }
  }

  static void clearCache() {
    _cache = null;
    _cacheTime = null;
  }

  static Future<ProductModel?> getById(String id) async {
    try {
      final raw = await _api.get('/api/products/$id');

      final imagesRaw = (raw['productImages'] as List?) ?? const [];
      final images = imagesRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => ApiConfig.resolveUrl(e['imageUrl']?.toString() ?? ''))
          .where((e) => e.isNotEmpty)
          .toList();

      final variantsRaw = (raw['productVariants'] as List?) ?? const [];
      final variants = variantsRaw
          .whereType<Map<String, dynamic>>()
          .map(ProductVariantModel.fromMap)
          .toList();

      final merged = Map<String, dynamic>.from(raw);
      try {
        final saleSnapshot = await EventService.instance.getActiveSaleSnapshot();
        final percent = saleSnapshot.discountPercentByProductId[id] ?? 0;
        if (percent > 0 && percent < 100) {
          final base = variants.isNotEmpty
              ? variants.map((v) => v.price).reduce((a, b) => a < b ? a : b)
              : ((merged['minPrice'] as num?)?.toDouble() ?? 0);
          if (base > 0) {
            merged['isEvent'] = true;
            merged['salePercent'] = percent;
            merged['originalPrice'] = base;
            merged['salePrice'] = (base * (100 - percent) / 100);
          }
        }
      } catch (_) {}

      return ProductModel.fromMap(merged, images: images, variants: variants);
    } catch (e) {
      print('Lỗi getById product: $e');
      return null;
    }
  }
}
