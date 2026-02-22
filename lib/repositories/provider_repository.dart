import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/provider_model.dart';

/// Repository for managing providers in Firestore
class ProviderRepository {
  final FirebaseFirestore _firestore;

  ProviderRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Creates a new provider in Firestore
  /// 
  /// Returns the created provider document ID
  /// 
  /// Throws [Exception] if creation fails
  Future<String> createProvider({
    required String nombre,
    required String email,
    String? telefono,
    String? direccion,
    String? ciudad,
    String? zonaEntrega,
    String? urlImagen,
    bool estaAbierto = false,
    bool estaActivo = true,
    double? tasaComision,
    Map<String, dynamic>? metadatos,
  }) async {
    try {
      final providerData = {
        'name': nombre,
        'email': email,
        'phone': telefono,
        'address': direccion,
        'city': ciudad,
        'deliveryZone': zonaEntrega,
        'imageUrl': urlImagen,
        'isOpen': estaAbierto,
        'isActive': estaActivo,
        'commissionRate': tasaComision,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        if (metadatos != null) 'metadata': metadatos,
      };

      // Remove null values
      providerData.removeWhere((key, value) => value == null);

      final docRef = await _firestore
          .collection('providers')
          .add(providerData);

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create provider: $e');
    }
  }

  /// Updates an existing provider in Firestore
  /// 
  /// Only updates the fields that are provided (non-null)
  /// 
  /// Throws [ProviderNotFoundException] if provider doesn't exist
  /// Throws [Exception] if update fails
  Future<void> updateProvider(
    String providerId, {
    String? nombre,
    String? email,
    String? telefono,
    String? direccion,
    String? ciudad,
    String? zonaEntrega,
    String? urlImagen,
    bool? estaAbierto,
    bool? estaActivo,
    double? tasaComision,
    Map<String, dynamic>? metadatos,
  }) async {
    try {
      final providerRef = _firestore.collection('providers').doc(providerId);

      // Check if provider exists
      final providerDoc = await providerRef.get();
      if (!providerDoc.exists) {
        throw ProviderNotFoundException('Provider with id $providerId not found');
      }

      // Build update map with only non-null values
      final updateData = <String, dynamic>{
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (nombre != null) updateData['name'] = nombre;
      if (email != null) updateData['email'] = email;
      if (telefono != null) updateData['phone'] = telefono;
      if (direccion != null) updateData['address'] = direccion;
      if (ciudad != null) updateData['city'] = ciudad;
      if (zonaEntrega != null) updateData['deliveryZone'] = zonaEntrega;
      if (urlImagen != null) updateData['imageUrl'] = urlImagen;
      if (estaAbierto != null) updateData['isOpen'] = estaAbierto;
      if (estaActivo != null) updateData['isActive'] = estaActivo;
      if (tasaComision != null) updateData['commissionRate'] = tasaComision;
      if (metadatos != null) updateData['metadata'] = metadatos;

      await providerRef.update(updateData);
    } catch (e) {
      if (e is ProviderNotFoundException) {
        rethrow;
      }
      throw Exception('Failed to update provider: $e');
    }
  }

  /// Disables a provider by setting isActive to false
  /// 
  /// Throws [ProviderNotFoundException] if provider doesn't exist
  /// Throws [Exception] if update fails
  Future<void> disableProvider(String providerId) async {
    try {
      final providerRef = _firestore.collection('providers').doc(providerId);

      // Check if provider exists
      final providerDoc = await providerRef.get();
      if (!providerDoc.exists) {
        throw ProviderNotFoundException('Provider with id $providerId not found');
      }

      // Disable provider
      await providerRef.update({
        'isActive': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (e is ProviderNotFoundException) {
        rethrow;
      }
      throw Exception('Failed to disable provider: $e');
    }
  }

  /// Watches all providers in real-time
  /// 
  /// Returns a stream of provider lists
  /// Automatically maps Firestore documents to [ModeloProveedor] objects
  Stream<List<ModeloProveedor>> watchProviders() {
    return _firestore
        .collection('providers')
        .orderBy('name')
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ModeloProveedor.desdeFirestore(doc))
          .toList();
    });
  }

  /// Gets a single provider by ID
  /// 
  /// Returns null if provider doesn't exist
  Future<ModeloProveedor?> getProvider(String providerId) async {
    try {
      final doc = await _firestore.collection('providers').doc(providerId).get();
      if (!doc.exists) {
        return null;
      }
      return ModeloProveedor.desdeFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get provider: $e');
    }
  }
}

/// Exception thrown when provider is not found
class ProviderNotFoundException implements Exception {
  final String message;
  ProviderNotFoundException(this.message);

  @override
  String toString() => 'ProviderNotFoundException: $message';
}

