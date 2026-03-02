import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/order_model.dart';
import '../repositories/order_repository.dart';

class AllOrdersScreen extends StatefulWidget {
  const AllOrdersScreen({super.key});

  @override
  State<AllOrdersScreen> createState() => _AllOrdersScreenState();
}

class _AllOrdersScreenState extends State<AllOrdersScreen> {
  final OrderRepository _orderRepository = OrderRepository();
  final TextEditingController _searchController = TextEditingController();

  String? _selectedProviderId;
  String? _selectedZone;
  EstadoPedido? _selectedStatus;
  String _searchQuery = '';

  List<String> _providerIds = [];
  List<String> _zones = [];
  Map<String, String> _providerNames = {};

  @override
  void initState() {
    super.initState();
    _loadFilterOptions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFilterOptions() async {
    try {
      final providerIds = await _orderRepository.getProviderIds();
      final zones = await _orderRepository.getDeliveryZones();
      final providerNames = await _orderRepository.getProviderNames(providerIds);

      if (mounted) {
        setState(() {
          _providerIds = providerIds;
          _zones = zones;
          _providerNames = providerNames;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading filters: $e')),
        );
      }
    }
  }

  Widget _buildRefreshableScroll({
    required Future<void> Function() onRefresh,
    required Widget child,
  }) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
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
                const SizedBox(width: 8),
                IconButton(
                  icon: const Icon(Icons.filter_list),
                  onPressed: _showFilterDialog,
                  tooltip: 'Filtros',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.grey[200],
                    padding: const EdgeInsets.all(16),
                  ),
                ),
                if (_hasActiveFilters())
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: _clearFilters,
                    tooltip: 'Limpiar filtros',
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.blue[100],
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
              ],
            ),
          ),
          if (_hasActiveFilters()) _buildActiveFiltersChips(),
          Expanded(
            child: StreamBuilder<List<Pedido>>(
              stream: _orderRepository.watchAllOrders(
                providerId: _selectedProviderId,
                zone: _selectedZone,
                status: _selectedStatus,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return _buildRefreshableScroll(
                    child: const Center(child: CircularProgressIndicator()),
                    onRefresh: _loadFilterOptions,
                  );
                }

                if (snapshot.hasError) {
                  return _buildRefreshableScroll(
                    onRefresh: _loadFilterOptions,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 64, color: Colors.red),
                          const SizedBox(height: 16),
                          Text('Error: ${snapshot.error}'),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => setState(() {}),
                            child: const Text('Reintentar'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return _buildRefreshableScroll(
                    onRefresh: _loadFilterOptions,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            _hasActiveFilters()
                                ? 'No hay pedidos con los filtros seleccionados'
                                : 'No hay pedidos',
                            style: const TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final allOrders = snapshot.data!;
                // Filter orders by search query
                final orders = allOrders.where((order) {
                  if (_searchQuery.isEmpty) return true;
                  final query = _searchQuery.toLowerCase();
                  return order.nombreCliente.toLowerCase().contains(query) ||
                      order.nombreProveedor.toLowerCase().contains(query) ||
                      order.id.toLowerCase().contains(query) ||
                      order.telefonoCliente.toLowerCase().contains(query) ||
                      (order.zonaEntrega?.toLowerCase().contains(query) ?? false);
                }).toList();

                // Check if filtered orders are empty
                if (orders.isEmpty && _searchQuery.isNotEmpty) {
                  return _buildRefreshableScroll(
                    onRefresh: _loadFilterOptions,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.search_off, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          const Text(
                            'No se encontraron pedidos',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                
                final currencyFormat = NumberFormat.currency(
                  symbol: '\$',
                  decimalDigits: 2,
                );
                final dateFormat = DateFormat('dd/MM/yyyy HH:mm');

                return RefreshIndicator(
                  onRefresh: _loadFilterOptions,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 100), // Extra bottom padding for navigation bar
                    itemCount: orders.length,
                    itemBuilder: (context, index) {
                      final order = orders[index];
                      final statusColor = _getStatusColor(order.estado);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 2,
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
                              Text('Proveedor: ${_providerNames[order.idProveedor] ?? order.nombreProveedor}'),
                              if (order.zonaEntrega != null)
                                Text('Zona: ${order.zonaEntrega}'),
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
                                fontWeight: FontWeight.bold,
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
                                  _buildInfoRow('Proveedor', _providerNames[order.idProveedor] ?? order.nombreProveedor),
                                  if (order.zonaEntrega != null)
                                    _buildInfoRow('Zona de Entrega', order.zonaEntrega!),
                                  _buildInfoRow('Estado', order.estado.nombreMostrado),
                                  _buildInfoRow(
                                      'Total', currencyFormat.format(order.total)),
                                  _buildInfoRow(
                                      'Fecha Creación',
                                      dateFormat.format(order.fechaCreacion)),
                                  if (order.fechaActualizacion != null)
                                    _buildInfoRow(
                                        'Última Actualización',
                                        dateFormat.format(order.fechaActualizacion!)),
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
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFiltersChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.blue.shade50,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_selectedProviderId != null)
            Chip(
              label: Text(
                'Proveedor: ${_providerNames[_selectedProviderId] ?? _selectedProviderId}',
              ),
              onDeleted: () {
                setState(() => _selectedProviderId = null);
              },
            ),
          if (_selectedZone != null)
            Chip(
              label: Text('Zona: $_selectedZone'),
              onDeleted: () {
                setState(() => _selectedZone = null);
              },
            ),
          if (_selectedStatus != null)
            Chip(
              label: Text('Estado: ${_selectedStatus!.nombreMostrado}'),
              onDeleted: () {
                setState(() => _selectedStatus = null);
              },
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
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

  bool _hasActiveFilters() {
    return _selectedProviderId != null ||
        _selectedZone != null ||
        _selectedStatus != null;
  }

  void _clearFilters() {
    setState(() {
      _selectedProviderId = null;
      _selectedZone = null;
      _selectedStatus = null;
    });
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filtros'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Provider filter
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Proveedor',
                  border: OutlineInputBorder(),
                ),
                value: _selectedProviderId,
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('Todos los proveedores'),
                  ),
                  ..._providerIds.map((id) => DropdownMenuItem<String>(
                        value: id,
                        child: Text(_providerNames[id] ?? id),
                      )),
                ],
                onChanged: (value) {
                  setState(() => _selectedProviderId = value);
                },
              ),
              const SizedBox(height: 16),
              // Zone filter
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  labelText: 'Zona de Entrega',
                  border: OutlineInputBorder(),
                ),
                value: _selectedZone,
                items: [
                  const DropdownMenuItem<String>(
                    value: null,
                    child: Text('Todas las zonas'),
                  ),
                  ..._zones.map((zone) => DropdownMenuItem<String>(
                        value: zone,
                        child: Text(zone),
                      )),
                ],
                onChanged: (value) {
                  setState(() => _selectedZone = value);
                },
              ),
              const SizedBox(height: 16),
              // Status filter
              DropdownButtonFormField<EstadoPedido>(
                decoration: const InputDecoration(
                  labelText: 'Estado',
                  border: OutlineInputBorder(),
                ),
                value: _selectedStatus,
                items: [
                  const DropdownMenuItem<EstadoPedido>(
                    value: null,
                    child: Text('Todos los estados'),
                  ),
                  ...EstadoPedido.values.map((status) => DropdownMenuItem<EstadoPedido>(
                        value: status,
                        child: Text(status.nombreMostrado),
                      )),
                ],
                onChanged: (value) {
                  setState(() => _selectedStatus = value);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _clearFilters();
              Navigator.pop(context);
            },
            child: const Text('Limpiar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Aplicar'),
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
      case EstadoPedido.enviado:
        return Colors.green;
      case EstadoPedido.entregado:
        return Colors.grey;
      case EstadoPedido.cancelado:
        return Colors.red;
    }
  }
}

