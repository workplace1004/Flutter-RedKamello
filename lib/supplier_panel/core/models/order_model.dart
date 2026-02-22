import 'package:cloud_firestore/cloud_firestore.dart';

/// Order status enum
enum OrderStatus {
  pending,
  preparing,
  ready,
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

  /// Parse status string to OrderStatus enum
  static OrderStatus _parseStatus(String? status) {
    if (status == null) return OrderStatus.pending;
    switch (status.toLowerCase()) {
      case 'pending':
        return OrderStatus.pending;
      case 'preparing':
        return OrderStatus.preparing;
      case 'ready':
        return OrderStatus.ready;
      case 'delivered':
        return OrderStatus.delivered;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }

  /// Convert Order to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'providerId': providerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'status': _statusToString(status),
      'total': total,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Convert OrderStatus to string
  static String _statusToString(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'pending';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.ready:
        return 'ready';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.cancelled:
        return 'cancelled';
    }
  }

  /// Get status display name
  String get statusDisplayName {
    switch (status) {
      case OrderStatus.pending:
        return 'Pendiente';
      case OrderStatus.preparing:
        return 'En Preparación';
      case OrderStatus.ready:
        return 'Listo';
      case OrderStatus.delivered:
        return 'Entregado';
      case OrderStatus.cancelled:
        return 'Cancelado';
    }
  }

  /// Get status priority for sorting
  int get statusPriority {
    switch (status) {
      case OrderStatus.pending:
        return 1;
      case OrderStatus.preparing:
        return 2;
      case OrderStatus.ready:
        return 3;
      case OrderStatus.delivered:
        return 4;
      case OrderStatus.cancelled:
        return 5;
    }
  }
}

