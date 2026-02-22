import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/supplier_order_model.dart';

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<QuerySnapshot> getOrdersStream(String providerId) {
    return _firestore
        .collection('orders')
        .where('providerId', isEqualTo: providerId)
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<SupplierOrder?> getOrderById(String orderId) async {
    try {
      final doc = await _firestore.collection('orders').doc(orderId).get();
      if (doc.exists) {
        return SupplierOrder.fromFirestore(doc);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  Future<bool> updateOrderStatus(
    String orderId,
    OrderStatus newStatus,
    OrderStatus currentStatus,
  ) async {
    try {
      // Validate status transition
      if (!_isValidTransition(currentStatus, newStatus)) {
        throw Exception('Transición de estado no válida');
      }

      final batch = _firestore.batch();

      // Update order status
      final orderRef = _firestore.collection('orders').doc(orderId);
      batch.update(orderRef, {
        'status': newStatus.firestoreValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Log status history
      final historyRef = orderRef.collection('order_status_history').doc();
      batch.set(historyRef, {
        'status': newStatus.firestoreValue,
        'timestamp': FieldValue.serverTimestamp(),
        'changedBy': 'provider',
      });

      await batch.commit();
      return true;
    } catch (e) {
      return false;
    }
  }

  bool _isValidTransition(OrderStatus current, OrderStatus next) {
    // Prevent going backwards
    if (next.priority < current.priority) {
      return false;
    }

    // Prevent skipping states
    if (next.priority > current.priority + 1) {
      return false;
    }

    // Only allow valid transitions
    switch (current) {
      case OrderStatus.pending:
        return next == OrderStatus.preparing;
      case OrderStatus.preparing:
        return next == OrderStatus.ready;
      case OrderStatus.ready:
        return next == OrderStatus.delivered;
      case OrderStatus.delivered:
      case OrderStatus.cancelled:
        return false;
    }
  }
}

