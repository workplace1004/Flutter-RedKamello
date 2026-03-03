import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';

/// Repository for managing orders in Firestore
class OrderRepository {
  final FirebaseFirestore _firestore;

  OrderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Watches all active orders with optional filters
  /// 
  /// Filters:
  /// - providerId: Filter by specific provider
  /// - zone: Filter by delivery zone
  /// - status: Filter by order status
  /// 
  /// Returns a stream of orders ordered by creation date (newest first).
  /// Supports both schemas: created_at (dashboard) and createdAt (legacy).
  Stream<List<Pedido>> watchAllOrders({
    String? providerId,
    String? zone,
    EstadoPedido? status,
  }) {
    // Prefer dashboard schema: order by created_at
    Query query = _firestore.collection('orders');

    if (providerId != null && providerId.isNotEmpty) {
      query = query.where('supplier_id', isEqualTo: providerId);
    }

    if (zone != null && zone.isNotEmpty) {
      query = query.where('deliveryZone', isEqualTo: zone);
    }

    if (status != null) {
      final statusValues = _getStatusValues(status);
      query = query.where('status', whereIn: statusValues);
    }

    query = query.orderBy('created_at', descending: true);

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .where((doc) => (doc.data() as Map<String, dynamic>?)?['deleted_at'] == null)
          .map((doc) => Pedido.desdeFirestore(doc))
          .toList();
    });
  }

  /// Gets all unique provider/supplier IDs from orders (providerId or supplier_id)
  Future<List<String>> getProviderIds() async {
    try {
      final snapshot = await _firestore.collection('orders').get();
      final providerIds = <String>{};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null || data['deleted_at'] != null) continue;
        final id = data['supplier_id'] as String? ?? data['providerId'] as String?;
        if (id != null && id.isNotEmpty) {
          providerIds.add(id);
        }
      }

      return providerIds.toList();
    } catch (e) {
      throw Exception('Failed to get provider IDs: $e');
    }
  }

  /// Gets all unique delivery zones from orders
  Future<List<String>> getDeliveryZones() async {
    try {
      final snapshot = await _firestore.collection('orders').get();
      final zones = <String>{};
      
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>?;
        if (data == null || data['deleted_at'] != null) continue;
        final zone = data['deliveryZone'] as String?;
        if (zone != null && zone.isNotEmpty) {
          zones.add(zone);
        }
      }
      
      return zones.toList()..sort();
    } catch (e) {
      throw Exception('Failed to get delivery zones: $e');
    }
  }

  /// Gets provider/supplier names for given IDs (from providers and suppliers collections)
  Future<Map<String, String>> getProviderNames(List<String> providerIds) async {
    try {
      if (providerIds.isEmpty) return {};

      final names = <String, String>{};

      if (providerIds.isNotEmpty && providerIds.length <= 30) {
        final providersSnap = await _firestore
            .collection('providers')
            .where(FieldPath.documentId, whereIn: providerIds)
            .get();
        for (var doc in providersSnap.docs) {
          final data = doc.data();
          names[doc.id] = data['name'] as String? ?? '';
        }

        final suppliersSnap = await _firestore
            .collection('suppliers')
            .where(FieldPath.documentId, whereIn: providerIds)
            .get();
        for (var doc in suppliersSnap.docs) {
          final data = doc.data();
          names[doc.id] = data['name'] as String? ?? doc.id;
        }
      }

      return names;
    } catch (e) {
      throw Exception('Failed to get provider names: $e');
    }
  }

  /// Updates order status in Firestore (dashboard schema: status + updated_at).
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': status,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Maps EstadoPedido enum to possible Firestore status values
  List<String> _getStatusValues(EstadoPedido status) {
    switch (status) {
      case EstadoPedido.pendiente:
        return ['pending', 'pendiente', 'received'];
      case EstadoPedido.enPreparacion:
        return ['preparing', 'enPreparacion'];
      case EstadoPedido.enviado:
        return ['shipped', 'ready', 'listoParaDespacho'];
      case EstadoPedido.entregado:
        return ['delivered', 'entregado'];
    }
  }
}

