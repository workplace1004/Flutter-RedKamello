import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../auth/general_auth_service.dart';
import '../utils/toast_helper.dart';
import 'super_admin_dashboard_screen.dart';
import 'providers_management_screen.dart';
import 'products_management_screen.dart';
import 'all_orders_screen.dart';
import 'master_product_catalog_screen.dart';
import 'business_configuration_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  final GlobalKey<ProvidersManagementScreenState> _providersScreenKey = GlobalKey();
  final GlobalKey<ProductsManagementScreenState> _productsScreenKey = GlobalKey();
  final GlobalKey<MasterProductCatalogScreenState> _masterProductScreenKey = GlobalKey();

  List<Widget> get _screens => [
    const SuperAdminDashboardScreen(),
    ProvidersManagementScreen(key: _providersScreenKey),
    ProductsManagementScreen(key: _productsScreenKey),
    const AllOrdersScreen(),
    MasterProductCatalogScreen(key: _masterProductScreenKey),
    const SettingsScreen(),
  ];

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
            child: const Text('Cerrar Sesión'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      final authService = context.read<GeneralAuthService>();
      await authService.logout();
      
      // The AuthWrapper will automatically show login screen
      // when isAuthenticated becomes false
      if (mounted) {
        ToastHelper.showInfo('Sesión cerrada');
      }
    }
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Gestión de Proveedores';
      case 2:
        return 'Gestión de Productos';
      case 3:
        return 'Todos los Pedidos';
      case 4:
        return 'Catálogo de Productos';
      case 5:
        return 'Ajustes';
      default:
        return 'Dashboard';
    }
  }

  Widget? _getFloatingActionButton() {
    switch (_selectedIndex) {
      case 1: // Providers Management
        return FloatingActionButton(
          onPressed: () {
            final providersScreenState = _providersScreenKey.currentState;
            if (providersScreenState != null) {
              providersScreenState.showAddDialog();
            }
          },
          child: const Icon(Icons.add),
        );
      case 2: // Products Management
        return FloatingActionButton(
          onPressed: () {
            final productsScreenState = _productsScreenKey.currentState;
            if (productsScreenState != null) {
              productsScreenState.showAddDialog();
            }
          },
          child: const Icon(Icons.add),
        );
      case 4: // Master Product Catalog
        return FloatingActionButton(
          onPressed: () {
            final masterProductScreenState = _masterProductScreenKey.currentState;
            if (masterProductScreenState != null) {
              masterProductScreenState.showAddDialog();
            }
          },
          child: const Icon(Icons.add),
        );
      default:
        return null;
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
      body: _screens[_selectedIndex],
      extendBody: true,
      floatingActionButton: _getFloatingActionButton(),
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
              icon: Icon(Icons.store_outlined),
              selectedIcon: Icon(Icons.store),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: '',
            ),
            NavigationDestination(
              icon: Icon(Icons.library_books_outlined),
              selectedIcon: Icon(Icons.library_books),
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

