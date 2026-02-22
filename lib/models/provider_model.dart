import 'package:cloud_firestore/cloud_firestore.dart';

class ModeloProveedor {
  final String id;
  final String nombre;
  final String email;
  final String? telefono;
  final String? direccion;
  final String? ciudad;
  final String? zonaEntrega;
  final String? urlImagen;
  final bool estaAbierto;
  final bool estaActivo;
  final double? tasaComision;
  final DateTime fechaCreacion;
  final DateTime? fechaActualizacion;
  final Map<String, dynamic>? metadatos;

  ModeloProveedor({
    required this.id,
    required this.nombre,
    required this.email,
    this.telefono,
    this.direccion,
    this.ciudad,
    this.zonaEntrega,
    this.urlImagen,
    this.estaAbierto = false,
    this.estaActivo = true,
    this.tasaComision,
    required this.fechaCreacion,
    this.fechaActualizacion,
    this.metadatos,
  });

  factory ModeloProveedor.desdeFirestore(DocumentSnapshot documento) {
    final datos = documento.data() as Map<String, dynamic>;
    return ModeloProveedor(
      id: documento.id,
      nombre: datos['name'] ?? '',
      email: datos['email'] ?? '',
      telefono: datos['phone'],
      direccion: datos['address'],
      ciudad: datos['city'],
      zonaEntrega: datos['deliveryZone'],
      urlImagen: datos['imageUrl'],
      estaAbierto: datos['isOpen'] ?? false,
      estaActivo: datos['isActive'] ?? true,
      tasaComision: datos['commissionRate'] != null
          ? (datos['commissionRate'] as num).toDouble()
          : null,
      fechaCreacion: (datos['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fechaActualizacion: (datos['updatedAt'] as Timestamp?)?.toDate(),
      metadatos: datos['metadata'] != null
          ? Map<String, dynamic>.from(datos['metadata'])
          : null,
    );
  }
}

