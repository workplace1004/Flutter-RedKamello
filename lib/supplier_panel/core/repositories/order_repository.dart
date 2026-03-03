import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart' as models;
import '../utils/logger.dart';

/// Repositorio para gestionar pedidos
class OrderRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Observa los pedidos activos de un proveedor
  /// Filtra por supplier_id. Solo estados: Pendiente, En preparación, Listo para despacho.
  Stream<List<models.Order>> watchActiveOrders(String providerId) {
    try {
      Logger.info('Observando pedidos activos del proveedor: $providerId');

      return _firestore
          .collection('orders')
          .where('supplier_id', isEqualTo: providerId)
          .snapshots()
          .map((snapshot) {
        final orders = snapshot.docs
            .map((doc) => models.Order.fromFirestore(doc))
            .where((order) =>
                order.providerId == providerId &&
                (order.status == models.OrderStatus.received ||
                    order.status == models.OrderStatus.preparing ||
                    order.status == models.OrderStatus.shipped))
            .toList();

        orders.sort((a, b) {
          final priorityComparison = a.statusPriority.compareTo(b.statusPriority);
          if (priorityComparison != 0) return priorityComparison;
          return a.createdAt.compareTo(b.createdAt);
        });

        Logger.info('Cantidad de pedidos activos: ${orders.length}');
        return orders;
      });
    } catch (e, stackTrace) {
      Logger.error('Error al observar pedidos activos', e, stackTrace);
      return Stream.value([]);
    }
  }

  /// Obtiene un pedido por ID (verifica que pertenezca al proveedor)
  Future<models.Order?> getOrderById(String orderId, String providerId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        final data = doc.data()!;
        final orderProviderId = data['supplier_id'] ?? data['providerId'];
        if (orderProviderId != providerId) {
          Logger.warning('Intento de acceder al pedido $orderId de otro proveedor');
          return null;
        }
        return models.Order.fromFirestore(doc);
      }
      return null;
    } catch (e, stackTrace) {
      Logger.error('Error al obtener pedido por ID', e, stackTrace);
      return null;
    }
  }

  /// Actualiza el estado del pedido. Flujo: Pendiente → En preparación → Listo para despacho → Entregado
  /// Verifica que el pedido pertenezca al proveedor
  Future<void> updateOrderStatus(
    String orderId,
    models.OrderStatus newStatus,
    String providerId,
  ) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final orderRef = _firestore.collection('orders').doc(orderId);
        final orderDoc = await transaction.get(orderRef);

        if (!orderDoc.exists) throw Exception('Pedido no encontrado');

        final currentData = orderDoc.data()!;
        final orderProviderId = currentData['supplier_id'] ?? currentData['providerId'];
        if (orderProviderId != providerId) {
          throw Exception('No autorizado: el pedido no pertenece a este proveedor');
        }

        final currentStatusStr = currentData['status'] as String? ?? 'received';
        final currentStatus = _parseStatus(currentStatusStr);

        if (!_isValidTransition(currentStatus, newStatus)) {
          throw Exception(
            'Transición de estado no válida: ${_statusToString(currentStatus)} -> ${_statusToString(newStatus)}',
          );
        }

        final newStatusStr = _statusToFirestore(newStatus);
        transaction.update(orderRef, {
          'status': newStatusStr,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        final historyRef = orderRef.collection('order_status_history').doc();
        transaction.set(historyRef, {
          'status': newStatusStr,
          'previousStatus': _statusToFirestore(currentStatus),
          'timestamp': FieldValue.serverTimestamp(),
          'changedBy': 'provider',
        });

        Logger.info(
          'Estado del pedido actualizado: $orderId -> ${_statusToString(currentStatus)} -> ${_statusToString(newStatus)}',
        );
      });
    } catch (e, stackTrace) {
      Logger.error('Error al actualizar estado del pedido', e, stackTrace);
      rethrow;
    }
  }

  /// Transiciones válidas: sin saltos ni retrocesos
  bool _isValidTransition(
    models.OrderStatus current,
    models.OrderStatus next,
  ) {
    final currentPriority = _getStatusPriority(current);
    final nextPriority = _getStatusPriority(next);

    if (nextPriority < currentPriority) return false;
    if (nextPriority > currentPriority + 1) return false;

    switch (current) {
      case models.OrderStatus.received:
        return next == models.OrderStatus.preparing;
      case models.OrderStatus.preparing:
        return next == models.OrderStatus.shipped;
      case models.OrderStatus.shipped:
        return next == models.OrderStatus.delivered;
      case models.OrderStatus.delivered:
        return false;
    }
  }

  /// Solo cuatro estados: Pendiente, En preparación, Listo para despacho, Entregado
  models.OrderStatus _parseStatus(String? status) {
    if (status == null) return models.OrderStatus.received;
    final s = status.toLowerCase().replaceAll(' ', '');
    switch (s) {
      case 'pending':
        return models.OrderStatus.received;
      case 'inpreparation':
        return models.OrderStatus.preparing;
      case 'readyfordispatch':
        return models.OrderStatus.shipped;
      case 'delivered':
        return models.OrderStatus.delivered;
      default:
        return models.OrderStatus.received;
    }
  }

  /// Valores de estado en Firestore (inglés para compatibilidad con dashboard)
  static String _statusToFirestore(models.OrderStatus status) {
    switch (status) {
      case models.OrderStatus.received:
        return 'Pending';
      case models.OrderStatus.preparing:
        return 'In Preparation';
      case models.OrderStatus.shipped:
        return 'Ready for Dispatch';
      case models.OrderStatus.delivered:
        return 'Delivered';
    }
  }

  int _getStatusPriority(models.OrderStatus status) {
    switch (status) {
      case models.OrderStatus.received:
        return 1;
      case models.OrderStatus.preparing:
        return 2;
      case models.OrderStatus.shipped:
        return 3;
      case models.OrderStatus.delivered:
        return 4;
    }
  }

  static String _statusToString(models.OrderStatus status) {
    return _statusToFirestore(status);
  }
}
