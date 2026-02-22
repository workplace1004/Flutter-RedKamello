import 'package:cloud_firestore/cloud_firestore.dart';

class SupplierProduct {
  final String id;
  final String providerId;
  final String masterProductId;
  final String name;
  final String sku;
  final String category;
  final String? description;
  final String? imageUrl;
  final double price;
  final int stock;
  final bool isAvailable;
  final bool isActive;

  SupplierProduct({
    required this.id,
    required this.providerId,
    required this.masterProductId,
    required this.name,
    required this.sku,
    required this.category,
    this.description,
    this.imageUrl,
    required this.price,
    required this.stock,
    required this.isAvailable,
    required this.isActive,
  });

  factory SupplierProduct.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SupplierProduct(
      id: doc.id,
      providerId: data['providerId'] ?? '',
      masterProductId: data['masterProductId'] ?? '',
      name: data['name'] ?? '',
      sku: data['sku'] ?? '',
      category: data['category'] ?? '',
      description: data['description'],
      imageUrl: data['imageUrl'],
      price: (data['price'] ?? 0.0).toDouble(),
      stock: data['stock'] ?? 0,
      isAvailable: data['isAvailable'] ?? true,
      isActive: data['isActive'] ?? true,
    );
  }
}

