import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/order_model.dart';

/// Repositorio para gestionar pedidos en Firestore
class OrderRepository {
  final FirebaseFirestore _firestore;

  OrderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Observa todos los pedidos activos con filtros opcionales (proveedor, zona, estado)
  /// Ordenados por fecha de creación (más recientes primero)
  Stream<List<Pedido>> watchAllOrders({
    String? providerId,
    String? zone,
    EstadoPedido? status,
  }) {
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

  /// Obtiene todos los ID de proveedor únicos de los pedidos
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
      throw Exception('Error al obtener ID de proveedores: $e');
    }
  }

  /// Obtiene todas las zonas de entrega únicas de los pedidos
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
      throw Exception('Error al obtener zonas de entrega: $e');
    }
  }

  /// Obtiene los nombres de proveedores para los ID dados (colecciones providers y suppliers)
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
      throw Exception('Error al obtener nombres de proveedores: $e');
    }
  }

  /// Actualiza el estado del pedido en Firestore
  Future<void> updateOrderStatus(String orderId, String status) async {
    await _firestore.collection('orders').doc(orderId).update({
      'status': status,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }

  /// Mapea EstadoPedido a los valores posibles en Firestore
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

