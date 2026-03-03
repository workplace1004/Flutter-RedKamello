import 'package:cloud_firestore/cloud_firestore.dart';

/// Only four statuses: Pending, In Preparation, Ready for Dispatch, Delivered
enum EstadoPedido {
  pendiente,
  enPreparacion,
  enviado,
  entregado,
}

extension ExtensionEstadoPedido on EstadoPedido {
  /// Display labels: Pendiente, En Preparación, Listo para Despacho, Entregado.
  String get nombreMostrado {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'Pendiente';
      case EstadoPedido.enPreparacion:
        return 'En Preparación';
      case EstadoPedido.enviado:
        return 'Listo para Despacho';
      case EstadoPedido.entregado:
        return 'Entregado';
    }
  }

  /// Next status in the workflow, or null if already final (entregado).
  EstadoPedido? get nextEstado {
    switch (this) {
      case EstadoPedido.pendiente:
        return EstadoPedido.enPreparacion;
      case EstadoPedido.enPreparacion:
        return EstadoPedido.enviado;
      case EstadoPedido.enviado:
        return EstadoPedido.entregado;
      case EstadoPedido.entregado:
        return null;
    }
  }

  /// Firestore status string (dashboard schema): Pending, In Preparation, Ready for Dispatch, Delivered
  String get toFirestoreStatus {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'Pending';
      case EstadoPedido.enPreparacion:
        return 'In Preparation';
      case EstadoPedido.enviado:
        return 'Ready for Dispatch';
      case EstadoPedido.entregado:
        return 'Delivered';
    }
  }
}

class ItemPedido {
  final String idProducto;
  final String nombreProducto;
  final int cantidad;
  final double precioUnitario;
  final double precioTotal;

  ItemPedido({
    required this.idProducto,
    required this.nombreProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.precioTotal,
  });

  factory ItemPedido.desdeMapa(Map<String, dynamic> mapa) {
    return ItemPedido(
      idProducto: mapa['productId'] ?? '',
      nombreProducto: mapa['productName'] ?? '',
      cantidad: mapa['quantity'] ?? 0,
      precioUnitario: (mapa['unitPrice'] ?? 0.0).toDouble(),
      precioTotal: (mapa['totalPrice'] ?? 0.0).toDouble(),
    );
  }
}

class Pedido {
  final String id;
  final String idProveedor;
  final String nombreProveedor;
  final String idCliente;
  final String nombreCliente;
  final String telefonoCliente;
  final String direccionCliente;
  final List<ItemPedido> items;
  final EstadoPedido estado;
  final double total;
  final DateTime fechaCreacion;
  final DateTime? fechaActualizacion;
  final String? zonaEntrega;

  Pedido({
    required this.id,
    required this.idProveedor,
    required this.nombreProveedor,
    required this.idCliente,
    required this.nombreCliente,
    required this.telefonoCliente,
    required this.direccionCliente,
    required this.items,
    required this.estado,
    required this.total,
    required this.fechaCreacion,
    this.fechaActualizacion,
    this.zonaEntrega,
  });

  factory Pedido.desdeFirestore(DocumentSnapshot documento) {
    final datos = documento.data() as Map<String, dynamic>? ?? {};
    // Support both schemas: dashboard (supplier_id, customer_name, created_at, amount)
    // and legacy (providerId, customerName, createdAt, total)
    final createdAt = datos['created_at'] as Timestamp? ?? datos['createdAt'] as Timestamp?;
    final updatedAt = datos['updated_at'] as Timestamp? ?? datos['updatedAt'] as Timestamp?;
    return Pedido(
      id: documento.id,
      idProveedor: datos['supplier_id']?.toString() ?? datos['providerId']?.toString() ?? '',
      nombreProveedor: datos['providerName']?.toString() ?? '',
      idCliente: datos['customerId']?.toString() ?? '',
      nombreCliente: datos['customer_name']?.toString() ?? datos['customerName']?.toString() ?? '',
      telefonoCliente: datos['customer_phone']?.toString() ?? datos['customerPhone']?.toString() ?? '',
      direccionCliente: datos['shipping_address_line1']?.toString() ??
          datos['customerAddress']?.toString() ??
          '',
      items: (datos['items'] as List<dynamic>?)
              ?.map((itemPedido) => ItemPedido.desdeMapa(itemPedido as Map<String, dynamic>))
              .toList() ??
          [],
      estado: _mapStatusToEstado(datos['status'] as String?),
      total: ((datos['amount'] ?? datos['total']) ?? 0.0).toDouble(),
      fechaCreacion: createdAt?.toDate() ?? DateTime.now(),
      fechaActualizacion: updatedAt?.toDate(),
      zonaEntrega: datos['deliveryZone']?.toString(),
    );
  }

  /// Only four statuses: Pending, In Preparation, Ready for Dispatch, Delivered
  static EstadoPedido _mapStatusToEstado(String? status) {
    if (status == null) return EstadoPedido.pendiente;
    final s = status.toLowerCase().replaceAll(' ', '');
    switch (s) {
      case 'pending':
      case 'pendiente':
        return EstadoPedido.pendiente;
      case 'inpreparation':
      case 'enpreparacion':
        return EstadoPedido.enPreparacion;
      case 'readyfordispatch':
      case 'listoparadespacho':
        return EstadoPedido.enviado;
      case 'delivered':
      case 'entregado':
        return EstadoPedido.entregado;
      default:
        return EstadoPedido.pendiente;
    }
  }
}

