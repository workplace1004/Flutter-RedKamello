import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../utils/toast_helper.dart';
import '../auth/general_auth_service.dart';

class SupplierRegisterScreen extends StatefulWidget {
  const SupplierRegisterScreen({super.key});

  @override
  State<SupplierRegisterScreen> createState() => _SupplierRegisterScreenState();
}

class _SupplierRegisterScreenState extends State<SupplierRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;

      // Check if email already exists in providers collection
      final existingProvider = await FirebaseFirestore.instance
          .collection('providers')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();

      if (existingProvider.docs.isNotEmpty) {
        throw Exception('Este email ya está registrado');
      }

      // Create Firebase Auth user
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // Create provider document in Firestore
      final providerData = {
        'name': _nameController.text.trim(),
        'email': email,
        'phone': _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        'address': _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        'city': _cityController.text.trim().isEmpty
            ? null
            : _cityController.text.trim(),
        'isOpen': false,
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      // Remove null values
      providerData.removeWhere((key, value) => value == null);

      // Create provider document in Firestore
      final providerDocRef = await FirebaseFirestore.instance
          .collection('providers')
          .add(providerData);

      // After successful registration, the user is already signed in from createUserWithEmailAndPassword
      // So we just need to set up the auth state
      if (mounted) {
        try {
          final authService = Provider.of<GeneralAuthService>(context, listen: false);
          final currentUser = FirebaseAuth.instance.currentUser;
          
          if (currentUser != null) {
            // User is already signed in, just set up the auth state
            // Load provider data
            final providerDoc = await FirebaseFirestore.instance
                .collection('providers')
                .doc(providerDocRef.id)
                .get();
            
            if (providerDoc.exists) {
              // Store session info
              final token = await currentUser.getIdToken();
              final storage = const FlutterSecureStorage();
              if (token != null) {
                await storage.write(key: 'auth_token', value: token);
              }
              await storage.write(key: 'provider_id', value: providerDocRef.id);
              await storage.write(key: 'user_type', value: 'supplier');
              
              // Small delay to ensure Firestore indexing (if needed)
              await Future.delayed(const Duration(milliseconds: 500));
              
              // Call login to set up auth state properly
              // This will query the providers collection and set up the auth service
              try {
                final loginSuccess = await authService.login(email, password);
                
                if (loginSuccess && mounted) {
                  ToastHelper.showSuccess('Registro exitoso. Bienvenido!');
                  // Navigation will be handled by AuthWrapper in main.dart
                  Navigator.of(context).popUntil((route) => route.isFirst);
                } else {
                  if (mounted) {
                    ToastHelper.showSuccess('Registro exitoso. Por favor inicie sesión.');
                    Navigator.of(context).pop();
                  }
                }
              } catch (loginError) {
                debugPrint('Login after registration error: $loginError');
                // Even if login fails, we've stored the session, so try to refresh auth state
                // The AuthWrapper should handle this on next build
                if (mounted) {
                  ToastHelper.showSuccess('Registro exitoso. Bienvenido!');
                  Navigator.of(context).popUntil((route) => route.isFirst);
                }
              }
            } else {
              throw Exception('Error al cargar datos del proveedor');
            }
          } else {
            throw Exception('Error: Usuario no autenticado después del registro');
          }
        } catch (setupError) {
          debugPrint('Error setting up auth state after registration: $setupError');
          if (mounted) {
            ToastHelper.showSuccess('Registro exitoso. Por favor inicie sesión.');
            Navigator.of(context).pop();
          }
        }
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Error al registrar';
        if (e is FirebaseAuthException) {
          switch (e.code) {
            case 'weak-password':
              errorMessage = 'La contraseña es muy débil';
              break;
            case 'email-already-in-use':
              errorMessage = 'Este email ya está en uso';
              break;
            case 'invalid-email':
              errorMessage = 'Email inválido';
              break;
            default:
              errorMessage = 'Error: ${e.message}';
          }
        } else {
          errorMessage = e.toString();
        }
        ToastHelper.showError(errorMessage);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Proveedor'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 80,
                    width: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.person_add,
                      size: 80,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Registro de Proveedor',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Complete el formulario para registrarse',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del Proveedor *',
                      prefixIcon: Icon(Icons.store),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Ingrese el nombre del proveedor';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email *',
                      prefixIcon: Icon(Icons.email),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Ingrese su email';
                      }
                      if (!value.contains('@')) {
                        return 'Ingrese un email válido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Contraseña *',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Ingrese su contraseña';
                      }
                      if (value.length < 6) {
                        return 'La contraseña debe tener al menos 6 caracteres';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    decoration: InputDecoration(
                      labelText: 'Confirmar Contraseña *',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Confirme su contraseña';
                      }
                      if (value != _passwordController.text) {
                        return 'Las contraseñas no coinciden';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Teléfono',
                      prefixIcon: Icon(Icons.phone),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      prefixIcon: Icon(Icons.location_on),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Ciudad',
                      prefixIcon: Icon(Icons.location_city),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Registrarse'),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('¿Ya tiene cuenta? Iniciar Sesión'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

