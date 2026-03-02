import 'package:cloud_firestore/cloud_firestore.dart';

/// Order status enum — flow: Received → In preparation → Shipped → Delivered
enum OrderStatus {
  received,
  preparing,
  shipped,
  delivered,
  cancelled,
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
  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Order(
      id: doc.id,
      providerId: data['providerId'] ?? '',
      customerName: data['customerName'] ?? '',
      customerPhone: data['customerPhone'] ?? '',
      status: _parseStatus(data['status'] as String?),
      total: (data['total'] ?? 0.0).toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Parse status string to OrderStatus enum (accepts legacy 'pending' and 'ready')
  static OrderStatus _parseStatus(String? status) {
    if (status == null) return OrderStatus.received;
    switch (status.toLowerCase()) {
      case 'received':
      case 'pending':
        return OrderStatus.received;
      case 'preparing':
        return OrderStatus.preparing;
      case 'shipped':
      case 'ready':
        return OrderStatus.shipped;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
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

  /// Convert OrderStatus to Firestore string
  static String statusToString(OrderStatus status) {
    switch (status) {
      case OrderStatus.received:
        return 'received';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.shipped:
        return 'shipped';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Get status display name
  String get statusDisplayName {
    switch (status) {
      case OrderStatus.received:
        return 'Received';
      case OrderStatus.preparing:
        return 'In preparation';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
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
      case OrderStatus.cancelled:
        return 5;
    }
  }
}
