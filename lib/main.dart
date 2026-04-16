//JULIANNA REIGH DENOLAN
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'theme.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/complete_profile_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const AuthWrapper(),
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  late StreamSubscription<AuthState> _subscription;
  RegistrationStatus? _registrationStatus;

  @override
  void initState() {
    super.initState();
    _subscription = SupabaseConfig.client.auth.onAuthStateChange.listen((
      authState,
    ) {
      if (mounted) {
        _refreshStatus();
      }
    });
    _refreshStatus();
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    final status = await AuthService.checkUserRegistrationStatus();
    if (mounted) {
      setState(() => _registrationStatus = status);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_registrationStatus == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    switch (_registrationStatus!) {
      case RegistrationStatus.notLoggedIn:
        return LoginScreen(onAuthChanged: _refreshStatus);
      case RegistrationStatus.loggedInMissingProfile:
      case RegistrationStatus.loggedInMissingStudent:
      case RegistrationStatus.loggedInIncompleteStudentProfile:
        return const CompleteProfileScreen();
      case RegistrationStatus.fullyRegistered:
        return const DashboardScreen();
    }
  }
}
