import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants.dart';
import '../../models/consultation_models.dart';
import '../../models/doctor_model.dart';
import '../../providers/doctor_auth_provider.dart';
import '../auth/doctor_login_screen.dart';
import '../auth/doctor_profile_setup_screen.dart';
import 'dashboard_sections.dart';

class DoctorDashboardShell extends StatefulWidget {
  const DoctorDashboardShell({super.key});

  @override
  State<DoctorDashboardShell> createState() => _DoctorDashboardShellState();
}

class _DoctorDashboardShellState extends State<DoctorDashboardShell> {
  int _selectedIndex = 0;

  late List<PatientRequestItem> _requests;
  late List<AppointmentItem> _appointments;
  late List<PatientHistoryItem> _history;
  late List<DoctorNotificationItem> _notifications;

  static const List<_MenuItem> _menuItems = [
    _MenuItem('Dashboard', Icons.dashboard_rounded),
    _MenuItem('My Profile', Icons.person_rounded),
    _MenuItem('Consultation Schedule', Icons.schedule_rounded),
    _MenuItem('Patient Requests', Icons.pending_actions_rounded),
    _MenuItem('Appointments', Icons.calendar_month_rounded),
    _MenuItem('Patient History', Icons.history_edu_rounded),
    _MenuItem('Notifications', Icons.notifications_rounded),
    _MenuItem('Settings', Icons.settings_rounded),
    _MenuItem('Logout', Icons.logout_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _requests = DoctorSampleData.initialRequests();
    _appointments = DoctorSampleData.initialAppointments();
    _history = DoctorSampleData.initialHistory();
    _notifications = DoctorSampleData.initialNotifications();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to log out of DiaCare Doctor?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: DoctorConstants.statusDanger,
              minimumSize: const Size(90, 42),
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<DoctorAuthProvider>().logout();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DoctorLoginScreen()),
        (_) => false,
      );
    }
  }

  void _onSelectMenu(int index, {bool fromDrawer = false}) {
    if (fromDrawer) {
      Navigator.of(context).pop();
    }
    if (index == 8) {
      _confirmLogout();
      return;
    }
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();

    // Route protection: ensure doctor is authenticated and profile is complete
    if (!auth.isAuthenticated) {
      return const DoctorLoginScreen();
    }
    if (!auth.isProfileComplete) {
      return const DoctorProfileSetupScreen(isInitialSetup: true);
    }

    final doctor = auth.doctor!;
    final isDesktop = MediaQuery.of(context).size.width >= 920;
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final pendingReqCount = _requests.where((r) => r.status == 'Pending').length;

    return Scaffold(
      appBar: isDesktop
          ? null
          : AppBar(
              title: Text(_menuItems[_selectedIndex].title),
              actions: [
                IconButton(
                  tooltip: 'Notifications',
                  icon: Badge(
                    isLabelVisible: unreadCount > 0,
                    label: Text('$unreadCount'),
                    child: const Icon(Icons.notifications_outlined),
                  ),
                  onPressed: () => setState(() => _selectedIndex = 6),
                ),
                const SizedBox(width: 8),
              ],
            ),
      drawer: isDesktop
          ? null
          : Drawer(
              child: _buildSidebar(
                context,
                doctorName: doctor.name,
                specialization: doctor.specialization,
                unreadCount: unreadCount,
                pendingReqCount: pendingReqCount,
                isDrawer: true,
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            SizedBox(
              width: 270,
              child: _buildSidebar(
                context,
                doctorName: doctor.name,
                specialization: doctor.specialization,
                unreadCount: unreadCount,
                pendingReqCount: pendingReqCount,
                isDrawer: false,
              ),
            ),
          Expanded(
            child: Column(
              children: [
                if (isDesktop)
                  _buildDesktopTopBar(
                    context,
                    title: _menuItems[_selectedIndex].title,
                    doctorName: doctor.name,
                    hospitalName: doctor.hospitalName,
                    unreadCount: unreadCount,
                  ),
                Expanded(
                  child: _buildActiveSection(doctor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopTopBar(
    BuildContext context, {
    required String title,
    required String doctorName,
    required String hospitalName,
    required int unreadCount,
  }) {
    return Container(
      height: 70,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Theme.of(context).appBarTheme.backgroundColor,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.15)),
        ),
      ),
      child: Row(
        children: [
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => setState(() => _selectedIndex = 6),
          ),
          const SizedBox(width: 14),
          CircleAvatar(
            backgroundColor: DoctorConstants.primaryTealLight,
            child: Text(
              doctorName.isNotEmpty ? doctorName[0].toUpperCase() : 'D',
              style: const TextStyle(
                color: DoctorConstants.primaryTealDark,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                doctorName,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
              ),
              Text(
                hospitalName,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(
    BuildContext context, {
    required String doctorName,
    required String specialization,
    required int unreadCount,
    required int pendingReqCount,
    required bool isDrawer,
  }) {
    return Container(
      color: Theme.of(context).cardTheme.color,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.medical_services_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'DiaCare Doctor',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    doctorName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    specialization,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                itemCount: _menuItems.length,
                itemBuilder: (context, index) {
                  final item = _menuItems[index];
                  final isLogout = index == 8;
                  final isSelected = _selectedIndex == index;

                  int? badgeCount;
                  if (index == 3 && pendingReqCount > 0) badgeCount = pendingReqCount;
                  if (index == 6 && unreadCount > 0) badgeCount = unreadCount;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      selected: isSelected,
                      selectedTileColor: DoctorConstants.primaryTealLight,
                      leading: Icon(
                        item.icon,
                        color: isLogout
                            ? DoctorConstants.statusDanger
                            : isSelected
                                ? DoctorConstants.primaryTealDark
                                : Theme.of(context).iconTheme.color,
                        size: 21,
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                          color: isLogout
                              ? DoctorConstants.statusDanger
                              : isSelected
                                  ? DoctorConstants.primaryTealDark
                                  : null,
                        ),
                      ),
                      trailing: badgeCount != null
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: DoctorConstants.primaryTeal,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$badgeCount',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            )
                          : null,
                      onTap: () => _onSelectMenu(index, fromDrawer: isDrawer),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveSection(DoctorModel doctor) {
    switch (_selectedIndex) {
      case 0:
        return DashboardOverviewSection(
          doctor: doctor,
          pendingRequestsCount: _requests.where((r) => r.status == 'Pending').length,
          todayAppointmentsCount: _appointments.where((a) => a.dateLabel == 'Today').length,
          totalPatientsCount: _history.length + 24,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        );
      case 1:
        return MyProfileSection(doctor: doctor);
      case 2:
        return ConsultationScheduleSection(doctor: doctor);
      case 3:
        return PatientRequestsSection(
          requests: _requests,
          onUpdateStatus: (id, status) {
            setState(() {
              final item = _requests.firstWhere((r) => r.id == id);
              item.status = status;
            });
          },
        );
      case 4:
        return AppointmentsSection(
          appointments: _appointments,
          onUpdateStatus: (id, status) {
            setState(() {
              final item = _appointments.firstWhere((a) => a.id == id);
              item.status = status;
            });
          },
        );
      case 5:
        return PatientHistorySection(history: _history);
      case 6:
        return NotificationsSection(
          notifications: _notifications,
          onMarkAllRead: () {
            setState(() {
              for (final n in _notifications) {
                n.isRead = true;
              }
            });
          },
        );
      case 7:
        return SettingsSection(onLogout: _confirmLogout);
      default:
        return DashboardOverviewSection(
          doctor: doctor,
          pendingRequestsCount: _requests.where((r) => r.status == 'Pending').length,
          todayAppointmentsCount: _appointments.where((a) => a.dateLabel == 'Today').length,
          totalPatientsCount: _history.length + 24,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        );
    }
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  const _MenuItem(this.title, this.icon);
}
