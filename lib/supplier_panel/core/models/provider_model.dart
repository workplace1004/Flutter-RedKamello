import 'package:cloud_firestore/cloud_firestore.dart';

/// Provider model for supplier panel
class SupplierProvider {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? address;
  final String? city;
  final String? deliveryZone;
  final String? imageUrl;
  final bool isOpen;
  final bool isActive;
  final double? commissionRate;

  SupplierProvider({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.address,
    this.city,
    this.deliveryZone,
    this.imageUrl,
    required this.isOpen,
    required this.isActive,
    this.commissionRate,
  });

  factory SupplierProvider.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SupplierProvider(
      id: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'],
      address: data['address'],
      city: data['city'],
      deliveryZone: data['deliveryZone'],
      imageUrl: data['imageUrl'],
      isOpen: data['isOpen'] ?? false,
      isActive: data['isActive'] ?? true,
      commissionRate: data['commissionRate']?.toDouble(),
    );
  }
}

