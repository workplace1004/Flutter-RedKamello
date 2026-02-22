import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AdminAuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _superAdminEmail = 'super@admin.com';
  static const String _superAdminPassword = 'superadmin123!';

  bool _isAuthenticated = false;
  bool _isLoading = true;

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;

  AdminAuthService() {
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    try {
      // Check for stored session
      final hasSession = await _storage.read(key: 'admin_session');
      final user = _auth.currentUser;

      if (hasSession == 'true' && user != null) {
        // Verify user email matches super admin
        if (user.email == _superAdminEmail) {
          _isAuthenticated = true;
        } else {
          await _clearSession();
        }
      } else {
        await _clearSession();
      }
    } catch (e) {
      debugPrint('Error checking auth state: $e');
      await _clearSession();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();

      // Validate super admin credentials
      if (email != _superAdminEmail || password != _superAdminPassword) {
        throw Exception('Credenciales inválidas');
      }

      // Sign in with Firebase Auth
      // First, check if user exists, if not create it
      try {
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          // Create super admin user if it doesn't exist
          await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
        } else {
          rethrow;
        }
      }

      // Store session
      await _storage.write(key: 'admin_session', value: 'true');
      await _storage.write(key: 'admin_email', value: email);

      _isAuthenticated = true;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _isAuthenticated = false;
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      _isLoading = true;
      notifyListeners();
      
      await _auth.signOut();
      await _clearSession();
      
      _isAuthenticated = false;
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      debugPrint('Error during logout: $e');
      _isLoading = false;
      _isAuthenticated = false;
      notifyListeners();
    }
  }

  Future<void> _clearSession() async {
    try {
      await _storage.delete(key: 'admin_session');
      await _storage.delete(key: 'admin_email');
    } catch (e) {
      debugPrint('Error clearing session: $e');
    }
  }
}

