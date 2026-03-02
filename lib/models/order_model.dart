import 'package:cloud_firestore/cloud_firestore.dart';

enum EstadoPedido {
  pendiente,   // Received
  enPreparacion,
  enviado,     // Shipped (replaces listoParaDespacho in flow)
  entregado,
  cancelado,
}

extension ExtensionEstadoPedido on EstadoPedido {
  String get nombreMostrado {
    switch (this) {
      case EstadoPedido.pendiente:
        return 'Recibido';
      case EstadoPedido.enPreparacion:
        return 'En Preparación';
      case EstadoPedido.enviado:
        return 'Enviado';
      case EstadoPedido.entregado:
        return 'Entregado';
      case EstadoPedido.cancelado:
        return 'Cancelado';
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
    final datos = documento.data() as Map<String, dynamic>;
    return Pedido(
      id: documento.id,
      idProveedor: datos['providerId'] ?? '',
      nombreProveedor: datos['providerName'] ?? '',
      idCliente: datos['customerId'] ?? '',
      nombreCliente: datos['customerName'] ?? '',
      telefonoCliente: datos['customerPhone'] ?? '',
      direccionCliente: datos['customerAddress'] ?? '',
      items: (datos['items'] as List<dynamic>?)
              ?.map((itemPedido) => ItemPedido.desdeMapa(itemPedido as Map<String, dynamic>))
              .toList() ??
          [],
      estado: _mapStatusToEstado(datos['status'] as String?),
      total: (datos['total'] ?? 0.0).toDouble(),
      fechaCreacion: (datos['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fechaActualizacion: (datos['updatedAt'] as Timestamp?)?.toDate(),
      zonaEntrega: datos['deliveryZone'],
    );
  }

  static EstadoPedido _mapStatusToEstado(String? status) {
    if (status == null) return EstadoPedido.pendiente;
    switch (status.toLowerCase()) {
      case 'pending':
      case 'pendiente':
      case 'received':
        return EstadoPedido.pendiente;
      case 'preparing':
      case 'enpreparacion':
        return EstadoPedido.enPreparacion;
      case 'ready':
      case 'listoparadespacho':
      case 'shipped':
        return EstadoPedido.enviado;
      case 'delivered':
      case 'entregado':
        return EstadoPedido.entregado;
      case 'cancelled':
      case 'cancelado':
        return EstadoPedido.cancelado;
      default:
        return EstadoPedido.pendiente;
    }
  }
}

