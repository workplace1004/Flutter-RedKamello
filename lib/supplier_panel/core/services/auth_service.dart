import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/logger.dart';
import '../constants/app_constants.dart';

/// Authentication service for supplier panel
/// 
/// Handles user authentication, token storage, and provider validation
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  /// Login with email and password
  /// 
  /// Returns the authenticated User if successful, null otherwise
  /// Blocks login if provider document has isActive == false
  Future<User?> login(String email, String password) async {
    try {
      Logger.info('Attempting login for: $email');

      // Sign in with Firebase Auth
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        Logger.warning('User credential returned null user');
        return null;
      }

      Logger.info('Firebase Auth successful for: ${user.email}');

      // Check if provider exists and is active
      final providersQuery = await _firestore
          .collection('providers')
          .where('email', isEqualTo: email.trim())
          .limit(1)
          .get();

      if (providersQuery.docs.isEmpty) {
        Logger.warning('Provider not found for email: $email');
        await _auth.signOut();
        throw Exception('Proveedor no encontrado');
      }

      final providerDoc = providersQuery.docs.first;
      final providerData = providerDoc.data();

      // Check if provider is active
      if (providerData['isActive'] != true) {
        Logger.warning('Provider account is inactive: $email');
        await _auth.signOut();
        throw Exception('Cuenta de proveedor inactiva. Por favor contacte soporte.');
      }

      Logger.info('Provider is active, login successful');

      // Get and store auth token
      final token = await user.getIdToken();
      if (token != null && token.isNotEmpty) {
        await storeTokenSecurely(token);
      }

      // Store provider ID for future reference
      await _storage.write(key: AppConstants.providerIdKey, value: providerDoc.id);

      return user;
    } on FirebaseAuthException catch (e) {
      Logger.error('Firebase Auth error during login', e);
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'Usuario no encontrado';
          break;
        case 'wrong-password':
          errorMessage = 'Contraseña incorrecta';
          break;
        case 'invalid-email':
          errorMessage = 'Email inválido';
          break;
        case 'user-disabled':
          errorMessage = 'Usuario deshabilitado';
          break;
        case 'too-many-requests':
          errorMessage = 'Demasiados intentos. Intente más tarde';
          break;
        case 'operation-not-allowed':
          errorMessage = 'Operación no permitida';
          break;
        default:
          errorMessage = 'Error de autenticación: ${e.message}';
      }
      throw Exception(errorMessage);
    } catch (e, stackTrace) {
      Logger.error('Error during login', e, stackTrace);
      rethrow;
    }
  }

  /// Logout current user
  /// 
  /// Signs out from Firebase Auth and clears stored tokens
  Future<void> logout() async {
    try {
      Logger.info('Logging out user');

      // Sign out from Firebase Auth
      await _auth.signOut();

      // Clear stored tokens
      await _storage.delete(key: AppConstants.authTokenKey);
      await _storage.delete(key: AppConstants.providerIdKey);
      await _storage.delete(key: AppConstants.userTypeKey);

      Logger.info('Logout successful');
    } catch (e, stackTrace) {
      Logger.error('Error during logout', e, stackTrace);
      rethrow;
    }
  }

  /// Get current authenticated user
  /// 
  /// Returns the current Firebase Auth user, or null if not authenticated
  User? getCurrentUser() {
    return _auth.currentUser;
  }

  /// Store authentication token securely
  /// 
  /// Uses flutter_secure_storage to store the token
  Future<void> storeTokenSecurely(String token) async {
    try {
      await _storage.write(
        key: AppConstants.authTokenKey,
        value: token,
      );
      Logger.info('Token stored securely');
    } catch (e, stackTrace) {
      Logger.error('Error storing token', e, stackTrace);
      rethrow;
    }
  }

  /// Get stored authentication token
  /// 
  /// Returns the stored token, or null if not found
  Future<String?> getStoredToken() async {
    try {
      final token = await _storage.read(key: AppConstants.authTokenKey);
      if (token != null) {
        Logger.info('Token retrieved from secure storage');
      } else {
        Logger.warning('No token found in secure storage');
      }
      return token;
    } catch (e, stackTrace) {
      Logger.error('Error retrieving token', e, stackTrace);
      return null;
    }
  }

  /// Check if user is currently authenticated
  /// 
  /// Returns true if there is a current user
  bool get isAuthenticated => _auth.currentUser != null;

  /// Get current user's email
  /// 
  /// Returns the email of the current user, or null if not authenticated
  String? get currentUserEmail => _auth.currentUser?.email;

  /// Get current user's UID
  /// 
  /// Returns the UID of the current user, or null if not authenticated
  String? get currentUserId => _auth.currentUser?.uid;

  /// Change password for the current user.
  /// Requires current password for reauthentication.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('No hay sesión activa');
    if (user.email == null || user.email!.isEmpty) {
      throw Exception('No se puede cambiar la contraseña: email no disponible');
    }
    try {
      final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(credential);
      await user.updatePassword(newPassword);
      Logger.info('Password updated successfully');
    } on FirebaseAuthException catch (e) {
      String message;
      switch (e.code) {
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Contraseña actual incorrecta';
          break;
        case 'weak-password':
          message = 'La nueva contraseña es muy débil (mínimo 6 caracteres)';
          break;
        default:
          message = e.message ?? 'Error al cambiar la contraseña';
      }
      throw Exception(message);
    }
  }
}

