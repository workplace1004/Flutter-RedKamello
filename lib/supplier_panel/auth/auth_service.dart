import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/supplier_provider_model.dart';
import '../services/notification_service.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  SupplierProvider? _currentProvider;
  bool _isLoading = true;
  bool _isAuthenticated = false;

  SupplierProvider? get currentProvider => _currentProvider;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _isAuthenticated;

  AuthService() {
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    try {
      // Check for stored token
      final token = await _storage.read(key: 'auth_token');
      final providerId = await _storage.read(key: 'provider_id');

      if (token != null && providerId != null) {
        // Verify token is still valid
        final user = _auth.currentUser;
        if (user != null) {
          await _loadProviderData(providerId);
        } else {
          await _clearStorage();
        }
      }
    } catch (e) {
      debugPrint('Error checking auth state: $e');
      await _clearStorage();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user == null) {
        throw Exception('Login failed');
      }

      // Find provider by email
      final providersQuery = await _firestore
          .collection('providers')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (providersQuery.docs.isEmpty) {
        await _auth.signOut();
        throw Exception('Provider not found');
      }

      final providerDoc = providersQuery.docs.first;
      final providerData = providerDoc.data();

      // Check if provider is active
      if (providerData['isActive'] != true) {
        await _auth.signOut();
        throw Exception('Provider account is inactive. Please contact support.');
      }

      // Load provider data
      await _loadProviderData(providerDoc.id);

      // Store auth token and provider ID
      final token = await userCredential.user!.getIdToken();
      await _storage.write(key: 'auth_token', value: token);
      await _storage.write(key: 'provider_id', value: providerDoc.id);

      // Subscribe to provider notifications
      try {
        final notificationService = NotificationService();
        await notificationService.subscribeToProvider(providerDoc.id);
      } catch (e) {
        debugPrint('Error subscribing to notifications: $e');
      }

      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _isLoading = false;
      _isAuthenticated = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _loadProviderData(String providerId) async {
    try {
      final providerDoc = await _firestore
          .collection('providers')
          .doc(providerId)
          .get();

      if (!providerDoc.exists) {
        throw Exception('Provider not found');
      }

      final data = providerDoc.data()!;
      _currentProvider = SupplierProvider.fromFirestore(providerDoc);

      // Verify provider is still active
      if (data['isActive'] != true) {
        await logout();
        throw Exception('Provider account has been deactivated');
      }
    } catch (e) {
      debugPrint('Error loading provider data: $e');
      await logout();
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      // Unsubscribe from notifications
      if (_currentProvider != null) {
        try {
          final notificationService = NotificationService();
          await notificationService.unsubscribeFromProvider(_currentProvider!.id);
        } catch (e) {
          debugPrint('Error unsubscribing from notifications: $e');
        }
      }

      await _auth.signOut();
      await _clearStorage();
      _currentProvider = null;
      _isAuthenticated = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error during logout: $e');
    }
  }

  Future<void> _clearStorage() async {
    try {
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'provider_id');
    } catch (e) {
      debugPrint('Error clearing storage: $e');
    }
  }

  Future<void> refreshProvider() async {
    if (_currentProvider != null) {
      await _loadProviderData(_currentProvider!.id);
      notifyListeners();
    }
  }
}

