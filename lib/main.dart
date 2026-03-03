import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'auth/general_auth_service.dart';
import 'screens/general_login_screen.dart';
import 'screens/home_screen.dart';
import 'supplier_panel/features/dashboard/presentation/pages/supplier_dashboard_wrapper.dart';
import 'utils/toast_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  debugPrint('=== FIREBASE INITIALIZATION START ===');
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    debugPrint('✅ Firebase initialized successfully');
    debugPrint('Firebase apps count: ${Firebase.apps.length}');
  } catch (e, stackTrace) {
    debugPrint('❌ Error initializing Firebase: $e');
    debugPrint('Stack trace: $stackTrace');
    // Don't continue if Firebase fails to initialize
    rethrow;
  }
  debugPrint('=== FIREBASE INITIALIZATION END ===');
  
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
        title: 'Red Kamello',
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
          return Scaffold(
            backgroundColor: Colors.white,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/logo.png',
                    height: 120,
                    width: 120,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => Icon(
                      Icons.store,
                      size: 120,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'loading ...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        
        if (authService.isSuperAdmin) {
          return const HomeScreen();
        }
        
        if (authService.isSupplier) {
          return const SupplierDashboardScreen();
        }
        
        return const GeneralLoginScreen();
      },
    );
  }
}
