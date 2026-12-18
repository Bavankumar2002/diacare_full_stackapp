import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../dashboard/doctor_dashboard_shell.dart';
import 'doctor_pending_approval_screen.dart';
import 'doctor_profile_setup_screen.dart';

class DoctorOtpScreen extends StatefulWidget {
  final String countryCode;
  final String phone;

  const DoctorOtpScreen({
    super.key,
    required this.countryCode,
    required this.phone,
  });

  @override
  State<DoctorOtpScreen> createState() => _DoctorOtpScreenState();
}

class _DoctorOtpScreenState extends State<DoctorOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  int _secondsRemaining = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _secondsRemaining = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 1) {
        timer.cancel();
        if (mounted) setState(() => _secondsRemaining = 0);
      } else {
        if (mounted) setState(() => _secondsRemaining--);
      }
    });
  }

  void _autoFillDevOtp(String code) {
    _otpController.text = code;
    _otpController.selection = TextSelection.fromPosition(
      TextPosition(offset: code.length),
    );
    setState(() {});
  }

  Future<void> _handleResendOtp() async {
    final auth = context.read<DoctorAuthProvider>();
    final sent = await auth.sendOtp(
      phone: widget.phone,
      countryCode: widget.countryCode,
    );
    if (!mounted) return;
    if (sent) {
      _startCountdown();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('OTP resent to ${widget.countryCode} ${widget.phone}'),
          backgroundColor: DoctorConstants.primaryTeal,
        ),
      );
    }
  }

  Future<void> _handleVerifyOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<DoctorAuthProvider>();
    final ok = await auth.verifyOtp(
      phone: widget.phone,
      otp: _otpController.text.trim(),
      countryCode: widget.countryCode,
    );

    if (!mounted) return;

    if (ok) {
      if (auth.isProfileComplete && auth.isApproved) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DoctorDashboardShell()),
          (_) => false,
        );
      } else if (auth.isProfileComplete) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DoctorPendingApprovalScreen()),
          (_) => false,
        );
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: true),
          ),
          (_) => false,
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Invalid OTP'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? DoctorConstants.bgDark : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? DoctorConstants.bgDark : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: isDark ? Colors.white : const Color(0xFF1E293B),
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Verification'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: const BoxDecoration(
                          color: DoctorConstants.primaryTealLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_read_rounded,
                          color: DoctorConstants.primaryTeal,
                          size: 40,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Enter Verification Code',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Sent to ${widget.countryCode} ${widget.phone}',
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          child: const Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 14,
                              color: DoctorConstants.primaryTeal,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (auth.lastDevOtp != null) ...[
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFBBF7D0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.key_rounded, color: Color(0xFF16A34A), size: 22),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Local Dev OTP',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF166534),
                                    ),
                                  ),
                                  Text(
                                    'Your 6-digit code is ${auth.lastDevOtp}',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF14532D),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                backgroundColor: const Color(0xFFDCFCE7),
                                foregroundColor: const Color(0xFF15803D),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _autoFillDevOtp(auth.lastDevOtp!),
                              icon: const Icon(Icons.touch_app_rounded, size: 16),
                              label: const Text(
                                'Auto Fill',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    TextFormField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 10,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: '••••••',
                        counterText: '',
                      ),
                      validator: (val) {
                        final code = (val ?? '').trim();
                        if (code.length != 6) return 'Enter the 6-digit OTP';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),
                    DoctorPrimaryButton(
                      label: 'Verify & Proceed',
                      icon: Icons.verified_rounded,
                      isLoading: auth.isLoading,
                      onPressed: _handleVerifyOtp,
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: _secondsRemaining > 0
                          ? Text(
                              'Resend OTP in $_secondsRemaining s',
                              style: Theme.of(context).textTheme.bodyMedium,
                            )
                          : TextButton.icon(
                              onPressed: auth.isLoading ? null : _handleResendOtp,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('Resend OTP'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
