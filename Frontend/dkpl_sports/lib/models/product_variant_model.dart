import 'model_utils.dart';

class ProductVariantModel {
  final String id;
  final String productId;
  final String size;
  final String colorId;
  final double price;
  final int quantity;

  const ProductVariantModel({
    required this.id,
    required this.productId,
    required this.size,
    required this.colorId,
    required this.price,
    required this.quantity,
  });

  static const empty = ProductVariantModel(
    id: '',
    productId: '',
    size: '',
    colorId: '',
    price: 0,
    quantity: 0,
  );

  factory ProductVariantModel.fromMap(Map<String, dynamic> map) {
    // Backend trả về tồn kho trong object lồng "inventory": { "quantity": N }
    // Ưu tiên đọc inventory.quantity, fallback sang field quantity trực tiếp
    final inventoryMap = map['inventory'] as Map<String, dynamic>?;
    final qty = inventoryMap != null
        ? ModelUtils.readInt(inventoryMap['quantity'])
        : ModelUtils.readInt(map['quantity']);

    return ProductVariantModel(
      id: (map['id'] ?? '').toString(),
      productId: (map['productId'] ?? '').toString(),
      size: (map['size'] ?? '').toString(),
      colorId: (map['colorId'] ?? '').toString(),
      price: ModelUtils.readDouble(map['price']),
      quantity: qty,
    );
  }

  ProductVariantModel copyWith({int? quantity}) {
    return ProductVariantModel(
      id: id,
      productId: productId,
      size: size,
      colorId: colorId,
      price: price,
      quantity: quantity ?? this.quantity,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'productId': productId,
      'size': size,
      'colorId': colorId,
      'price': price,
    };
  }
}
