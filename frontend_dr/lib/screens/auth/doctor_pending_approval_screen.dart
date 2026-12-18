import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../providers/doctor_auth_provider.dart';
import '../dashboard/doctor_dashboard_shell.dart';
import 'doctor_profile_setup_screen.dart';

class DoctorPendingApprovalScreen extends StatefulWidget {
  const DoctorPendingApprovalScreen({super.key});

  @override
  State<DoctorPendingApprovalScreen> createState() =>
      _DoctorPendingApprovalScreenState();
}

class _DoctorPendingApprovalScreenState
    extends State<DoctorPendingApprovalScreen> {
  bool _isChecking = false;

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);
    final auth = context.read<DoctorAuthProvider>();
    await auth.refreshProfile();
    if (!mounted) return;
    setState(() => _isChecking = false);

    if (auth.isApproved) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DoctorDashboardShell()),
        (_) => false,
      );
    } else {
      final status = auth.doctor?.approvalStatus ?? 'pending';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            status == 'rejected'
                ? 'Registration was rejected. Please update your details or ID proof.'
                : 'Your ID proof is still under admin review.',
          ),
          backgroundColor: status == 'rejected'
              ? DoctorConstants.statusDanger
              : DoctorConstants.statusWarning,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();
    final doc = auth.doctor;
    final status = doc?.approvalStatus ?? 'pending';
    final isRejected = status == 'rejected';
    final reason = doc?.rejectionReason ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account Verification'),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => auth.logout(),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: (isRejected
                              ? DoctorConstants.statusDanger
                              : DoctorConstants.statusWarning)
                          .withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isRejected
                          ? Icons.cancel_outlined
                          : Icons.verified_user_outlined,
                      size: 42,
                      color: isRejected
                          ? DoctorConstants.statusDanger
                          : DoctorConstants.statusWarning,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isRejected
                        ? 'Verification Rejected'
                        : 'Pending Admin Approval',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isRejected
                        ? (reason.isNotEmpty
                            ? 'Reason: $reason\n\nPlease update your profile and re-upload your Doctor ID Proof.'
                            : 'Your registration was declined by the admin. Please update your details and re-upload your Doctor ID Proof.')
                        : 'Thank you for submitting your profile and Doctor ID Proof. Once the Admin approves your account on the Admin website, you will have full access to the DiaCare Doctor app.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: _isChecking ? null : _checkStatus,
                      icon: _isChecking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.refresh_rounded, size: 20),
                      label: Text(
                        _isChecking ? 'Checking...' : 'Check Approval Status',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DoctorProfileSetupScreen(
                              isInitialSetup: false,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.badge_outlined, size: 18),
                      label: const Text('Edit Profile / Re-upload ID Proof'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
