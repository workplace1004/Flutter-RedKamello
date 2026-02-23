import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart' as models;
import '../utils/logger.dart';

/// Repository for managing orders
class OrderRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Watch active orders for a provider
  /// 
  /// Returns a stream of orders filtered by:
  /// - providerId matches the given provider
  /// - status is one of: pending, preparing, ready
  /// 
  /// Orders are sorted by priority:
  /// 1. pending (first)
  /// 2. preparing (second)
  /// 3. ready (third)
  Stream<List<models.Order>> watchActiveOrders(String providerId) {
    try {
      Logger.info('Watching active orders for provider: $providerId');

      return _firestore
          .collection('orders')
          .where('providerId', isEqualTo: providerId)
          .snapshots()
          .map((snapshot) {
        // Convert documents to Order objects
        final orders = snapshot.docs
            .map((doc) => models.Order.fromFirestore(doc))
            .where((order) =>
                order.status == models.OrderStatus.pending ||
                order.status == models.OrderStatus.preparing ||
                order.status == models.OrderStatus.ready)
            .toList();

        // Sort by priority: pending first, preparing second, ready third
        orders.sort((a, b) {
          // First sort by status priority
          final priorityComparison = a.statusPriority.compareTo(b.statusPriority);
          if (priorityComparison != 0) {
            return priorityComparison;
          }
          // If same priority, sort by createdAt (oldest first)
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

  /// Get order by ID
  /// 
  /// Verifies that the order belongs to the specified provider
  /// Returns null if order doesn't exist or doesn't belong to provider
  Future<models.Order?> getOrderById(String orderId, String providerId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        final data = doc.data()!;
        // Security check: verify order belongs to this provider
        if (data['providerId'] != providerId) {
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

  /// Update order status with strict validation
  /// 
  /// Only allows valid transitions:
  /// - pending -> preparing
  /// - preparing -> ready
  /// - ready -> delivered
  /// 
  /// Prevents skipping states and going backwards
  /// 
  /// Security: Verifies order belongs to the specified provider
  Future<void> updateOrderStatus(
    String orderId,
    models.OrderStatus newStatus,
    String providerId,
  ) async {
    try {
      await _firestore.runTransaction((transaction) async {
        // Fetch current order
        final orderRef = _firestore.collection('orders').doc(orderId);
        final orderDoc = await transaction.get(orderRef);

        if (!orderDoc.exists) {
          throw Exception('Order not found');
        }

        final currentData = orderDoc.data()!;
        
        // Security check: verify order belongs to this provider
        if (currentData['providerId'] != providerId) {
          throw Exception('Unauthorized: Order does not belong to this provider');
        }
        
        final currentStatusStr = currentData['status'] as String? ?? 'pending';
        final currentStatus = _parseStatus(currentStatusStr);

        // Validate transition
        if (!_isValidTransition(currentStatus, newStatus)) {
          throw Exception(
            'Invalid status transition: ${_statusToString(currentStatus)} -> ${_statusToString(newStatus)}',
          );
        }

        // Update order status
        transaction.update(orderRef, {
          'status': _statusToString(newStatus),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Add entry to order_status_history subcollection
        final historyRef = orderRef.collection('order_status_history').doc();
        transaction.set(historyRef, {
          'status': _statusToString(newStatus),
          'previousStatus': _statusToString(currentStatus),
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

  /// Validate status transition
  bool _isValidTransition(
    models.OrderStatus current,
    models.OrderStatus next,
  ) {
    // Get priority values
    final currentPriority = _getStatusPriority(current);
    final nextPriority = _getStatusPriority(next);

    // Prevent going backwards
    if (nextPriority < currentPriority) {
      return false;
    }

    // Prevent skipping states
    if (nextPriority > currentPriority + 1) {
      return false;
    }

    // Only allow valid transitions
    switch (current) {
      case models.OrderStatus.pending:
        return next == models.OrderStatus.preparing;
      case models.OrderStatus.preparing:
        return next == models.OrderStatus.ready;
      case models.OrderStatus.ready:
        return next == models.OrderStatus.delivered;
      case models.OrderStatus.delivered:
      case models.OrderStatus.cancelled:
        return false; // Cannot transition from final states
    }
  }

  /// Parse status string to OrderStatus enum
  models.OrderStatus _parseStatus(String? status) {
    if (status == null) return models.OrderStatus.pending;
    switch (status.toLowerCase()) {
      case 'pending':
        return models.OrderStatus.pending;
      case 'preparing':
        return models.OrderStatus.preparing;
      case 'ready':
        return models.OrderStatus.ready;
      case 'delivered':
        return models.OrderStatus.delivered;
      case 'cancelled':
        return models.OrderStatus.cancelled;
      default:
        return models.OrderStatus.pending;
    }
  }

  /// Get status priority
  int _getStatusPriority(models.OrderStatus status) {
    switch (status) {
      case models.OrderStatus.pending:
        return 1;
      case models.OrderStatus.preparing:
        return 2;
      case models.OrderStatus.ready:
        return 3;
      case models.OrderStatus.delivered:
        return 4;
      case models.OrderStatus.cancelled:
        return 5;
    }
  }

  /// Convert OrderStatus to string
  static String _statusToString(models.OrderStatus status) {
    switch (status) {
      case models.OrderStatus.pending:
        return 'pending';
      case models.OrderStatus.preparing:
        return 'preparing';
      case models.OrderStatus.ready:
        return 'ready';
      case models.OrderStatus.delivered:
        return 'delivered';
      case models.OrderStatus.cancelled:
        return 'cancelled';
    }
  }
}

