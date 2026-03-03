import 'package:cloud_firestore/cloud_firestore.dart';

/// Estados del pedido: solo cuatro (Pendiente, En preparación, Listo para despacho, Entregado)
enum OrderStatus {
  received,   // Pendiente
  preparing,  // En preparación
  shipped,    // Listo para despacho
  delivered,  // Entregado
}

/// Modelo de pedido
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

  /// Crea Order desde documento Firestore
  /// Soporta esquema dashboard (supplier_id, customer_name, amount, created_at) y legacy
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

  /// Solo cuatro estados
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

  /// Convierte Order a Map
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

  /// Convierte OrderStatus a string para Firestore (compatibilidad dashboard)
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

  /// Nombre del estado para mostrar en la UI (español)
  String get statusDisplayName {
    switch (status) {
      case OrderStatus.received:
        return 'Pendiente';
      case OrderStatus.preparing:
        return 'En preparación';
      case OrderStatus.shipped:
        return 'Listo para despacho';
      case OrderStatus.delivered:
        return 'Entregado';
    }
  }

  /// Prioridad del estado para ordenar (1 = primero en la lista)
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
