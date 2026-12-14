import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../widgets/custom_button.dart';
import 'doctor_otp_screen.dart';

class DoctorLoginScreen extends StatefulWidget {
  const DoctorLoginScreen({super.key});

  @override
  State<DoctorLoginScreen> createState() => _DoctorLoginScreenState();
}

class _DoctorLoginScreenState extends State<DoctorLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  String _countryCode = DoctorConstants.defaultCountryCode;

  static const List<String> _countryCodes = ['+91', '+1', '+44', '+971', '+65'];

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = context.read<DoctorAuthProvider>();
    final phone = _phoneController.text.trim();
    final sent = await auth.sendOtp(phone: phone, countryCode: _countryCode);

    if (!mounted) return;

    if (sent) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DoctorOtpScreen(
            countryCode: _countryCode,
            phone: phone,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Failed to send OTP.'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();
    final isWide = MediaQuery.of(context).size.width >= 820;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildBrandPanel(context)),
                        const SizedBox(width: 32),
                        Expanded(child: _buildLoginCard(context, auth)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildBrandHeaderCompact(context),
                        const SizedBox(height: 24),
                        _buildLoginCard(context, auth),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrandPanel(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(36),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.medical_services_rounded, color: Colors.white, size: 36),
          ),
          const SizedBox(height: 24),
          const Text(
            'DiaCare Doctor Portal',
            style: TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            DoctorConstants.appTagline,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 28),
          _featureRow(Icons.verified_user_rounded, 'Secure OTP-based doctor verification'),
          const SizedBox(height: 14),
          _featureRow(Icons.schedule_rounded, 'Manage morning & evening consultation slots'),
          const SizedBox(height: 14),
          _featureRow(Icons.people_alt_rounded, 'Review patient requests & history in one place'),
        ],
      ),
    );
  }

  Widget _featureRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(color: Colors.white.withValues(alpha: 0.95), fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _buildBrandHeaderCompact(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: DoctorConstants.primaryTealLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(
            Icons.medical_services_rounded,
            color: DoctorConstants.primaryTeal,
            size: 40,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'DiaCare Doctor',
          style: Theme.of(context).textTheme.displayLarge?.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 4),
        Text(
          DoctorConstants.appTagline,
          style: Theme.of(context).textTheme.bodyMedium,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildLoginCard(BuildContext context, DoctorAuthProvider auth) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Doctor Sign In / Register',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                'Step 1: Enter your mobile number to receive a 6-digit verification OTP.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Text(
                'Mobile Number',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 112,
                    child: DropdownButtonFormField<String>(
                      initialValue: _countryCode,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 15),
                      ),
                      items: _countryCodes
                          .map((code) => DropdownMenuItem(value: code, child: Text(code)))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setState(() => _countryCode = val);
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        hintText: '10-digit mobile number',
                        counterText: '',
                        prefixIcon: Icon(Icons.phone_android_rounded, size: 20),
                      ),
                      validator: (val) {
                        final digits = (val ?? '').trim();
                        if (digits.isEmpty) return 'Enter your mobile number';
                        if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                          return 'Enter a valid 10-digit number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: DoctorConstants.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: DoctorConstants.statusDanger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          auth.errorMessage!,
                          style: const TextStyle(color: DoctorConstants.statusDanger, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              DoctorPrimaryButton(
                label: 'Send OTP',
                icon: Icons.sms_rounded,
                isLoading: auth.isLoading,
                onPressed: _handleSendOtp,
              ),
              const SizedBox(height: 16),
              Text(
                'By continuing, you agree to DiaCare Doctor clinical terms & verification.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
