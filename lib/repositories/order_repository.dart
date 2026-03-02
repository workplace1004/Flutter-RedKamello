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
  /// Returns a stream of orders ordered by createdAt (newest first)
  Stream<List<Pedido>> watchAllOrders({
    String? providerId,
    String? zone,
    EstadoPedido? status,
  }) {
    Query query = _firestore.collection('orders');

    // Apply filters
    if (providerId != null && providerId.isNotEmpty) {
      query = query.where('providerId', isEqualTo: providerId);
    }

    if (zone != null && zone.isNotEmpty) {
      query = query.where('deliveryZone', isEqualTo: zone);
    }

    if (status != null) {
      // Support both English and Spanish status names
      final statusValues = _getStatusValues(status);
      query = query.where('status', whereIn: statusValues);
    }

    // Order by creation date (newest first)
    query = query.orderBy('createdAt', descending: true);

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => Pedido.desdeFirestore(doc))
          .toList();
    });
  }

  /// Gets all unique provider IDs from orders
  Future<List<String>> getProviderIds() async {
    try {
      final snapshot = await _firestore.collection('orders').get();
      final providerIds = <String>{};
      
      for (var doc in snapshot.docs) {
        final data = doc.data();
        final providerId = data['providerId'] as String?;
        if (providerId != null && providerId.isNotEmpty) {
          providerIds.add(providerId);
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
        final data = doc.data();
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

  /// Gets provider names for given provider IDs
  Future<Map<String, String>> getProviderNames(List<String> providerIds) async {
    try {
      if (providerIds.isEmpty) return {};
      
      final snapshot = await _firestore
          .collection('providers')
          .where(FieldPath.documentId, whereIn: providerIds)
          .get();
      
      final providerNames = <String, String>{};
      for (var doc in snapshot.docs) {
        final data = doc.data();
        providerNames[doc.id] = data['name'] as String? ?? '';
      }
      
      return providerNames;
    } catch (e) {
      throw Exception('Failed to get provider names: $e');
    }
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
      case EstadoPedido.cancelado:
        return ['cancelled', 'cancelado'];
    }
  }
}

