import 'package:cloud_firestore/cloud_firestore.dart';

class Producto {
  final String id;
  final String nombre;
  final String sku;
  final String? descripcion;
  final String? urlImagen;
  final String categoria;
  final double precio;
  final int stock;
  final bool estaDisponible;
  final bool estaActivo;
  final String? idProveedor;
  final DateTime fechaCreacion;
  final DateTime? fechaActualizacion;

  Producto({
    required this.id,
    required this.nombre,
    required this.sku,
    this.descripcion,
    this.urlImagen,
    required this.categoria,
    required this.precio,
    required this.stock,
    this.estaDisponible = true,
    this.estaActivo = true,
    this.idProveedor,
    required this.fechaCreacion,
    this.fechaActualizacion,
  });

  factory Producto.desdeFirestore(DocumentSnapshot documento) {
    final datos = documento.data() as Map<String, dynamic>;
    return Producto(
      id: documento.id,
      nombre: datos['name'] ?? '',
      sku: datos['sku'] ?? '',
      descripcion: datos['description'],
      urlImagen: datos['imageUrl'],
      categoria: datos['category'] ?? '',
      precio: (datos['price'] ?? 0.0).toDouble(),
      stock: datos['stock'] ?? 0,
      estaDisponible: datos['isAvailable'] ?? true,
      estaActivo: datos['isActive'] ?? true,
      idProveedor: datos['providerId'],
      fechaCreacion: (datos['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      fechaActualizacion: (datos['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

