import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/dashboard/presentation/pages/dashboard_page.dart';
import '../../features/orders/presentation/pages/orders_list_page.dart';
import '../../features/orders/presentation/pages/order_detail_page.dart';
import '../../features/stock/presentation/pages/stock_management_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../providers/auth_providers.dart';

/// Application router configuration using go_router
/// 
/// Handles navigation based on authentication state
GoRouter createAppRouter(WidgetRef ref) {
  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final authState = ref.read(authControllerProvider);

      // Show login while initializing
      if (authState.isInitializing) {
        return null; // Stay on current route
      }

      final isLoginRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final isAuthenticated = authState.isAuthenticated;

      // If not authenticated and not on login/register, redirect to login
      if (!isAuthenticated && !isLoginRoute) {
        return '/login';
      }

      // If authenticated and on login/register, redirect to dashboard
      if (isAuthenticated && isLoginRoute) {
        return '/dashboard';
      }

      // If inactive, force logout and redirect to login
      if (authState.isInactive) {
        ref.read(authControllerProvider.notifier).logout();
        return '/login';
      }

      return null; // No redirect needed
    },
    routes: [
      // Auth routes
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterPage(),
      ),

      // Dashboard route
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => const DashboardPage(),
      ),

      // Orders routes
      GoRoute(
        path: '/orders',
        builder: (context, state) => const OrdersListPage(),
      ),
      GoRoute(
        path: '/orders/:id',
        builder: (context, state) {
          final orderId = state.pathParameters['id']!;
          return OrderDetailPage(orderId: orderId);
        },
      ),

      // Stock route
      GoRoute(
        path: '/stock',
        builder: (context, state) => const StockManagementPage(),
      ),

      // Settings route
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsPage(),
      ),
    ],
  );
}

