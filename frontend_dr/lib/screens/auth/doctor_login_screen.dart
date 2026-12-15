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
  final _phoneFocusNode = FocusNode();
  String _countryCode = DoctorConstants.defaultCountryCode;

  static const List<String> _countryCodes = ['+91', '+1', '+44', '+971', '+65'];

  @override
  void initState() {
    super.initState();
    _phoneFocusNode.addListener(_onFocusChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _phoneFocusNode.removeListener(_onFocusChanged);
    _phoneFocusNode.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSendOtp() async {
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();
    final auth = context.read<DoctorAuthProvider>();
    final phone = _phoneController.text.trim();
    final sent = await auth.sendOtp(phone: phone, countryCode: _countryCode);

    if (!mounted) return;

    if (sent) {
      Navigator.of(context).push(
        PageRouteBuilder(
          pageBuilder: (context, animation, secondaryAnimation) => DoctorOtpScreen(
            countryCode: _countryCode,
            phone: phone,
          ),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            const begin = Offset(1.0, 0.0);
            const end = Offset.zero;
            const curve = Curves.easeOutCubic;
            final tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
            return SlideTransition(position: animation.drive(tween), child: child);
          },
          transitionDuration: const Duration(milliseconds: 350),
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
    final size = MediaQuery.of(context).size;
    final isWide = size.width >= 820;
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? DoctorConstants.bgDark : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark ? DoctorConstants.bgDark : Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/doctor_logo.png',
                width: 28,
                height: 28,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.medical_services_rounded,
                  color: DoctorConstants.primaryTeal,
                  size: 26,
                ),
              ),
            ),
            const SizedBox(width: 8),
            RichText(
              text: TextSpan(
                text: 'DiaCare',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                  letterSpacing: -0.5,
                ),
                children: const [
                  TextSpan(
                    text: '.',
                    style: TextStyle(
                      color: DoctorConstants.primaryTeal,
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: DoctorConstants.primaryTeal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'DOCTOR',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: DoctorConstants.primaryTeal,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: isWide
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Row(
                      children: [
                        Expanded(child: _buildBrandPanel(context)),
                        const SizedBox(width: 32),
                        Expanded(child: _buildWideLoginCard(context, auth)),
                      ],
                    ),
                  ),
                ),
              )
            : SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: size.height - MediaQuery.of(context).padding.top - kToolbarHeight - 20,
                  ),
                  child: IntrinsicHeight(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (!isKeyboardOpen) _buildHeroBanner(context, size, isDark),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Text(
                              DoctorConstants.appTagline,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                                letterSpacing: -0.3,
                                height: 1.25,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                    thickness: 1,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14),
                                  child: Text(
                                    'Doctor Sign In / Register',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
                                    thickness: 1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: _buildPhoneInputField(isDark),
                          ),
                          if (auth.errorMessage != null) ...[
                            const SizedBox(height: 14),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: _buildErrorBox(auth.errorMessage!),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: DoctorPrimaryButton(
                              label: 'Send OTP',
                              icon: Icons.sms_rounded,
                              isLoading: auth.isLoading,
                              onPressed: _handleSendOtp,
                            ),
                          ),
                          const Spacer(),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
                            child: Text(
                              'By continuing, you agree to DiaCare Doctor clinical terms & verification.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                              textAlign: TextAlign.center,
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

  Widget _buildHeroBanner(BuildContext context, Size size, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        height: size.height * 0.28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [Color(0xFF134E4A), Color(0xFF1E293B), Color(0xFF0F172A)]
                : const [Color(0xFFE6F7F8), Color(0xFFF0FDF4), Color(0xFFE0F2FE)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Image.asset(
                  'assets/images/doctor_logo.png',
                  width: 96,
                  height: 96,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: DoctorConstants.primaryTeal.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(
                      Icons.medical_services_rounded,
                      color: DoctorConstants.primaryTeal,
                      size: 52,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isDark ? DoctorConstants.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_user_rounded,
                      color: DoctorConstants.primaryTeal,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Verified Clinical Portal',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneInputField(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? DoctorConstants.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _phoneFocusNode.hasFocus
              ? DoctorConstants.primaryTeal
              : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
          width: _phoneFocusNode.hasFocus ? 1.8 : 1.2,
        ),
      ),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _countryCode,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark ? Colors.white : const Color(0xFF1E293B),
                ),
                items: _countryCodes
                    .map((code) => DropdownMenuItem(value: code, child: Text(code)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _countryCode = val);
                },
              ),
            ),
          ),
          Container(
            height: 26,
            width: 1.2,
            color: isDark ? const Color(0xFF475569) : const Color(0xFFE2E8F0),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _phoneController,
              focusNode: _phoneFocusNode,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                letterSpacing: 1.0,
              ),
              decoration: const InputDecoration(
                hintText: '10-digit mobile number',
                counterText: '',
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 4),
              ),
              validator: (val) {
                final digits = (val ?? '').trim();
                if (digits.isEmpty) return 'Enter your mobile number';
                if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                  return 'Enter a valid 10-digit number';
                }
                return null;
              },
              onFieldSubmitted: (_) => _handleSendOtp(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorBox(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DoctorConstants.statusDanger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: DoctorConstants.statusDanger, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: DoctorConstants.statusDanger, fontSize: 13),
            ),
          ),
        ],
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
              fontSize: 22,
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

  Widget _buildWideLoginCard(BuildContext context, DoctorAuthProvider auth) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              _buildPhoneInputField(isDark),
              if (auth.errorMessage != null) ...[
                const SizedBox(height: 14),
                _buildErrorBox(auth.errorMessage!),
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
