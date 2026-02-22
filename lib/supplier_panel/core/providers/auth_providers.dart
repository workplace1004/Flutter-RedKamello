import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../services/auth_service.dart';
import '../services/notification_service.dart';
import '../utils/logger.dart';

/// Provider for AuthService instance
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthService();
});

/// Auth state enum
enum AuthState {
  initializing,
  authenticated,
  unauthenticated,
  inactive,
}

/// Auth controller state
class AuthControllerState {
  final AuthState state;
  final User? user;
  final String? providerId;
  final String? error;

  const AuthControllerState({
    required this.state,
    this.user,
    this.providerId,
    this.error,
  });

  AuthControllerState copyWith({
    AuthState? state,
    User? user,
    String? providerId,
    String? error,
  }) {
    return AuthControllerState(
      state: state ?? this.state,
      user: user ?? this.user,
      providerId: providerId ?? this.providerId,
      error: error ?? this.error,
    );
  }

  bool get isInitializing => state == AuthState.initializing;
  bool get isAuthenticated => state == AuthState.authenticated;
  bool get isUnauthenticated => state == AuthState.unauthenticated;
  bool get isInactive => state == AuthState.inactive;
}

/// Auth controller using Riverpod StateNotifier
class AuthController extends StateNotifier<AuthControllerState> {
  final AuthService _authService;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthController(this._authService)
      : super(
          const AuthControllerState(
            state: AuthState.initializing,
          ),
        ) {
    _initialize();
  }

  /// Initialize auth state on app start
  Future<void> _initialize() async {
    try {
      Logger.info('Initializing auth state...');

      final currentUser = _auth.currentUser;

      if (currentUser == null) {
        Logger.info('No current user found, going to login');
        state = state.copyWith(
          state: AuthState.unauthenticated,
        );
        return;
      }

      Logger.info('Current user found: ${currentUser.email}');

      // Check provider document
      final providersQuery = await _firestore
          .collection('providers')
          .where('email', isEqualTo: currentUser.email)
          .limit(1)
          .get();

      if (providersQuery.docs.isEmpty) {
        Logger.warning('Provider not found for user: ${currentUser.email}');
        await _authService.logout();
        state = state.copyWith(
          state: AuthState.unauthenticated,
        );
        return;
      }

      final providerDoc = providersQuery.docs.first;
      final providerData = providerDoc.data();
      final isActive = providerData['isActive'] == true;

      if (!isActive) {
        Logger.warning('Provider account is inactive: ${currentUser.email}');
        await _authService.logout();
        state = state.copyWith(
          state: AuthState.inactive,
          error: 'Cuenta de proveedor inactiva',
        );
        return;
      }

      Logger.info('Provider is active, user authenticated');
      state = state.copyWith(
        state: AuthState.authenticated,
        user: currentUser,
        providerId: providerDoc.id,
      );
    } catch (e, stackTrace) {
      Logger.error('Error initializing auth state', e, stackTrace);
      state = state.copyWith(
        state: AuthState.unauthenticated,
        error: 'Error al verificar autenticación',
      );
    }
  }

  /// Login with email and password
  Future<void> login(String email, String password) async {
    try {
      Logger.info('Login attempt for: $email');
      state = state.copyWith(state: AuthState.initializing);

      final user = await _authService.login(email, password);

      if (user == null) {
        state = state.copyWith(
          state: AuthState.unauthenticated,
          error: 'Error al iniciar sesión',
        );
        return;
      }

      // Get provider ID
      final providersQuery = await _firestore
          .collection('providers')
          .where('email', isEqualTo: email.trim())
          .limit(1)
          .get();

      String? providerId;
      if (providersQuery.docs.isNotEmpty) {
        providerId = providersQuery.docs.first.id;
        
        // Save FCM token to provider document
        try {
          final notificationService = NotificationService();
          final token = await FirebaseMessaging.instance.getToken();
          if (token != null) {
            await notificationService.saveTokenToProvider(providerId, token);
          }
        } catch (e) {
          Logger.warning('Error saving FCM token: $e');
        }
      }

      state = state.copyWith(
        state: AuthState.authenticated,
        user: user,
        providerId: providerId,
      );

      Logger.info('Login successful');
    } catch (e) {
      Logger.error('Login error', e);
      state = state.copyWith(
        state: AuthState.unauthenticated,
        error: e.toString().replaceAll('Exception: ', ''),
      );
    }
  }

  /// Logout current user
  Future<void> logout() async {
    try {
      Logger.info('Logging out...');
      await _authService.logout();
      state = state.copyWith(
        state: AuthState.unauthenticated,
        user: null,
        providerId: null,
        error: null,
      );
      Logger.info('Logout successful');
    } catch (e, stackTrace) {
      Logger.error('Error during logout', e, stackTrace);
      state = state.copyWith(
        error: 'Error al cerrar sesión',
      );
    }
  }

  /// Refresh auth state
  Future<void> refresh() async {
    await _initialize();
  }
}

/// Provider for AuthController
final authControllerProvider =
    StateNotifierProvider<AuthController, AuthControllerState>((ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthController(authService);
});

