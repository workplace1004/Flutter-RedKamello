import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../supplier_panel/core/models/provider_model.dart';

enum UserType { superAdmin, supplier, none }

class GeneralAuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  static const String _superAdminEmail = 'super@admin.com';
  static const String _superAdminPassword = 'Superadmin123!'; // Note: Capital S

  UserType _userType = UserType.none;
  bool _isLoading = true;
  SupplierProvider? _currentProvider;

  UserType get userType => _userType;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _userType != UserType.none;
  bool get isSuperAdmin => _userType == UserType.superAdmin;
  bool get isSupplier => _userType == UserType.supplier;
  SupplierProvider? get currentProvider => _currentProvider;

  GeneralAuthService() {
    _checkAuthState();
  }

  Future<void> _checkAuthState() async {
    try {
      final userTypeStr = await _storage.read(key: 'user_type');
      final user = _auth.currentUser;

      if (user != null && userTypeStr != null) {
        if (userTypeStr == 'superAdmin' && user.email == _superAdminEmail) {
          _userType = UserType.superAdmin;
        } else if (userTypeStr == 'supplier') {
          final providerId = await _storage.read(key: 'provider_id');
          if (providerId != null) {
            await _loadProviderData(providerId);
          }
        }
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

      final trimmedEmail = email.trim();
      final trimmedPassword = password.trim();

      debugPrint('Login attempt: email=$trimmedEmail');

      // Check if super admin email
      final isSuperAdminEmail = trimmedEmail == _superAdminEmail;
      
      debugPrint('Is super admin email: $isSuperAdminEmail');
      
      // For super admin, we'll verify after Firebase Auth succeeds
      // This allows us to trust Firebase Auth's password validation

      // Sign in with Firebase Auth
      debugPrint('=== FIREBASE AUTH START ===');
      debugPrint('Email: $trimmedEmail');
      debugPrint('Password length: ${trimmedPassword.length}');
      debugPrint('Firebase initialized: ${Firebase.apps.isNotEmpty}');
      
      try {
        debugPrint('Attempting Firebase Auth sign in...');
        final userCredential = await _auth.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: trimmedPassword,
        );
        debugPrint('✅ LOGIN SUCCESS: ${userCredential.user?.uid}');
        debugPrint('User email: ${userCredential.user?.email}');
        debugPrint('Email verified: ${userCredential.user?.emailVerified}');
      } on FirebaseAuthException catch (e) {
        debugPrint('❌ FIREBASE AUTH ERROR: ${e.code}');
        debugPrint('MESSAGE: ${e.message}');
        debugPrint('STACK: ${e.stackTrace}');
        
        if (e.code == 'user-not-found') {
          debugPrint('User not found, attempting to create...');
          // Only create user if password matches expected value for super admin
          if (isSuperAdminEmail && trimmedPassword == _superAdminPassword) {
            debugPrint('Creating super admin user...');
            try {
              final newUser = await _auth.createUserWithEmailAndPassword(
                email: trimmedEmail,
                password: trimmedPassword,
              );
              debugPrint('✅ Super admin user created: ${newUser.user?.uid}');
            } catch (createError) {
              debugPrint('❌ Error creating super admin user: $createError');
              rethrow;
            }
          } else if (!isSuperAdminEmail) {
            // For providers, create user and verify in providers collection
            debugPrint('Creating provider user...');
            try {
              final newUser = await _auth.createUserWithEmailAndPassword(
                email: trimmedEmail,
                password: trimmedPassword,
              );
              debugPrint('✅ Provider user created: ${newUser.user?.uid}');
            } catch (createError) {
              debugPrint('❌ Error creating provider user: $createError');
              rethrow;
            }
          } else {
            debugPrint('Cannot create user - credentials invalid');
            throw Exception('Credenciales inválidas');
          }
        } else {
          debugPrint('Firebase Auth error rethrown: ${e.code}');
          rethrow;
        }
      } catch (e, stackTrace) {
        debugPrint('❌ GENERAL ERROR during Firebase Auth: $e');
        debugPrint('Error type: ${e.runtimeType}');
        debugPrint('Stack trace: $stackTrace');
        rethrow;
      }
      
      debugPrint('=== FIREBASE AUTH END ===');

      // After successful Firebase Auth, determine user type based on email
      debugPrint('=== After Firebase Auth ===');
      debugPrint('Determining user type after successful Firebase Auth...');
      debugPrint('Current user email: ${_auth.currentUser?.email}');
      debugPrint('Is super admin email: $isSuperAdminEmail');
      
      if (isSuperAdminEmail) {
        debugPrint('=== Super Admin Path ===');
        debugPrint('Setting user type to superAdmin');
        try {
          debugPrint('Writing to storage...');
          await _storage.write(key: 'user_type', value: 'superAdmin');
          debugPrint('user_type written');
          await _storage.write(key: 'admin_email', value: trimmedEmail);
          debugPrint('admin_email written');
          debugPrint('Storage write successful');

          debugPrint('Setting _userType...');
          _userType = UserType.superAdmin;
          debugPrint('_userType set to: $_userType');
          _isLoading = false;
          debugPrint('_isLoading set to false');
          debugPrint('Super admin login successful, userType: $_userType');
          debugPrint('isSuperAdmin getter: $isSuperAdmin');
          debugPrint('isAuthenticated getter: $isAuthenticated');
          debugPrint('Notifying listeners...');
          notifyListeners();
          debugPrint('Listeners notified');
          debugPrint('Login complete, returning true');
          return true;
        } catch (e, stackTrace) {
          debugPrint('Error writing to storage: $e');
          debugPrint('Stack trace: $stackTrace');
          rethrow;
        }
      }
      
      debugPrint('Not super admin, continuing to provider check...');
      
      debugPrint('Not super admin, checking providers...');

      // Check if supplier/provider
      final providersQuery = await _firestore
          .collection('providers')
          .where('email', isEqualTo: trimmedEmail)
          .limit(1)
          .get();

      if (providersQuery.docs.isEmpty) {
        throw Exception('Credenciales inválidas');
      }

      final providerDoc = providersQuery.docs.first;
      final providerData = providerDoc.data();

      // Check if provider is active
      if (providerData['isActive'] != true) {
        throw Exception('Cuenta de proveedor inactiva. Por favor contacte soporte.');
      }

      // Sign in with Firebase Auth (already done above for super admin, but need to do for providers)
      // Note: This code path is only for providers now
      try {
        await _auth.signInWithEmailAndPassword(
          email: trimmedEmail,
          password: trimmedPassword,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'user-not-found') {
          // Create provider user if it doesn't exist
          await _auth.createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: trimmedPassword,
          );
        } else {
          rethrow;
        }
      }

      // Load provider data
      await _loadProviderData(providerDoc.id);

      // Store session
      final token = await _auth.currentUser!.getIdToken();
      await _storage.write(key: 'auth_token', value: token);
      await _storage.write(key: 'provider_id', value: providerDoc.id);
      await _storage.write(key: 'user_type', value: 'supplier');

      _userType = UserType.supplier;
      _isLoading = false;
      notifyListeners();

      return true;
    } catch (e) {
      _userType = UserType.none;
      _isLoading = false;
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
        throw Exception('Proveedor no encontrado');
      }

      _currentProvider = SupplierProvider.fromFirestore(providerDoc);

      if (_currentProvider!.isActive != true) {
        await logout();
        throw Exception('Cuenta de proveedor ha sido desactivada');
      }
    } catch (e) {
      debugPrint('Error loading provider data: $e');
      await logout();
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      await _clearSession();
      _userType = UserType.none;
      _currentProvider = null;
      notifyListeners();
    } catch (e) {
      debugPrint('Error during logout: $e');
    }
  }

  Future<void> _clearSession() async {
    try {
      await _storage.delete(key: 'user_type');
      await _storage.delete(key: 'admin_email');
      await _storage.delete(key: 'auth_token');
      await _storage.delete(key: 'provider_id');
    } catch (e) {
      debugPrint('Error clearing session: $e');
    }
  }

  /// Super admin only: get display name from Firestore.
  Future<String?> getSuperAdminDisplayName() async {
    if (!isSuperAdmin) return null;
    try {
      final doc = await _firestore
          .collection('platform_settings')
          .doc('super_admin_profile')
          .get();
      return doc.data()?['displayName'] as String?;
    } catch (e) {
      debugPrint('Error reading super admin profile: $e');
      return null;
    }
  }

  /// Super admin only: update profile (e.g. display name) in Firestore.
  Future<void> updateSuperAdminProfile({String? displayName}) async {
    if (!isSuperAdmin) throw Exception('No autorizado');
    await _firestore
        .collection('platform_settings')
        .doc('super_admin_profile')
        .set({
      if (displayName != null) 'displayName': displayName,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  /// Super admin only: change password (requires current password for reauth).
  Future<void> changeSuperAdminPassword(String currentPassword, String newPassword) async {
    final user = _auth.currentUser;
    if (user == null || !isSuperAdmin) throw Exception('No autorizado');
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    await user.reauthenticateWithCredential(credential);
    await user.updatePassword(newPassword);
  }
}

