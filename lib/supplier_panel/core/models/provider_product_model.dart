import 'package:cloud_firestore/cloud_firestore.dart';

/// Provider product model for stock management
class ProviderProduct {
  final String id;
  final String providerId;
  final String productId;
  final int stock;
  final double price;
  final bool isAvailable;

  const ProviderProduct({
    required this.id,
    required this.providerId,
    required this.productId,
    required this.stock,
    required this.price,
    required this.isAvailable,
  });

  /// Create ProviderProduct from Firestore document
  factory ProviderProduct.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProviderProduct(
      id: doc.id,
      providerId: data['providerId'] ?? '',
      productId: data['productId'] ?? '',
      stock: (data['stock'] ?? 0) as int,
      price: (data['price'] ?? 0.0).toDouble(),
      isAvailable: data['isAvailable'] ?? true,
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

