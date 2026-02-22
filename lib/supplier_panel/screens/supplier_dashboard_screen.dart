import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../auth/auth_service.dart';
import '../models/supplier_order_model.dart';
import '../services/order_service.dart';
import 'order_detail_screen.dart';
import 'stock_management_screen.dart';
import '../utils/toast_helper.dart';

class SupplierDashboardScreen extends StatefulWidget {
  const SupplierDashboardScreen({super.key});

  @override
  State<SupplierDashboardScreen> createState() => _SupplierDashboardScreenState();
}

class _SupplierDashboardScreenState extends State<SupplierDashboardScreen> {
  final OrderService _orderService = OrderService();

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final provider = authService.currentProvider;

    if (provider == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de Proveedor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.store),
            onPressed: () => _showStoreToggleDialog(context, provider),
            tooltip: provider.isOpen ? 'Tienda Abierta' : 'Tienda Cerrada',
          ),
          IconButton(
            icon: const Icon(Icons.inventory),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => StockManagementScreen(providerId: provider.id),
                ),
              );
            },
            tooltip: 'Gestión de Stock',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleLogout(context, authService),
            tooltip: 'Cerrar Sesión',
          ),
        ],
      ),
      body: Column(
        children: [
          // Store Status Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            color: provider.isOpen ? Colors.green.shade50 : Colors.red.shade50,
            child: Row(
              children: [
                Icon(
                  provider.isOpen ? Icons.store : Icons.store_mall_directory_outlined,
                  color: provider.isOpen ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Text(
                  provider.isOpen ? 'Tienda Abierta' : 'Tienda Cerrada',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: provider.isOpen ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                ),
              ],
            ),
          ),
          // Orders List
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _orderService.getOrdersStream(provider.id),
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
                        const Icon(Icons.inbox, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(
                          'No hay pedidos',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Filter and sort orders
                final orders = snapshot.data!.docs
                    .map((doc) => SupplierOrder.fromFirestore(doc))
                    .where((order) =>
                        order.status == OrderStatus.pending ||
                        order.status == OrderStatus.preparing ||
                        order.status == OrderStatus.ready)
                    .toList()
                  ..sort((a, b) => a.status.priority.compareTo(b.status.priority));

                if (orders.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.check_circle, size: 64, color: Colors.green),
                        const SizedBox(height: 16),
                        Text(
                          'Todos los pedidos están completados',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _buildOrderCard(context, order);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, SupplierOrder order) {
    final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    final timeFormat = DateFormat('HH:mm');

    Color statusColor;
    IconData statusIcon;
    switch (order.status) {
      case OrderStatus.pending:
        statusColor = Colors.orange;
        statusIcon = Icons.pending;
        break;
      case OrderStatus.preparing:
        statusColor = Colors.blue;
        statusIcon = Icons.restaurant;
        break;
      case OrderStatus.ready:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.info;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailScreen(order: order),
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 16, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          order.status.displayName,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Text(
                    timeFormat.format(order.createdAt),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                order.customerName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${order.items.length} producto(s)',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ${currencyFormat.format(order.total)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Colors.grey[400],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showStoreToggleDialog(
      BuildContext context, provider) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(provider.isOpen ? 'Cerrar Tienda' : 'Abrir Tienda'),
        content: Text(
          provider.isOpen
              ? '¿Está seguro de que desea cerrar la tienda? Los clientes no podrán realizar pedidos.'
              : '¿Está seguro de que desea abrir la tienda?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(provider.isOpen ? 'Cerrar' : 'Abrir'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseFirestore.instance
            .collection('providers')
            .doc(provider.id)
            .update({
          'isOpen': !provider.isOpen,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        await context.read<AuthService>().refreshProvider();

        if (mounted) {
          ToastHelper.showSuccess(
            provider.isOpen ? 'Tienda cerrada' : 'Tienda abierta',
          );
        }
      } catch (e) {
        if (mounted) {
          ToastHelper.showError('Error: $e');
        }
      }
    }
  }

  Future<void> _handleLogout(BuildContext context, AuthService authService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cerrar Sesión'),
        content: const Text('¿Está seguro de que desea cerrar sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await authService.logout();
      if (mounted) {
        ToastHelper.showInfo('Sesión cerrada');
      }
    }
  }
}

