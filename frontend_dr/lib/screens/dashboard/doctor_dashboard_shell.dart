import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
    _MenuItem('Dashboard', Icons.dashboard_rounded, 'MAIN'),
    _MenuItem('My Profile', Icons.badge_rounded, 'MAIN'),
    _MenuItem('Consultation Schedule', Icons.schedule_rounded, 'CLINICAL'),
    _MenuItem('Patient Requests', Icons.pending_actions_rounded, 'CLINICAL'),
    _MenuItem('Appointments', Icons.calendar_month_rounded, 'CLINICAL'),
    _MenuItem('Patient History', Icons.history_edu_rounded, 'CLINICAL'),
    _MenuItem('Notifications', Icons.notifications_rounded, 'ACCOUNT'),
    _MenuItem('Settings', Icons.settings_rounded, 'ACCOUNT'),
    _MenuItem('Logout', Icons.logout_rounded, 'ACCOUNT'),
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

  static const List<int> _bottomNavMenuIndices = [0, 3, 4, 2, 1];

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();

    if (!auth.isAuthenticated) {
      return const DoctorLoginScreen();
    }
    if (!auth.isProfileComplete) {
      return const DoctorProfileSetupScreen(isInitialSetup: true);
    }

    final doctor = auth.doctor!;
    final isDesktop = MediaQuery.of(context).size.width >= 960;
    final unreadCount = _notifications.where((n) => !n.isRead).length;
    final pendingReqCount = _requests.where((r) => r.status == 'Pending').length;
    final bottomIdx = _bottomNavMenuIndices.indexOf(_selectedIndex);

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
                doctor: doctor,
                unreadCount: unreadCount,
                pendingReqCount: pendingReqCount,
                isDrawer: true,
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            SizedBox(
              width: 272,
              child: _buildSidebar(
                context,
                doctor: doctor,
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
                    doctor: doctor,
                    unreadCount: unreadCount,
                  ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 260),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: KeyedSubtree(
                      key: ValueKey<int>(_selectedIndex),
                      child: _buildActiveSection(doctor),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: bottomIdx >= 0 ? bottomIdx : 0,
              indicatorColor: DoctorConstants.primaryTealLight,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              onDestinationSelected: (idx) {
                setState(() => _selectedIndex = _bottomNavMenuIndices[idx]);
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.dashboard_outlined),
                  selectedIcon: Icon(Icons.dashboard_rounded, color: DoctorConstants.primaryTealDark),
                  label: 'Dashboard',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: pendingReqCount > 0,
                    label: Text('$pendingReqCount'),
                    child: const Icon(Icons.pending_actions_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: pendingReqCount > 0,
                    label: Text('$pendingReqCount'),
                    child: const Icon(Icons.pending_actions_rounded, color: DoctorConstants.primaryTealDark),
                  ),
                  label: 'Requests',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded, color: DoctorConstants.primaryTealDark),
                  label: 'Visits',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.schedule_outlined),
                  selectedIcon: Icon(Icons.schedule_rounded, color: DoctorConstants.primaryTealDark),
                  label: 'Schedule',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.badge_outlined),
                  selectedIcon: Icon(Icons.badge_rounded, color: DoctorConstants.primaryTealDark),
                  label: 'Profile',
                ),
              ],
            ),
    );
  }

  Widget _buildDesktopTopBar(
    BuildContext context, {
    required String title,
    required DoctorModel doctor,
    required int unreadCount,
  }) {
    final todayStr = DateFormat('EEEE, dd MMM yyyy').format(DateTime.now());
    return Container(
      height: 74,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      decoration: BoxDecoration(
        color: Theme.of(context).appBarTheme.backgroundColor,
        border: Border(
          bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.16)),
        ),
      ),
      child: Row(
        children: [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              Text(
                todayStr,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: DoctorConstants.statusNormal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: DoctorConstants.statusNormal.withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              children: [
                Icon(Icons.circle, color: DoctorConstants.statusNormal, size: 8),
                SizedBox(width: 6),
                Text(
                  'On Duty',
                  style: TextStyle(
                    color: DoctorConstants.statusNormal,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          IconButton(
            tooltip: 'Notifications',
            icon: Badge(
              isLabelVisible: unreadCount > 0,
              label: Text('$unreadCount'),
              child: const Icon(Icons.notifications_outlined),
            ),
            onPressed: () => setState(() => _selectedIndex = 6),
          ),
          const SizedBox(width: 12),
          InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: () => setState(() => _selectedIndex = 1),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 19,
                  backgroundColor: DoctorConstants.primaryTealLight,
                  child: Text(
                    doctor.name.isNotEmpty ? doctor.name[0].toUpperCase() : 'D',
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
                      doctor.name,
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                    ),
                    Text(
                      doctor.specialization,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar(
    BuildContext context, {
    required DoctorModel doctor,
    required int unreadCount,
    required int pendingReqCount,
    required bool isDrawer,
  }) {
    const sidebarBg = Color(0xFF0F172A);
    String lastSection = '';

    return Container(
      color: sidebarBg,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [DoctorConstants.primaryTeal, DoctorConstants.accentBlue],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.medical_services_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'DiaCare',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            'Doctor Console',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: DoctorConstants.primaryTeal.withValues(alpha: 0.25),
                          child: Text(
                            doctor.name.isNotEmpty ? doctor.name[0].toUpperCase() : 'D',
                            style: const TextStyle(
                              color: Color(0xFF5EEAD4),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doctor.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                doctor.hospitalName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFF94A3B8),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                itemCount: _menuItems.length,
                itemBuilder: (context, index) {
                  final item = _menuItems[index];
                  final isLogout = index == 8;
                  final isSelected = _selectedIndex == index;
                  final showHeader = item.section != lastSection;
                  lastSection = item.section;

                  int? badgeCount;
                  if (index == 3 && pendingReqCount > 0) badgeCount = pendingReqCount;
                  if (index == 6 && unreadCount > 0) badgeCount = unreadCount;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (showHeader)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
                          child: Text(
                            item.section,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? DoctorConstants.primaryTeal.withValues(alpha: 0.16)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: isSelected
                              ? Border.all(
                                  color: DoctorConstants.primaryTeal.withValues(alpha: 0.4),
                                )
                              : null,
                        ),
                        child: ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          leading: Icon(
                            item.icon,
                            color: isLogout
                                ? const Color(0xFFF87171)
                                : isSelected
                                    ? const Color(0xFF5EEAD4)
                                    : const Color(0xFF94A3B8),
                            size: 20,
                          ),
                          title: Text(
                            item.title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                              color: isLogout
                                  ? const Color(0xFFF87171)
                                  : isSelected
                                      ? Colors.white
                                      : const Color(0xFFCBD5E1),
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
                      ),
                    ],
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
          requests: _requests,
          appointments: _appointments,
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
          requests: _requests,
          appointments: _appointments,
          totalPatientsCount: _history.length + 24,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        );
    }
  }
}

class _MenuItem {
  final String title;
  final IconData icon;
  final String section;
  const _MenuItem(this.title, this.icon, this.section);
}
