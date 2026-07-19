import '../models/cart_item_model.dart';
import 'api_client.dart';

class LocalCartService {
  LocalCartService._();
  static final LocalCartService instance = LocalCartService._();

  final ApiClient _api = ApiClient.instance;

  Future<List<Map<String, dynamic>>> getCart(String uid) async {
    final raw = await _api.getMap('/api/cart/$uid');
    final cartId = (raw['cartId'] ?? uid).toString();
    final items = (raw['items'] as List?) ?? const [];
    return items
        .whereType<Map<String, dynamic>>()
        .map(
          (e) => CartItemModel.fromMap({
            ...e,
            'cartId': (e['cartId'] ?? cartId).toString(),
          }).toMap(),
        )
        .toList();
  }

  Future<void> addToCart({
    required String uid,
    required String variantId,
    int quantity = 1,
  }) async {
    await _api.post('/api/cart/$uid/items', {
      'variantId': variantId,
      'quantity': quantity,
    });
  }

  Future<void> updateQuantity({
    required String uid,
    required String variantId,
    required int quantity,
  }) async {
    await _api.put('/api/cart/$uid/items/$variantId', {
      'quantity': quantity,
    });
  }

  Future<void> removeFromCart({
    required String uid,
    required String variantId,
  }) async {
    await _api.delete('/api/cart/$uid/items/$variantId');
  }

  Future<void> clearCart(String uid) async {
    await _api.delete('/api/cart/$uid/items');
  }
}
