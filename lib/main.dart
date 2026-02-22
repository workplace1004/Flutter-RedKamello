import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'auth/general_auth_service.dart';
import 'screens/general_login_screen.dart';
import 'screens/super_admin_dashboard_screen.dart';
import 'supplier_panel/screens/supplier_dashboard_screen.dart';
import 'utils/toast_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Error initializing Firebase: $e');
  }
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GeneralAuthService()),
      ],
      child: MaterialApp(
        title: 'Red Kamello Network',
        debugShowCheckedModeBanner: false,
        navigatorKey: ToastHelper.navigatorKey,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          useMaterial3: true,
        ),
        home: const AuthWrapper(),
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<GeneralAuthService>(
      builder: (context, authService, _) {
        if (authService.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        
        if (authService.isSuperAdmin) {
          return const SuperAdminDashboardScreen();
        }
        
        if (authService.isSupplier) {
          return const SupplierDashboardScreen();
        }
        
        return const GeneralLoginScreen();
      },
    );
  }
}
