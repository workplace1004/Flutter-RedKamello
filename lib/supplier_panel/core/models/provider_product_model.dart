import 'package:cloud_firestore/cloud_firestore.dart';

/// Provider product model for stock management
/// Supports documents from both `products` (name, providerId, stock, price, isAvailable)
/// and legacy `provider_products` (productId, providerId, stock, price, isAvailable) collections.
class ProviderProduct {
  final String id;
  final String providerId;
  final String productId;
  final int stock;
  final double price;
  final bool isAvailable;
  final String? name;

  const ProviderProduct({
    required this.id,
    required this.providerId,
    required this.productId,
    required this.stock,
    required this.price,
    required this.isAvailable,
    this.name,
  });

  /// Create ProviderProduct from Firestore document (products or provider_products)
  factory ProviderProduct.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProviderProduct(
      id: doc.id,
      providerId: data['providerId'] ?? '',
      productId: data['productId'] ?? doc.id,
      stock: (data['stock'] ?? 0) is int ? (data['stock'] as int) : ((data['stock'] ?? 0) as num).toInt(),
      price: (data['price'] ?? 0.0) is double ? (data['price'] as double) : ((data['price'] ?? 0) as num).toDouble(),
      isAvailable: data['isAvailable'] ?? true,
      name: data['name'] as String?,
    );
  }

  /// Convert ProviderProduct to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'providerId': providerId,
      'productId': productId,
      'stock': stock,
      'price': price,
      'isAvailable': isAvailable,
    };
  }
}

