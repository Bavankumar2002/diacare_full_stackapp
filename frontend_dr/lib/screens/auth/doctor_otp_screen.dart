import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../dashboard/doctor_dashboard_shell.dart';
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
          backgroundColor: DoctorConstants.statusNormal,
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
      if (auth.isProfileComplete) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const DoctorDashboardShell()),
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

    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: DoctorConstants.primaryTealLight,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.lock_clock_rounded,
                            color: DoctorConstants.primaryTeal,
                            size: 30,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Enter Verification Code',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'We sent a 6-digit OTP to ${widget.countryCode} ${widget.phone}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (auth.lastDevOtp != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: DoctorConstants.primaryTeal.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: DoctorConstants.primaryTeal.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.developer_mode_rounded,
                                  color: DoctorConstants.primaryTeal,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Local Dev OTP: ${auth.lastDevOtp}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: DoctorConstants.primaryTealDark,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        TextFormField(
                          controller: _otpController,
                          keyboardType: TextInputType.number,
                          maxLength: 6,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 8,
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
                        const SizedBox(height: 22),
                        DoctorPrimaryButton(
                          label: 'Verify & Proceed',
                          icon: Icons.verified_rounded,
                          isLoading: auth.isLoading,
                          onPressed: _handleVerifyOtp,
                        ),
                        const SizedBox(height: 16),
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
        ),
      ),
    );
  }
}
