// =============================================================================
// DiaCare Doctor - Animated Pre-Loader (Splash) Screen
// =============================================================================

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../main.dart';
import '../../providers/doctor_auth_provider.dart';

class DoctorSplashScreen extends StatefulWidget {
  const DoctorSplashScreen({super.key});

  @override
  State<DoctorSplashScreen> createState() => _DoctorSplashScreenState();
}

class _DoctorSplashScreenState extends State<DoctorSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutBack),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeIn),
    );

    _animController.forward();
    _navigateNext();
  }

  /// Smooth bottom-to-top ("down to up") slide transition
  PageRouteBuilder<void> _buildDownToUpRoute(Widget page) {
    return PageRouteBuilder<void>(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(0.0, 1.0);
        const end = Offset.zero;
        const curve = Curves.easeOutCubic;
        final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 700),
    );
  }

  Future<void> _navigateNext() async {
    final auth = context.read<DoctorAuthProvider>();

    await Future.wait([
      Future.delayed(const Duration(milliseconds: 1800)),
      if (!auth.isInitialized) auth.initSession(),
    ]);

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      _buildDownToUpRoute(const DoctorAuthGate()),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? DoctorConstants.bgDark : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF0F172A);
    final subtitleColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final trackColor = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final badgeBg = isDark ? DoctorConstants.surfaceDark : const Color(0xFFF8FAFC);
    final badgeBorder = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final badgeText = isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Center(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: SingleChildScrollView(
                physics: const NeverScrollableScrollPhysics(),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // 1. Official DiaCare Doctor Logo
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          'assets/images/doctor_logo.png',
                          width: 140,
                          height: 140,
                          fit: BoxFit.contain,
                          errorBuilder: (ctx, e, st) => Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  DoctorConstants.primaryTeal,
                                  DoctorConstants.primaryTealDark,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            child: const Icon(
                              Icons.medical_services_rounded,
                              color: Colors.white,
                              size: 56,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 2. App Title with Branding
                      RichText(
                        text: TextSpan(
                          text: 'DiaCare',
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: titleColor,
                            letterSpacing: -0.5,
                          ),
                          children: const [
                            TextSpan(
                              text: '.',
                              style: TextStyle(
                                color: DoctorConstants.primaryTeal,
                                fontSize: 40,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 4),

                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: DoctorConstants.primaryTeal.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          'DOCTOR PORTAL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: DoctorConstants.primaryTeal,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),

                      const SizedBox(height: 10),

                      // 3. Subtitle
                      Text(
                        DoctorConstants.appTagline,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          color: subtitleColor,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.1,
                        ),
                      ),

                      const SizedBox(height: 36),

                      // 4. Modern Medical Pill Progress Bar
                      Container(
                        width: 150,
                        height: 5,
                        decoration: BoxDecoration(
                          color: trackColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: ClipRRect(
                          borderRadius: const BorderRadius.all(Radius.circular(10)),
                          child: LinearProgressIndicator(
                            backgroundColor: trackColor,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              DoctorConstants.primaryTeal,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        'Initializing doctor portal...',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),

                      const SizedBox(height: 48),

                      // 5. Medical Trust Seal
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: badgeBorder),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              color: DoctorConstants.primaryTeal,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Verified Clinical Consultation Portal',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: badgeText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
