import 'package:cloud_firestore/cloud_firestore.dart';

/// Order status enum — only four: Pending, In Preparation, Ready for Dispatch, Delivered
enum OrderStatus {
  received,   // Pending
  preparing,  // In Preparation
  shipped,    // Ready for Dispatch
  delivered,
}

/// Order model
class Order {
  final String id;
  final String providerId;
  final String customerName;
  final String customerPhone;
  final OrderStatus status;
  final double total;
  final DateTime createdAt;

  const Order({
    required this.id,
    required this.providerId,
    required this.customerName,
    required this.customerPhone,
    required this.status,
    required this.total,
    required this.createdAt,
  });

  /// Create Order from Firestore document
  /// Supports both dashboard schema (supplier_id, customer_name, amount, created_at)
  /// and legacy schema (providerId, customerName, total, createdAt)
  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return Order(
      id: doc.id,
      providerId: (data['supplier_id'] ?? data['providerId'] ?? '') as String,
      customerName: (data['customer_name'] ?? data['customerName'] ?? '') as String,
      customerPhone: (data['customer_phone'] ?? data['customerPhone'] ?? '') as String,
      status: _parseStatus(data['status'] as String?),
      total: ((data['amount'] ?? data['total']) as num?)?.toDouble() ?? 0.0,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Only four statuses: Pending, In Preparation, Ready for Dispatch, Delivered
  static OrderStatus _parseStatus(String? status) {
    if (status == null) return OrderStatus.received;
    final s = status.toLowerCase().replaceAll(' ', '');
    switch (s) {
      case 'pending':
        return OrderStatus.received;
      case 'inpreparation':
        return OrderStatus.preparing;
      case 'readyfordispatch':
        return OrderStatus.shipped;
      case 'delivered':
        return OrderStatus.delivered;
      default:
        return OrderStatus.received;
    }
  }

  /// Convert Order to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'providerId': providerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'status': statusToString(status),
      'total': total,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Convert OrderStatus to Firestore string (dashboard schema)
  static String statusToString(OrderStatus status) {
    switch (status) {
      case OrderStatus.received:
        return 'Pending';
      case OrderStatus.preparing:
        return 'In Preparation';
      case OrderStatus.shipped:
        return 'Ready for Dispatch';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  /// Get status display name
  String get statusDisplayName {
    switch (status) {
      case OrderStatus.received:
        return 'Pending';
      case OrderStatus.preparing:
        return 'In Preparation';
      case OrderStatus.shipped:
        return 'Ready for Dispatch';
      case OrderStatus.delivered:
        return 'Delivered';
    }
  }

  /// Get status priority for sorting (1 = first in list)
  int get statusPriority {
    switch (status) {
      case OrderStatus.received:
        return 1;
      case OrderStatus.preparing:
        return 2;
      case OrderStatus.shipped:
        return 3;
      case OrderStatus.delivered:
        return 4;
    }
  }
}
