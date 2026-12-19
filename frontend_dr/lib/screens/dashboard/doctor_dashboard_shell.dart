import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/api_service.dart';
import '../../core/constants.dart';
import '../../models/consultation_models.dart';
import '../../models/doctor_model.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../widgets/doctor_avatar.dart';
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

  final DoctorApiService _api = DoctorApiService();
  List<PatientRequestItem> _requests = [];
  bool _isLoadingRequests = true;
  String? _requestsError;
  List<AppointmentItem> _appointments = [];
  bool _isLoadingAppointments = true;
  String? _appointmentsError;
  List<PatientHistoryItem> _history = [];
  bool _isLoadingHistory = true;
  String? _historyError;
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
    _notifications = DoctorSampleData.initialNotifications();
    _fetchPatientRequests();
    _fetchAppointments();
    _fetchPatientHistory();
  }

  Future<void> _fetchPatientHistory() async {
    setState(() {
      _isLoadingHistory = true;
      _historyError = null;
    });

    final res = await _api.get('/api/doctor/patient-history.php');
    if (!mounted) return;

    if (res.success && res.data != null) {
      final rawList = res.data['history'] as List<dynamic>? ?? [];
      setState(() {
        _history = rawList
            .map((e) => PatientHistoryItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoadingHistory = false;
      });
    } else {
      setState(() {
        _historyError = res.message.isNotEmpty
            ? res.message
            : 'Failed to load patient history.';
        _isLoadingHistory = false;
      });
    }
  }

  Future<void> _fetchAppointments() async {
    setState(() {
      _isLoadingAppointments = true;
      _appointmentsError = null;
    });

    final res = await _api.get('/api/doctor/appointments.php');
    if (!mounted) return;

    if (res.success && res.data != null) {
      final rawList = res.data['appointments'] as List<dynamic>? ?? [];
      setState(() {
        _appointments = rawList
            .map((e) => AppointmentItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoadingAppointments = false;
      });
    } else {
      setState(() {
        _appointmentsError = res.message.isNotEmpty
            ? res.message
            : 'Failed to load appointments.';
        _isLoadingAppointments = false;
      });
    }
  }

  Future<void> _updateAppointmentStatus(String id, String status) async {
    final index = _appointments.indexWhere((a) => a.id == id);
    if (index == -1) return;

    final previousStatus = _appointments[index].status;
    setState(() {
      _appointments[index].status = status;
    });

    final res = await _api.post(
      '/api/doctor/update-appointment.php',
      body: {
        'appointment_id': int.tryParse(id) ?? id,
        'status': status,
      },
    );

    if (!mounted) return;

    if (!res.success) {
      setState(() {
        _appointments[index].status = previousStatus;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message.isNotEmpty ? res.message : 'Failed to update appointment.'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Appointment marked as $status.'),
          backgroundColor: status == 'Completed'
              ? DoctorConstants.statusNormal
              : DoctorConstants.statusDanger,
        ),
      );
    }
  }

  Future<void> _fetchPatientRequests() async {
    setState(() {
      _isLoadingRequests = true;
      _requestsError = null;
    });

    final res = await _api.get('/api/doctor/requests.php');
    if (!mounted) return;

    if (res.success && res.data != null) {
      final rawList = res.data['requests'] as List<dynamic>? ?? [];
      setState(() {
        _requests = rawList
            .map((e) => PatientRequestItem.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoadingRequests = false;
      });
    } else {
      setState(() {
        _requestsError = res.message.isNotEmpty
            ? res.message
            : 'Failed to load patient requests.';
        _isLoadingRequests = false;
      });
    }
  }

  Future<void> _updatePatientRequestStatus(
    String id,
    String status, {
    String? scheduledDate,
    String? scheduledStartTime,
    String? scheduledEndTime,
  }) async {
    final index = _requests.indexWhere((r) => r.id == id);
    if (index == -1) return;

    final previousStatus = _requests[index].status;
    setState(() {
      _requests[index].status = status;
    });

    final body = <String, dynamic>{
      'request_id': int.tryParse(id) ?? id,
      'status': status,
    };
    if (scheduledDate != null && scheduledDate.isNotEmpty) {
      body['scheduled_date'] = scheduledDate;
    }
    if (scheduledStartTime != null && scheduledStartTime.isNotEmpty) {
      body['scheduled_start_time'] = scheduledStartTime;
    }
    if (scheduledEndTime != null && scheduledEndTime.isNotEmpty) {
      body['scheduled_end_time'] = scheduledEndTime;
    }

    final res = await _api.post(
      '/api/doctor/update-request.php',
      body: body,
    );

    if (!mounted) return;

    if (!res.success) {
      setState(() {
        _requests[index].status = previousStatus;
      });
      if (status == 'Accepted') {
        _fetchAppointments();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message.isNotEmpty ? res.message : 'Failed to update request.'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    } else {
      await _fetchPatientRequests();
      if (status == 'Accepted') {
        await _fetchAppointments();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Request marked as $status.'),
          backgroundColor: status == 'Accepted'
              ? DoctorConstants.statusNormal
              : DoctorConstants.statusDanger,
        ),
      );
    }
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
    if (index == 3) {
      _fetchPatientRequests();
    } else if (index == 4) {
      _fetchAppointments();
    } else if (index == 5) {
      _fetchPatientHistory();
    }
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

    return PopScope(
      canPop: isDesktop || _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      },
      child: Scaffold(
      appBar: (isDesktop || _selectedIndex == 0)
          ? null
          : AppBar(
              leading: IconButton(
                tooltip: 'Back to Dashboard',
                icon: const Icon(Icons.arrow_back_rounded),
                onPressed: () => setState(() => _selectedIndex = 0),
              ),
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
                unreadCount: _notifications.where((n) => !n.isRead).length,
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
                unreadCount: _notifications.where((n) => !n.isRead).length,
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
                    unreadCount: _notifications.where((n) => !n.isRead).length,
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
          : _AnimatedDoctorNavBar(
              selectedIndex: bottomIdx >= 0 ? bottomIdx : 0,
              pendingReqCount: pendingReqCount,
              onSelect: (idx) {
                setState(() => _selectedIndex = _bottomNavMenuIndices[idx]);
              },
            ),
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
                DoctorAvatarWidget(
                  name: doctor.name,
                  profilePhoto: doctor.profilePhoto,
                  radius: 19,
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
                            colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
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
                        DoctorAvatarWidget(
                          name: doctor.name,
                          profilePhoto: doctor.profilePhoto,
                          radius: 18,
                          backgroundColor: DoctorConstants.primaryTeal.withValues(alpha: 0.25),
                          textColor: const Color(0xFF5EEAD4),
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
          unreadCount: _notifications.where((n) => !n.isRead).length,
          onNavigateTab: (idx) => setState(() => _selectedIndex = idx),
        );
      case 1:
        return MyProfileSection(doctor: doctor);
      case 2:
        return ConsultationScheduleSection(doctor: doctor);
      case 3:
        return PatientRequestsSection(
          requests: _requests,
          isLoading: _isLoadingRequests,
          errorMessage: _requestsError,
          onRefresh: _fetchPatientRequests,
          onUpdateStatus: _updatePatientRequestStatus,
        );
      case 4:
        return AppointmentsSection(
          appointments: _appointments,
          isLoading: _isLoadingAppointments,
          errorMessage: _appointmentsError,
          onRefresh: _fetchAppointments,
          onUpdateStatus: _updateAppointmentStatus,
        );
      case 5:
        return PatientHistorySection(
          history: _history,
          isLoading: _isLoadingHistory,
          errorMessage: _historyError,
          onRefresh: _fetchPatientHistory,
        );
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
          unreadCount: _notifications.where((n) => !n.isRead).length,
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

class _AnimatedDoctorNavBar extends StatelessWidget {
  final int selectedIndex;
  final int pendingReqCount;
  final ValueChanged<int> onSelect;

  const _AnimatedDoctorNavBar({
    required this.selectedIndex,
    required this.pendingReqCount,
    required this.onSelect,
  });

  static const List<({String label, IconData icon, IconData activeIcon})> _items = [
    (label: 'Dashboard', icon: Icons.dashboard_outlined, activeIcon: Icons.dashboard_rounded),
    (label: 'Requests', icon: Icons.pending_actions_outlined, activeIcon: Icons.pending_actions_rounded),
    (label: 'Visits', icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month_rounded),
    (label: 'Schedule', icon: Icons.schedule_outlined, activeIcon: Icons.schedule_rounded),
    (label: 'Profile', icon: Icons.badge_outlined, activeIcon: Icons.badge_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? DoctorConstants.surfaceDark : Colors.white;
    final pillColor = isDark
        ? DoctorConstants.primaryTeal.withValues(alpha: 0.22)
        : DoctorConstants.primaryTealLight;
    final inactiveColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

    final count = _items.length;
    final clampedIndex = selectedIndex.clamp(0, count - 1);
    final alignX = -1.0 + (2.0 * clampedIndex) / (count - 1);

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.07),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 70,
          child: Stack(
            children: [
              // Smoothly gliding pill indicator
              AnimatedAlign(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                alignment: Alignment(alignX, -0.45),
                child: FractionallySizedBox(
                  widthFactor: 1 / count,
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      width: 60,
                      height: 32,
                      decoration: BoxDecoration(
                        color: pillColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: List.generate(count, (index) {
                  final item = _items[index];
                  final isSelected = index == clampedIndex;
                  final iconWidget = Icon(
                    isSelected ? item.activeIcon : item.icon,
                    key: ValueKey<bool>(isSelected),
                    size: 23,
                    color: isSelected ? DoctorConstants.primaryTeal : inactiveColor,
                  );

                  return Expanded(
                    child: InkWell(
                      onTap: () => onSelect(index),
                      splashColor: DoctorConstants.primaryTeal.withValues(alpha: 0.12),
                      highlightColor: Colors.transparent,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedScale(
                            scale: isSelected ? 1.12 : 1.0,
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutBack,
                            child: SizedBox(
                              height: 32,
                              child: Center(
                                child: index == 1 && pendingReqCount > 0
                                    ? Badge(
                                        label: Text('$pendingReqCount'),
                                        child: AnimatedSwitcher(
                                          duration: const Duration(milliseconds: 200),
                                          child: iconWidget,
                                        ),
                                      )
                                    : AnimatedSwitcher(
                                        duration: const Duration(milliseconds: 200),
                                        child: iconWidget,
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 220),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                              color: isSelected ? DoctorConstants.primaryTeal : inactiveColor,
                            ),
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
