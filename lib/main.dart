import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'services/biometric_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'theme/app_theme.dart';
import 'app_config.dart';

void main() {
  // Default to User flavor if running main.dart directly
  try {
    AppConfig.flavor;
  } catch (_) {
    AppConfig.flavor = Flavor.user;
  }
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final BiometricService _biometricService = BiometricService();
  bool _isAuthenticated = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authenticate(); // Initial auth
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _authenticate(); // Re-auth on resume
    }
  }

  Future<void> _authenticate() async {
    const storage = FlutterSecureStorage();
    String? role = await storage.read(key: 'user_role');

    // Only lock for Admins
    if (role == 'admin') {
      bool authenticated = await _biometricService.authenticate();
      setState(() {
        _isAuthenticated = authenticated;
      });
    } else {
      // Students/Staff or Pre-login don't need app lock
      setState(() {
        _isAuthenticated = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.isAdmin ? 'Mess Manager' : 'Mess Portal',
      theme: AppTheme.lightTheme,
      debugShowCheckedModeBanner: false,
      home: _isAuthenticated 
        ? const LoginScreen() 
        : const Scaffold(body: Center(child: CircularProgressIndicator())), 
    );
  }
}
