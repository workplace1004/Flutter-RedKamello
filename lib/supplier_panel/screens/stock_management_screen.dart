import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/supplier_product_model.dart';
import '../utils/toast_helper.dart';

class StockManagementScreen extends StatefulWidget {
  final String providerId;

  const StockManagementScreen({
    super.key,
    required this.providerId,
  });

  @override
  State<StockManagementScreen> createState() => _StockManagementScreenState();
}

class _StockManagementScreenState extends State<StockManagementScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestión de Stock'),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('provider_products')
            .where('providerId', isEqualTo: widget.providerId)
            .orderBy('name')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No hay productos asignados',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            );
          }

          final products = snapshot.data!.docs
              .map((doc) => SupplierProduct.fromFirestore(doc))
              .toList();

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return _buildProductCard(product);
            },
          );
        },
      ),
    );
  }

  Widget _buildProductCard(SupplierProduct product) {
    final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'SKU: ${product.sku}',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: product.isAvailable,
                  onChanged: (value) => _toggleProductAvailability(product, value),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'Precio: ${currencyFormat.format(product.price)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: product.stock > 0
                        ? Colors.green.shade100
                        : Colors.red.shade100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Stock: ${product.stock}',
                    style: TextStyle(
                      color: product.stock > 0
                          ? Colors.green.shade700
                          : Colors.red.shade700,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: product.stock <= 0
                        ? null
                        : () => _updateStock(product, product.stock - 1),
                    icon: const Icon(Icons.remove),
                    label: const Text('Restar'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _updateStock(product, product.stock + 1),
                    icon: const Icon(Icons.add),
                    label: const Text('Sumar'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateStock(SupplierProduct product, int newStock) async {
    if (newStock < 0) {
      ToastHelper.showError('El stock no puede ser negativo');
      return;
    }

    try {
      final updateData = {
        'stock': newStock,
        'isAvailable': newStock > 0 ? product.isAvailable : false,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('provider_products')
          .doc(product.id)
          .update(updateData);

      if (mounted) {
        if (newStock == 0) {
          ToastHelper.showInfo('Stock agotado. Producto desactivado automáticamente');
        } else {
          ToastHelper.showSuccess('Stock actualizado');
        }
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError('Error: $e');
      }
    }
  }

  Future<void> _toggleProductAvailability(
      SupplierProduct product, bool newValue) async {
    if (product.stock == 0 && newValue) {
      ToastHelper.showError('No se puede activar un producto sin stock');
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('provider_products')
          .doc(product.id)
          .update({
        'isAvailable': newValue,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ToastHelper.showSuccess(
          newValue ? 'Producto activado' : 'Producto desactivado',
        );
      }
    } catch (e) {
      if (mounted) {
        ToastHelper.showError('Error: $e');
      }
    }
  }
}

