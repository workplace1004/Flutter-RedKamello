import 'package:cloud_firestore/cloud_firestore.dart';

/// Estados del pedido: solo cuatro (Pendiente, En preparación, Listo para despacho, Entregado)
enum OrderStatus {
  received,   // Pendiente
  preparing,  // En preparación
  shipped,    // Listo para despacho
  delivered,  // Entregado
}

/// Item de línea del pedido
class OrderItem {
  final String productId;
  final String productName;
  final int quantity;
  final double unitPrice;
  final double totalPrice;

  const OrderItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
  });

  factory OrderItem.fromMap(Map<String, dynamic> map) {
    return OrderItem(
      productId: (map['productId'] ?? '') as String,
      productName: (map['productName'] ?? '') as String,
      quantity: (map['quantity'] ?? 0) is int ? (map['quantity'] as int) : ((map['quantity'] ?? 0) as num).toInt(),
      unitPrice: ((map['unitPrice'] ?? 0) as num).toDouble(),
      totalPrice: ((map['totalPrice'] ?? 0) as num).toDouble(),
    );
  }
}

/// Modelo de pedido
class Order {
  final String id;
  final String providerId;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String? deliveryZone;
  final OrderStatus status;
  final double total;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<OrderItem> items;

  const Order({
    required this.id,
    required this.providerId,
    required this.customerName,
    required this.customerPhone,
    this.customerAddress = '',
    this.deliveryZone,
    required this.status,
    required this.total,
    required this.createdAt,
    this.updatedAt,
    this.items = const [],
  });

  /// Crea Order desde documento Firestore
  /// Soporta esquema dashboard (supplier_id, customer_name, amount, created_at) y legacy
  factory Order.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final createdAt = (data['created_at'] as Timestamp?)?.toDate() ?? (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    final updatedAt = (data['updated_at'] as Timestamp?)?.toDate() ?? (data['updatedAt'] as Timestamp?)?.toDate();
    final itemsList = data['items'] as List<dynamic>?;
    final items = itemsList
        ?.map((e) => OrderItem.fromMap(e as Map<String, dynamic>))
        .toList() ?? <OrderItem>[];
    final address = (data['shipping_address_line1'] ?? data['customerAddress'] ?? data['shippingAddress'] ?? '') as String? ?? '';
    return Order(
      id: doc.id,
      providerId: (data['supplier_id'] ?? data['providerId'] ?? '') as String,
      customerName: (data['customer_name'] ?? data['customerName'] ?? '') as String,
      customerPhone: (data['customer_phone'] ?? data['customerPhone'] ?? '') as String,
      customerAddress: address,
      deliveryZone: data['deliveryZone'] as String?,
      status: _parseStatus(data['status'] as String?),
      total: ((data['amount'] ?? data['total']) as num?)?.toDouble() ?? 0.0,
      createdAt: createdAt,
      updatedAt: updatedAt,
      items: items,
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
      'customerAddress': customerAddress,
      'deliveryZone': deliveryZone,
      'status': statusToString(status),
      'total': total,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'items': items.map((e) => {
            'productId': e.productId,
            'productName': e.productName,
            'quantity': e.quantity,
            'unitPrice': e.unitPrice,
            'totalPrice': e.totalPrice,
          }).toList(),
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
