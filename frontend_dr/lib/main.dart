import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/api_service.dart';
import 'core/constants.dart';
import 'core/theme.dart';
import 'providers/doctor_auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/doctor_login_screen.dart';
import 'screens/auth/doctor_pending_approval_screen.dart';
import 'screens/auth/doctor_profile_setup_screen.dart';
import 'screens/dashboard/doctor_dashboard_shell.dart';
import 'screens/onboarding/doctor_splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await DoctorApiService().init();

  final themeProvider = DoctorThemeProvider();
  await themeProvider.init();

  final authProvider = DoctorAuthProvider();
  await authProvider.initSession();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<DoctorThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<DoctorAuthProvider>.value(value: authProvider),
      ],
      child: const DiaCareDoctorApp(),
    ),
  );
}

class DiaCareDoctorApp extends StatelessWidget {
  const DiaCareDoctorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<DoctorThemeProvider>();

    return MaterialApp(
      title: DoctorConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: DoctorTheme.lightTheme,
      darkTheme: DoctorTheme.darkTheme,
      themeMode: themeProv.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const DoctorSplashScreen(),
    );
  }
}

class DoctorAuthGate extends StatelessWidget {
  const DoctorAuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();

    if (!auth.isInitialized) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!auth.isAuthenticated) {
      return const DoctorLoginScreen();
    }

    if (!auth.isProfileComplete) {
      return const DoctorProfileSetupScreen(isInitialSetup: true);
    }

    if (!auth.isApproved) {
      return const DoctorPendingApprovalScreen();
    }

    return const DoctorDashboardShell();
  }
}
