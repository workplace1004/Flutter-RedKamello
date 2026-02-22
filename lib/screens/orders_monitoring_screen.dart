import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/order_model.dart';

class OrdersMonitoringScreen extends StatefulWidget {
  const OrdersMonitoringScreen({super.key});

  @override
  State<OrdersMonitoringScreen> createState() => _OrdersMonitoringScreenState();
}

class _OrdersMonitoringScreenState extends State<OrdersMonitoringScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitoreo de Pedidos'),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Todos'),
            Tab(text: 'Pendientes'),
            Tab(text: 'En Preparación'),
            Tab(text: 'Listos'),
            Tab(text: 'Entregados'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar pedidos...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onChanged: (value) {
                setState(() => _searchQuery = value.toLowerCase());
              },
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOrdersList(null),
                _buildOrdersList(EstadoPedido.pendiente),
                _buildOrdersList(EstadoPedido.enPreparacion),
                _buildOrdersList(EstadoPedido.listoParaDespacho),
                _buildOrdersList(EstadoPedido.entregado),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(EstadoPedido? statusFilter) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .orderBy('createdAt', descending: true)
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
          return const Center(
            child: Text('No hay pedidos'),
          );
        }

        final orders = snapshot.data!.docs
            .map((doc) => Pedido.desdeFirestore(doc))
            .where((order) {
          final matchesStatus =
              statusFilter == null || order.estado == statusFilter;
          final matchesSearch = _searchQuery.isEmpty ||
              order.nombreCliente.toLowerCase().contains(_searchQuery) ||
              order.id.toLowerCase().contains(_searchQuery) ||
              order.nombreProveedor.toLowerCase().contains(_searchQuery);
          return matchesStatus && matchesSearch;
        }).toList();

        if (orders.isEmpty) {
          return const Center(
            child: Text('No se encontraron pedidos'),
          );
        }

        final currencyFormat = NumberFormat.currency(
          symbol: '\$',
          decimalDigits: 2,
        );
        final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: orders.length,
          itemBuilder: (context, index) {
            final order = orders[index];
            final statusColor = _getStatusColor(order.estado);

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ExpansionTile(
                leading: CircleAvatar(
                  backgroundColor: statusColor,
                  child: Text(
                    order.items.length.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  order.nombreCliente,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Proveedor: ${order.nombreProveedor}'),
                    Text('Fecha: ${dateFormat.format(order.fechaCreacion)}'),
                    Text('Total: ${currencyFormat.format(order.total)}'),
                  ],
                ),
                trailing: Chip(
                  label: Text(
                    order.estado.nombreMostrado,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  backgroundColor: statusColor,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow('ID Pedido', order.id),
                        _buildInfoRow('Cliente', order.nombreCliente),
                        _buildInfoRow('Teléfono', order.telefonoCliente),
                        _buildInfoRow('Dirección', order.direccionCliente),
                        _buildInfoRow('Proveedor', order.nombreProveedor),
                        _buildInfoRow('Estado', order.estado.nombreMostrado),
                        _buildInfoRow(
                            'Total', currencyFormat.format(order.total)),
                        _buildInfoRow(
                            'Fecha',
                            dateFormat.format(order.fechaCreacion)),
                        const Divider(),
                        const Text(
                          'Productos:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...order.items.map((item) => Padding(
                              padding: const EdgeInsets.only(bottom: 4.0),
                              child: Text(
                                '${item.cantidad}x ${item.nombreProducto} - ${currencyFormat.format(item.precioTotal)}',
                              ),
                            )),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(EstadoPedido status) {
    switch (status) {
      case EstadoPedido.pendiente:
        return Colors.orange;
      case EstadoPedido.enPreparacion:
        return Colors.blue;
      case EstadoPedido.listoParaDespacho:
        return Colors.green;
      case EstadoPedido.entregado:
        return Colors.grey;
      case EstadoPedido.cancelado:
        return Colors.red;
    }
  }
}

