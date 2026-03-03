import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart' as models;
import '../utils/logger.dart';

/// Repository for managing orders
class OrderRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Watch active orders for a provider/supplier
  ///
  /// Supports both Firestore schemas: supplier_id (dashboard) and providerId (legacy).
  /// Returns a stream of orders filtered by supplier_id or providerId matching the given provider.
  /// Status filter: received, preparing, shipped (and dashboard equivalents).
  Stream<List<models.Order>> watchActiveOrders(String providerId) {
    try {
      Logger.info('Watching active orders for provider: $providerId');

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

        Logger.info('Active orders count: ${orders.length}');
        return orders;
      });
    } catch (e, stackTrace) {
      Logger.error('Error watching active orders', e, stackTrace);
      return Stream.value([]);
    }
  }

  /// Get order by ID (verifies it belongs to the provider)
  Future<models.Order?> getOrderById(String orderId, String providerId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        final data = doc.data()!;
        final orderProviderId = data['supplier_id'] ?? data['providerId'];
        if (orderProviderId != providerId) {
          Logger.warning('Attempted to access order $orderId from different provider');
          return null;
        }
        return models.Order.fromFirestore(doc);
      }
      return null;
    } catch (e, stackTrace) {
      Logger.error('Error getting order by ID', e, stackTrace);
      return null;
    }
  }

  /// Update order status. Valid flow: received → preparing → shipped → delivered
  /// Security: verifies order belongs to the provider
  Future<void> updateOrderStatus(
    String orderId,
    models.OrderStatus newStatus,
    String providerId,
  ) async {
    try {
      await _firestore.runTransaction((transaction) async {
        final orderRef = _firestore.collection('orders').doc(orderId);
        final orderDoc = await transaction.get(orderRef);

        if (!orderDoc.exists) throw Exception('Order not found');

        final currentData = orderDoc.data()!;
        final orderProviderId = currentData['supplier_id'] ?? currentData['providerId'];
        if (orderProviderId != providerId) {
          throw Exception('Unauthorized: Order does not belong to this provider');
        }

        final currentStatusStr = currentData['status'] as String? ?? 'received';
        final currentStatus = _parseStatus(currentStatusStr);

        if (!_isValidTransition(currentStatus, newStatus)) {
          throw Exception(
            'Invalid status transition: ${_statusToString(currentStatus)} -> ${_statusToString(newStatus)}',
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
          'Order status updated: $orderId -> ${_statusToString(currentStatus)} -> ${_statusToString(newStatus)}',
        );
      });
    } catch (e, stackTrace) {
      Logger.error('Error updating order status', e, stackTrace);
      rethrow;
    }
  }

  /// Valid transitions: received→preparing→shipped→delivered (no skip, no backward)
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

  /// Only four statuses: Pending, In Preparation, Ready for Dispatch, Delivered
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

  /// Firestore status: Pending, In Preparation, Ready for Dispatch, Delivered only
  String _statusToFirestore(models.OrderStatus status) {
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
