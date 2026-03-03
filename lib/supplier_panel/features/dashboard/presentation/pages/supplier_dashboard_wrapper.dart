import 'package:flutter/material.dart';
import 'package:provider/provider.dart' as provider_package;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../../auth/general_auth_service.dart';
import '../../../../../../utils/toast_helper.dart';
import '../../../../core/models/order_model.dart';
import '../../../../core/providers/order_providers.dart';
import '../../../../core/providers/provider_providers.dart';
import '../../../../core/providers/auth_providers.dart';
import '../../../../core/services/auth_service.dart';
import '../../../orders/presentation/pages/order_detail_page.dart';
import '../../../stock/presentation/pages/stock_management_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';

/// Wrapper for Supplier Panel that works with the old Provider system
/// 
/// This bridges the old Provider-based auth with the new Riverpod-based supplier panel
class SupplierDashboardScreen extends StatelessWidget {
  const SupplierDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = provider_package.Provider.of<GeneralAuthService>(context, listen: false);
    final provider = authService.currentProvider;

    if (provider == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Wrap with ProviderScope to enable Riverpod
    // Override authControllerProvider to provide the providerId
    return ProviderScope(
      overrides: [
        // Override authControllerProvider state directly
        authControllerProvider.overrideWith((ref) {
          return _MockAuthController(provider.id);
        }),
        // Override providerDataProvider to provide provider data
        providerDataProvider(provider.id).overrideWith((ref) async {
          return {
            'id': provider.id,
            'name': provider.name,
            'email': provider.email,
            'isOpen': provider.isOpen,
            'isActive': provider.isActive,
          } as Map<String, dynamic>?;
        }),
      ],
      child: _SupplierPanelApp(providerId: provider.id),
    );
  }
}

/// Mock AuthController that provides providerId from GeneralAuthService
/// 
/// This bridges the old Provider-based auth with Riverpod
/// We create a minimal AuthService and use it to instantiate AuthController
class _MockAuthController extends AuthController {
  _MockAuthController(String providerId)
      : super(_createDummyAuthService()) {
    // Set the state directly after construction
    state = AuthControllerState(
      state: AuthState.authenticated,
      providerId: providerId,
    );
  }

  static AuthService _createDummyAuthService() {
    // Return a real AuthService instance - it won't be used for auth
    // since we're already authenticated via GeneralAuthService
    return AuthService();
  }
}

/// Supplier Panel App Widget - Just returns the dashboard content
/// We don't need a nested MaterialApp, just return the content directly
class _SupplierPanelApp extends ConsumerWidget {
  final String providerId;

  const _SupplierPanelApp({required this.providerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Just return the dashboard content directly
    // Navigation will be handled via Navigator.push/pop
    return _SupplierDashboardContent(providerId: providerId);
  }
}

/// Supplier Dashboard Content that uses Riverpod
class _SupplierDashboardContent extends ConsumerStatefulWidget {
  final String providerId;

  const _SupplierDashboardContent({required this.providerId});

  @override
  ConsumerState<_SupplierDashboardContent> createState() => _SupplierDashboardContentState();
}

class _SupplierDashboardContentState extends ConsumerState<_SupplierDashboardContent> {
  int _selectedIndex = 0;

  Future<void> _handleLogout(BuildContext context) async {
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
            child: const Text('Sí, Cerrar Sesión'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      try {
        final authService = provider_package.Provider.of<GeneralAuthService>(context, listen: false);
        await authService.logout();
        
        if (mounted) {
          ToastHelper.showInfo('Sesión cerrada');
        }
      } catch (e) {
        if (mounted) {
          ToastHelper.showError('Error al cerrar sesión: $e');
        }
      }
    }
  }

  Widget _buildDashboardScreen() {
    final ordersAsync = ref.watch(activeOrdersProvider(widget.providerId));

    Future<void> onRefreshOrders() async {
      ref.invalidate(activeOrdersProvider(widget.providerId));
      await ref.read(activeOrdersProvider(widget.providerId).future);
    }

    return ordersAsync.when(
      data: (orders) {
        final bottomPadding = 16.0 + 80.0 + MediaQuery.of(context).padding.bottom;

        if (orders.isEmpty) {
          return RefreshIndicator(
            onRefresh: onRefreshOrders,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height - 200,
                child: const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No hay pedidos activos',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: onRefreshOrders,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPadding),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final isPending = order.status == OrderStatus.received;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                elevation: isPending ? 4 : 1,
                color: isPending ? Colors.orange.shade50 : null,
                child: ListTile(
                  title: Text(
                    order.customerName,
                    style: TextStyle(
                      fontWeight: isPending ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  subtitle: Text(
                    'Total: \$${order.total.toStringAsFixed(0)} • ${order.status.name}',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    final parentScope = ProviderScope.containerOf(context);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProviderScope(
                          parent: parentScope,
                          child: OrderDetailPage(orderId: order.id),
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stack) => Center(
        child: Text('Error: $error'),
      ),
    );
  }

  Widget _buildCurrentScreen() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboardScreen();
      case 1:
        return ProviderScope(
          parent: ProviderScope.containerOf(context),
          child: const StockManagementPage(),
        );
      case 2:
        return ProviderScope(
          parent: ProviderScope.containerOf(context),
          child: const SettingsPage(),
        );
      default:
        return _buildDashboardScreen();
    }
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Panel de Proveedor';
      case 1:
        return 'Gestión de Stock';
      case 2:
        return 'Configuración';
      default:
        return 'Panel de Proveedor';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_getAppBarTitle()),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _handleLogout(context),
            tooltip: 'Cerrar Sesión',
          ),
        ],
      ),
      body: _buildCurrentScreen(),
      extendBody: true,
      bottomNavigationBar: SafeArea(
        top: false,
        bottom: false,
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
          },
          height: 60,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              selectedIcon: Icon(Icons.settings),
              label: '',
            ),
          ],
        ),
      ),
    );
  }
}

