import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_service.dart';
import '../../core/constants.dart';
import '../../models/consultation_models.dart';
import '../../models/doctor_model.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/animated_entrance.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/doctor_avatar.dart';
import '../../widgets/info_card.dart';
import '../auth/doctor_profile_setup_screen.dart';

class DashboardOverviewSection extends StatefulWidget {
  final DoctorModel doctor;
  final List<PatientRequestItem> requests;
  final List<AppointmentItem> appointments;
  final int totalPatientsCount;
  final int unreadCount;
  final void Function(int) onNavigateTab;

  const DashboardOverviewSection({
    super.key,
    required this.doctor,
    required this.requests,
    required this.appointments,
    required this.totalPatientsCount,
    this.unreadCount = 0,
    required this.onNavigateTab,
  });

  @override
  State<DashboardOverviewSection> createState() => _DashboardOverviewSectionState();
}

class _DashboardOverviewSectionState extends State<DashboardOverviewSection> {
  void Function(int) get onNavigateTab => widget.onNavigateTab;
  final Set<String> _alertEnabledIds = {};
  final Set<String> _notifiedIds = {};
  int _currentPatientIndex = 0;
  Timer? _alertTimer;

  @override
  void initState() {
    super.initState();
    for (final a in widget.appointments) {
      if (a.status.toLowerCase() == 'scheduled') {
        _alertEnabledIds.add(a.id);
      }
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkUpcoming30MinAlerts());
    _alertTimer = Timer.periodic(const Duration(seconds: 30), (_) => _checkUpcoming30MinAlerts());
  }

  @override
  void dispose() {
    _alertTimer?.cancel();
    super.dispose();
  }

  DateTime? _parseTodayTimeSlot(String timeSlot) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false).firstMatch(timeSlot.trim());
    if (match == null) return null;
    var hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, hour, minute);
  }

  String _formatTimeOfDay(DateTime dt) {
    final hour12 = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final hh = hour12.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm $period';
  }

  String _minus30Label(String timeSlot) {
    final dt = _parseTodayTimeSlot(timeSlot);
    if (dt == null) return '30 min prior';
    return _formatTimeOfDay(dt.subtract(const Duration(minutes: 30)));
  }

  List<({AppointmentItem appt, int minutesUntil})> _upcomingWithin30Min() {
    final now = DateTime.now();
    final hits = <({AppointmentItem appt, int minutesUntil})>[];
    for (final a in widget.appointments) {
      if (a.dateLabel != 'Today' || a.status.toLowerCase() != 'scheduled') continue;
      if (!_alertEnabledIds.contains(a.id)) continue;
      final dt = _parseTodayTimeSlot(a.timeSlot);
      if (dt == null) continue;
      final diff = dt.difference(now).inMinutes;
      if (diff >= 0 && diff <= 30) {
        hits.add((appt: a, minutesUntil: diff));
      }
    }
    return hits;
  }

  void _checkUpcoming30MinAlerts() {
    if (!mounted) return;
    final hits = _upcomingWithin30Min();
    for (final h in hits) {
      if (_notifiedIds.add(h.appt.id)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 5),
            backgroundColor: DoctorConstants.statusWarning,
            content: Row(
              children: [
                const Icon(Icons.notifications_active_rounded, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Upcoming in ${h.minutesUntil} min: ${h.appt.patientName} at ${h.appt.timeSlot}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctor;
    final requests = widget.requests;
    final appointments = widget.appointments;
    final totalPatientsCount = widget.totalPatientsCount;
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 960;
    final isWideWorkspace = width >= 1050;
    final pendingRequests = requests.where((r) => r.status == 'Pending').toList();
    final pendingCount = pendingRequests.length;
    final todayAppointments = appointments.where((a) => a.dateLabel == 'Today').toList();
    final completedToday = todayAppointments.where((a) => a.status.toLowerCase() == 'completed').length;
    final upcomingAlerts = _upcomingWithin30Min();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? DoctorConstants.bgDark : const Color(0xFFF8FAFC);
    final firstName = doctor.name.trim().isNotEmpty ? doctor.name.trim().split(' ').first : 'Doctor';

    return Scaffold(
      backgroundColor: const Color(0xFF161920),
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Dark Charcoal Top Header (Matches Customer App HomeDashboardScreen)
              _buildDarkHeroHeader(
                context,
                doctor: doctor,
                unreadCount: widget.unreadCount,
                isDesktop: isDesktop,
                firstName: firstName,
                todayCount: todayAppointments.length,
                pendingCount: pendingCount,
              ),

              // 2. Rounded Dashboard Panel Container (Matches Customer App)
              Container(
                decoration: BoxDecoration(
                  color: sheetBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Drag Handle Pill
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          margin: const EdgeInsets.only(top: 12, bottom: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),

                      // Top Shortcut Row: Avatar + Greeting + Schedule Shortcut
                      _buildTopShortcutBar(context, doctor, firstName, isDark),
                      const SizedBox(height: 18),

                      // Section Heading (matches "Your Trackers")
                      Text(
                        'Your Practice',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Patient Name Schedule Cards + 30-Min Before Alert
                      _buildPatientScheduleCardsSection(
                        context,
                        todayAppointments: todayAppointments,
                        upcomingAlerts: upcomingAlerts,
                        isDark: isDark,
                      ),
                      const SizedBox(height: 18),

                      // Feature Cards matching Customer App's Tracker Cards
                      if (isWideWorkspace)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _buildTodayConsultationsCard(
                                context,
                                todayAppointments: todayAppointments,
                                completedToday: completedToday,
                                totalPatientsCount: totalPatientsCount,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildPendingRequestsCard(
                                context,
                                pendingRequests: pendingRequests,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        )
                      else ...[
                        _buildTodayConsultationsCard(
                          context,
                          todayAppointments: todayAppointments,
                          completedToday: completedToday,
                          totalPatientsCount: totalPatientsCount,
                          isDark: isDark,
                        ),
                        const SizedBox(height: 18),
                        _buildPendingRequestsCard(
                          context,
                          pendingRequests: pendingRequests,
                          isDark: isDark,
                        ),
                      ],
                      const SizedBox(height: 18),

                      // Card 3: Consultation Schedule & Timings
                      _buildScheduleSummaryCard(context, doctor, isDark),
                      const SizedBox(height: 18),

                      // Teal Gradient Highlight Card (matches Customer App's Doctor Consultation Card)
                      _buildClinicalProfileHighlightCard(context, doctor),
                      const SizedBox(height: 22),

                      // Today's Queue + Clinical Profile Details
                      if (isWideWorkspace)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 5,
                              child: AnimatedStaggeredEntrance(
                                index: 3,
                                child: _buildTodayQueueCard(context, todayAppointments),
                              ),
                            ),
                            const SizedBox(width: 20),
                            Expanded(
                              flex: 6,
                              child: AnimatedStaggeredEntrance(
                                index: 4,
                                child: _buildClinicalProfileCard(context),
                              ),
                            ),
                          ],
                        )
                      else ...[
                        AnimatedStaggeredEntrance(
                          index: 3,
                          child: _buildTodayQueueCard(context, todayAppointments),
                        ),
                        const SizedBox(height: 18),
                        AnimatedStaggeredEntrance(
                          index: 4,
                          child: _buildClinicalProfileCard(context),
                        ),
                      ],
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPatientScheduleCardsSection(
    BuildContext context, {
    required List<AppointmentItem> todayAppointments,
    required List<({AppointmentItem appt, int minutesUntil})> upcomingAlerts,
    required bool isDark,
  }) {
    return _buildFeatureCardShell(
      context,
      isDark: isDark,
      icon: Icons.notifications_active_rounded,
      accentColor: upcomingAlerts.isNotEmpty ? DoctorConstants.statusWarning : DoctorConstants.primaryTeal,
      title: 'Patient Schedule & 30-Min Alerts',
      actionLabel: 'All Visits',
      onAction: () => widget.onNavigateTab(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (upcomingAlerts.isNotEmpty) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: DoctorConstants.statusWarning.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: DoctorConstants.statusWarning.withValues(alpha: 0.45)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.alarm_on_rounded, color: DoctorConstants.statusWarning, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '30-Min Alert: ${upcomingAlerts.first.appt.patientName} scheduled at ${upcomingAlerts.first.appt.timeSlot} (in ${upcomingAlerts.first.minutesUntil} min)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: DoctorConstants.primaryTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.notifications_outlined, color: DoctorConstants.primaryTeal, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Automatic 30-min prior alerts armed for ${_alertEnabledIds.length} scheduled patient(s)',
                      style: TextStyle(
                        fontSize: 11.2,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFFCBD5E1) : DoctorConstants.primaryTealDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (todayAppointments.isEmpty)
            const Text('No patient consultations scheduled for today.', style: TextStyle(fontSize: 12.5))
          else ...[
            Builder(
              builder: (context) {
                final total = todayAppointments.length;
                final safeIdx = _currentPatientIndex.clamp(0, total - 1);
                final a = todayAppointments[safeIdx];
                final isScheduled = a.status.toLowerCase() == 'scheduled';
                final alertOn = _alertEnabledIds.contains(a.id);
                final notifyAt = _minus30Label(a.timeSlot);

                return Column(
                  children: [
                    // One-by-one header counter + Prev/Next controls
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Patient ${safeIdx + 1} of $total',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Previous patient',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              icon: const Icon(Icons.chevron_left_rounded, size: 20),
                              onPressed: safeIdx > 0
                                  ? () => setState(() => _currentPatientIndex = safeIdx - 1)
                                  : null,
                            ),
                            IconButton(
                              tooltip: 'Next patient',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              icon: const Icon(Icons.chevron_right_rounded, size: 20),
                              onPressed: safeIdx < total - 1
                                  ? () => setState(() => _currentPatientIndex = safeIdx + 1)
                                  : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.06, 0),
                            end: Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Container(
                        key: ValueKey<String>(a.id),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: (isScheduled && alertOn)
                                ? DoctorConstants.primaryTeal.withValues(alpha: 0.35)
                                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                DoctorAvatarWidget(name: a.patientName, profilePhoto: '', radius: 19),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.patientName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w700,
                                          color: isDark ? Colors.white : const Color(0xFF0F172A),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '${a.age} yrs • ${a.visitType} • ${a.id}',
                                          maxLines: 1,
                                          softWrap: false,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isScheduled)
                                  IconButton(
                                    tooltip: alertOn ? 'Mute 30-min alert' : 'Enable 30-min alert',
                                    visualDensity: VisualDensity.compact,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                                    icon: Icon(
                                      alertOn
                                          ? Icons.notifications_active_rounded
                                          : Icons.notifications_off_outlined,
                                      size: 20,
                                      color: alertOn ? DoctorConstants.statusWarning : Colors.grey,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        if (alertOn) {
                                          _alertEnabledIds.remove(a.id);
                                        } else {
                                          _alertEnabledIds.add(a.id);
                                        }
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            alertOn
                                                ? '30-min alert muted for ${a.patientName}'
                                                : '30-min alert set for ${a.patientName} at $notifyAt',
                                          ),
                                          backgroundColor: DoctorConstants.primaryTeal,
                                          duration: const Duration(seconds: 2),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark ? DoctorConstants.surfaceDark : Colors.white,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            const Padding(
                                              padding: EdgeInsets.only(top: 1.5),
                                              child: Icon(Icons.access_time_rounded, size: 14, color: DoctorConstants.primaryTeal),
                                            ),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Text(
                                                'Scheduled: ${a.timeSlot}',
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: DoctorConstants.primaryTeal,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (!isScheduled) ...[
                                        const SizedBox(width: 8),
                                        DoctorStatusChip(
                                          label: a.status,
                                          color: a.status == 'Completed'
                                              ? DoctorConstants.statusNormal
                                              : DoctorConstants.statusDanger,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Reason: ${a.chiefComplaint}',
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
                                    ),
                                  ),
                                  if (isScheduled) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      alertOn
                                          ? '30-min alert: Notify at $notifyAt'
                                          : '30-min alert muted',
                                      style: TextStyle(
                                        fontSize: 11.2,
                                        fontWeight: FontWeight.w600,
                                        color: alertOn
                                            ? DoctorConstants.statusWarning
                                            : (isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (total > 1) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(total, (i) {
                          final active = i == safeIdx;
                          return GestureDetector(
                            onTap: () => setState(() => _currentPatientIndex = i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: active ? 20 : 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: active
                                    ? DoctorConstants.primaryTeal
                                    : (isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1)),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDarkHeroHeader(
    BuildContext context, {
    required DoctorModel doctor,
    required int unreadCount,
    required bool isDesktop,
    required String firstName,
    required int todayCount,
    required int pendingCount,
  }) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF262C36),
            Color(0xFF161920),
            Color(0xFF0F1115),
          ],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: 10,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    DoctorConstants.primaryTeal.withValues(alpha: 0.28),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isDesktop) ...[
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.menu_rounded, color: Colors.white),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        onPressed: () => Scaffold.maybeOf(context)?.openDrawer(),
                      ),
                      const SizedBox(width: 10),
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
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'DiaCare Doctor',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        icon: Badge(
                          isLabelVisible: unreadCount > 0,
                          label: Text('$unreadCount'),
                          child: const Icon(Icons.notifications_outlined, color: Colors.white, size: 23),
                        ),
                        onPressed: () => onNavigateTab(6),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome,\nDr. $firstName',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              height: 1.2,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${doctor.specialization} • ${doctor.hospitalName}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.78),
                            ),
                          ),
                          const SizedBox(height: 12),
                          GestureDetector(
                            onTap: () => onNavigateTab(4),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: DoctorConstants.primaryTeal,
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: DoctorConstants.primaryTeal.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Text(
                                '$todayCount Visits Today • $pendingCount Pending',
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DoctorConstants.primaryTeal.withValues(alpha: 0.6),
                          width: 2,
                        ),
                      ),
                      child: DoctorAvatarWidget(
                        name: doctor.name,
                        profilePhoto: doctor.profilePhoto,
                        radius: 30,
                        backgroundColor: Colors.white.withValues(alpha: 0.14),
                        textColor: Colors.white,
                      ),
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

  Widget _buildTopShortcutBar(BuildContext context, DoctorModel doctor, String firstName, bool isDark) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => onNavigateTab(1),
          child: Row(
            children: [
              DoctorAvatarWidget(
                name: doctor.name,
                profilePhoto: doctor.profilePhoto,
                radius: 18,
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, Dr. $firstName 👋',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    'Profile & Settings',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: () => onNavigateTab(2),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark ? DoctorConstants.surfaceDark : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.calendar_month_rounded, color: DoctorConstants.primaryTeal, size: 16),
                SizedBox(width: 5),
                Text(
                  'Schedule',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: DoctorConstants.primaryTeal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureCardShell(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required Color accentColor,
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: isDark ? DoctorConstants.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 19),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    title,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: onAction,
                style: TextButton.styleFrom(
                  backgroundColor: accentColor.withValues(alpha: 0.1),
                  foregroundColor: accentColor,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildTodayConsultationsCard(
    BuildContext context, {
    required List<AppointmentItem> todayAppointments,
    required int completedToday,
    required int totalPatientsCount,
    required bool isDark,
  }) {
    final total = todayAppointments.length;
    final progress = total == 0 ? 0.0 : (completedToday / total).clamp(0.0, 1.0);
    return _buildFeatureCardShell(
      context,
      isDark: isDark,
      icon: Icons.calendar_today_rounded,
      accentColor: DoctorConstants.primaryTeal,
      title: "Today's Consultations",
      actionLabel: 'View Visits',
      onAction: () => onNavigateTab(4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$total',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'scheduled • $completedToday completed',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: total == 0 ? 0.15 : progress.clamp(0.15, 1.0),
              minHeight: 8,
              backgroundColor: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              valueColor: const AlwaysStoppedAnimation<Color>(DoctorConstants.primaryTeal),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Total patients treated: $totalPatientsCount',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingRequestsCard(
    BuildContext context, {
    required List<PatientRequestItem> pendingRequests,
    required bool isDark,
  }) {
    final pendingCount = pendingRequests.length;
    return _buildFeatureCardShell(
      context,
      isDark: isDark,
      icon: Icons.pending_actions_rounded,
      accentColor: DoctorConstants.statusWarning,
      title: 'Patient Requests',
      actionLabel: 'Review',
      onAction: () => onNavigateTab(3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$pendingCount',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'awaiting your approval',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (pendingRequests.isEmpty)
            const Text(
              'All patient requests have been reviewed.',
              style: TextStyle(fontSize: 13, color: DoctorConstants.statusNormal, fontWeight: FontWeight.w600),
            )
          else
            Text(
              'Next: ${pendingRequests.first.patientName} (${pendingRequests.first.requestedSlot})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScheduleSummaryCard(BuildContext context, DoctorModel doctor, bool isDark) {
    return _buildFeatureCardShell(
      context,
      isDark: isDark,
      icon: Icons.schedule_rounded,
      accentColor: DoctorConstants.accentBlue,
      title: 'Consultation Timings',
      actionLabel: 'Edit Schedule',
      onAction: () => onNavigateTab(2),
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        children: [
          _slotChip(Icons.wb_sunny_outlined, 'Morning: ${doctor.formattedMorning}', isDark),
          _slotChip(Icons.nights_stay_outlined, 'Evening: ${doctor.formattedEvening}', isDark),
          _slotChip(Icons.event_available_outlined, '${doctor.availableDays.length}/7 Days Active', isDark),
        ],
      ),
    );
  }

  Widget _slotChip(IconData icon, String label, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: DoctorConstants.primaryTeal),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClinicalProfileHighlightCard(BuildContext context, DoctorModel doctor) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => onNavigateTab(1),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: DoctorConstants.primaryTeal.withValues(alpha: 0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.medical_services_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Clinical Profile & Availability',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${doctor.hospitalName} • ${doctor.specialization}',
                    style: const TextStyle(color: Colors.white70, fontSize: 11.8),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayQueueCard(BuildContext context, List<AppointmentItem> todayAppointments) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Today's Consultation Queue",
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => onNavigateTab(4),
                  child: const Text('View All'),
                ),
              ],
            ),
            const Divider(height: 20),
            ...todayAppointments.map((apt) {
              final color = apt.status == 'Completed'
                  ? DoctorConstants.statusNormal
                  : DoctorConstants.primaryTeal;
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        apt.visitType == 'Video'
                            ? Icons.videocam_rounded
                            : Icons.local_hospital_rounded,
                        color: color,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${apt.patientName} (${apt.age} yrs)',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          Text(
                            '${apt.timeSlot} • ${apt.visitType} • ${apt.chiefComplaint}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    DoctorStatusChip(label: apt.status, color: color),
                  ],
                ),
              );
            }),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => onNavigateTab(3),
                icon: const Icon(Icons.pending_actions_rounded, size: 18),
                label: const Text('Review Patient Requests'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildClinicalProfileCard(BuildContext context) {
    final doctor = widget.doctor;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Clinical Profile & Availability',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: false),
                      ),
                    );
                  },
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                ),
              ],
            ),
            const Divider(height: 20),
            _detailRow(Icons.person_outline, 'Doctor Name', doctor.name),
            _detailRow(Icons.local_hospital_outlined, 'Working Hospital', doctor.hospitalName),
            _detailRow(Icons.medical_information_outlined, 'Specialization', doctor.specialization),
            _detailRow(Icons.wb_sunny_outlined, 'Morning Timings', doctor.formattedMorning),
            _detailRow(Icons.nights_stay_outlined, 'Evening / Night Timings', doctor.formattedEvening),
            _detailRow(Icons.phone_outlined, 'Primary Contact', doctor.formattedContact),
            _detailRow(Icons.phone_forwarded_outlined, 'Alternative Contact', doctor.formattedAltContact),
            const SizedBox(height: 12),
            Text(
              'Available Days',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: DoctorConstants.weekDays.map((day) {
                final active = doctor.availableDays.contains(day);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: active
                        ? DoctorConstants.primaryTeal.withValues(alpha: 0.14)
                        : Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: active
                          ? DoctorConstants.primaryTeal.withValues(alpha: 0.4)
                          : Colors.grey.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    day,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: active ? DoctorConstants.primaryTealDark : Colors.grey,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: DoctorConstants.primaryTeal),
          const SizedBox(width: 10),
          SizedBox(
            width: 135,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF64748B), fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }
}

class MyProfileSection extends StatefulWidget {
  final DoctorModel doctor;
  const MyProfileSection({super.key, required this.doctor});

  @override
  State<MyProfileSection> createState() => _MyProfileSectionState();
}

class _MyProfileSectionState extends State<MyProfileSection>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  Widget _staggered({
    required double start,
    required double end,
    required Widget child,
  }) {
    final curve = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.08),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  Future<void> _pickAndUploadDoctorPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_rounded, color: DoctorConstants.primaryTeal),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_rounded, color: DoctorConstants.primaryTeal),
                title: const Text('Take a Photo'),
                onTap: () => Navigator.of(ctx).pop(ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );

    if (source == null || !mounted) return;
    final picked = await ImagePicker().pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    final auth = context.read<DoctorAuthProvider>();
    final ok = await auth.uploadProfilePhoto(bytes, picked.name);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Doctor profile photo updated!'
              : (auth.errorMessage ?? 'Failed to upload photo.'),
        ),
        backgroundColor: ok ? DoctorConstants.statusNormal : DoctorConstants.statusDanger,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final doctor = widget.doctor;
    final hasMorning =
        doctor.morningFrom.isNotEmpty && doctor.morningTo.isNotEmpty;
    final hasEvening =
        doctor.eveningFrom.isNotEmpty && doctor.eveningTo.isNotEmpty;
    final sessionCount = (hasMorning ? 1 : 0) + (hasEvening ? 1 : 0);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Animated Hero Profile Card
              _staggered(
                start: 0.0,
                end: 0.45,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        DoctorConstants.primaryTeal,
                        DoctorConstants.primaryTealDark,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: DoctorConstants.primaryTeal.withValues(alpha: 0.28),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -30,
                        child: Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.08),
                          ),
                        ),
                      ),
                      Positioned(
                        left: -20,
                        bottom: -40,
                        child: Container(
                          width: 120,
                          height: 120,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: 0.06),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: _pickAndUploadDoctorPhoto,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      AnimatedBuilder(
                                        animation: _pulseController,
                                        builder: (context, child) {
                                          final glow = 4.0 + (_pulseController.value * 6.0);
                                          return Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: Colors.white.withValues(alpha: 0.75),
                                                width: 2,
                                              ),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.white.withValues(alpha: 0.28),
                                                  blurRadius: glow,
                                                  spreadRadius: 1,
                                                ),
                                              ],
                                            ),
                                            child: child,
                                          );
                                        },
                                        child: DoctorAvatarWidget(
                                          name: doctor.name,
                                          profilePhoto: doctor.profilePhoto,
                                          radius: 34,
                                          backgroundColor: Colors.white.withValues(alpha: 0.22),
                                          textColor: Colors.white,
                                        ),
                                      ),
                                      Positioned(
                                        right: -2,
                                        bottom: -2,
                                        child: Container(
                                          padding: const EdgeInsets.all(5),
                                          decoration: BoxDecoration(
                                            color: DoctorConstants.primaryTealDark,
                                            shape: BoxShape.circle,
                                            border: Border.all(color: Colors.white, width: 2),
                                          ),
                                          child: const Icon(
                                            Icons.camera_alt_rounded,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 18),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        spacing: 8,
                                        runSpacing: 6,
                                        children: [
                                          Text(
                                            doctor.name,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16.5,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.verified_rounded,
                                                  color: DoctorConstants.statusNormal,
                                                  size: 14,
                                                ),
                                                SizedBox(width: 4),
                                                Text(
                                                  'Verified',
                                                  style: TextStyle(
                                                    color: DoctorConstants.statusNormal,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 11.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        doctor.specialization,
                                        style: TextStyle(
                                          color: Colors.white.withValues(alpha: 0.95),
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.local_hospital_rounded,
                                            color: Colors.white.withValues(alpha: 0.85),
                                            size: 15,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              doctor.hospitalName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: Colors.white.withValues(alpha: 0.85),
                                                fontSize: 13.5,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                children: [
                                  _heroStat(
                                    '${doctor.availableDays.length}/7',
                                    'Practice Days',
                                  ),
                                  _heroDivider(),
                                  _heroStat('$sessionCount/Day', 'Sessions'),
                                  _heroDivider(),
                                  _heroStat('Active', 'Status'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 2. Practice & Contact Details Card
              _staggered(
                start: 0.2,
                end: 0.65,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Contact & Practice Details',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 14),
                        _styledInfoTile(
                          context,
                          icon: Icons.phone_in_talk_rounded,
                          color: DoctorConstants.primaryTeal,
                          label: 'Registered Mobile',
                          value: doctor.formattedContact,
                        ),
                        const SizedBox(height: 10),
                        _styledInfoTile(
                          context,
                          icon: Icons.phone_forwarded_rounded,
                          color: DoctorConstants.accentBlue,
                          label: 'Alternative Mobile',
                          value: doctor.formattedAltContact,
                        ),
                        const SizedBox(height: 10),
                        _styledInfoTile(
                          context,
                          icon: Icons.local_hospital_rounded,
                          color: DoctorConstants.statusNormal,
                          label: 'Hospital / Clinic',
                          value: doctor.hospitalName,
                        ),
                        const SizedBox(height: 10),
                        _styledInfoTile(
                          context,
                          icon: Icons.medical_information_rounded,
                          color: DoctorConstants.statusWarning,
                          label: 'Specialization',
                          value: doctor.specialization,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 3. Consultation Timings & Weekly Availability Card
              _staggered(
                start: 0.4,
                end: 0.85,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Consultation Schedule',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 14),
                        LayoutBuilder(
                          builder: (context, constraints) {
                            final isWide = constraints.maxWidth >= 520;
                            final morningBox = _sessionHighlightCard(
                              icon: Icons.wb_sunny_rounded,
                              title: 'Morning Hours',
                              time: doctor.formattedMorning,
                              color: DoctorConstants.statusWarning,
                            );
                            final eveningBox = _sessionHighlightCard(
                              icon: Icons.nights_stay_rounded,
                              title: 'Evening / Night',
                              time: doctor.formattedEvening,
                              color: DoctorConstants.accentBlue,
                            );
                            if (isWide) {
                              return Row(
                                children: [
                                  Expanded(child: morningBox),
                                  const SizedBox(width: 14),
                                  Expanded(child: eveningBox),
                                ],
                              );
                            }
                            return Column(
                              children: [
                                morningBox,
                                const SizedBox(height: 12),
                                eveningBox,
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Available Days',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: DoctorConstants.weekDays.map((day) {
                            final active = doctor.availableDays.contains(day);
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? DoctorConstants.primaryTeal.withValues(alpha: 0.14)
                                    : Colors.grey.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: active
                                      ? DoctorConstants.primaryTeal.withValues(alpha: 0.45)
                                      : Colors.grey.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    active
                                        ? Icons.check_circle_rounded
                                        : Icons.remove_circle_outline_rounded,
                                    size: 14,
                                    color: active ? DoctorConstants.primaryTealDark : Colors.grey,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    day,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: active
                                          ? DoctorConstants.primaryTealDark
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // 4. Edit Profile CTA
              _staggered(
                start: 0.55,
                end: 1.0,
                child: DoctorPrimaryButton(
                  label: 'Edit Profile',
                  icon: Icons.edit_rounded,
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: false),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 14.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.82),
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _heroDivider() {
    return Container(
      height: 28,
      width: 1,
      color: Colors.white.withValues(alpha: 0.24),
    );
  }

  Widget _styledInfoTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sessionHighlightCard({
    required IconData icon,
    required String title,
    required String time,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ConsultationScheduleSection extends StatelessWidget {
  final DoctorModel doctor;
  const ConsultationScheduleSection({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedStaggeredEntrance(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Active Consultation Slots',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${doctor.availableDays.length} days active • ${doctor.hospitalName}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.88)),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: false),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: DoctorConstants.primaryTealDark,
                          minimumSize: const Size(160, 44),
                        ),
                        icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                        label: const Text('Update Timings'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              AnimatedStaggeredEntrance(
                index: 1,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 560;
                    final morning = _slotCard(
                      icon: Icons.wb_sunny_rounded,
                      title: 'Morning Session',
                      time: doctor.formattedMorning,
                      color: DoctorConstants.statusWarning,
                    );
                    final evening = _slotCard(
                      icon: Icons.nights_stay_rounded,
                      title: 'Evening / Night Session',
                      time: doctor.formattedEvening,
                      color: DoctorConstants.accentBlue,
                    );
                    if (isWide) {
                      return Row(
                        children: [
                          Expanded(child: morning),
                          const SizedBox(width: 16),
                          Expanded(child: evening),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        morning,
                        const SizedBox(height: 14),
                        evening,
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),
              AnimatedStaggeredEntrance(
                index: 2,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Weekly Availability', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: DoctorConstants.weekDays.map((day) {
                            final active = doctor.availableDays.contains(day);
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                              decoration: BoxDecoration(
                                color: active
                                    ? DoctorConstants.statusNormal.withValues(alpha: 0.12)
                                    : Colors.grey.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: active
                                      ? DoctorConstants.statusNormal.withValues(alpha: 0.35)
                                      : Colors.grey.withValues(alpha: 0.2),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    active ? Icons.check_circle_rounded : Icons.cancel_outlined,
                                    size: 16,
                                    color: active ? DoctorConstants.statusNormal : Colors.grey,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    day,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: active ? DoctorConstants.statusNormal : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _slotCard({
    required IconData icon,
    required String title,
    required String time,
    required Color color,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PatientRequestsSection extends StatelessWidget {
  final List<PatientRequestItem> requests;
  final void Function(
    String id,
    String status, {
    String? scheduledDate,
    String? scheduledStartTime,
    String? scheduledEndTime,
  }) onUpdateStatus;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;

  const PatientRequestsSection({
    super.key,
    required this.requests,
    required this.onUpdateStatus,
    this.isLoading = false,
    this.errorMessage,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading && requests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (errorMessage != null && requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: DoctorConstants.statusDanger,
                size: 44,
              ),
              const SizedBox(height: 12),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (onRefresh != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final pendingCount = requests.where((r) => r.status == 'Pending').length;
    final acceptedCount = requests.where((r) => r.status == 'Accepted').length;

    final listView = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: [
        AnimatedStaggeredEntrance(
          index: 0,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _summaryPill('${requests.length}', 'Total'),
                _summaryPill('$pendingCount', 'Pending'),
                _summaryPill('$acceptedCount', 'Accepted'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (requests.isEmpty)
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              child: Column(
                children: [
                  Icon(
                    Icons.inbox_rounded,
                    size: 46,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No patient requests yet',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'When patients book a consultation with you from the DiaCare app, their requests will appear here.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),
        ...List.generate(requests.length, (index) {
          final req = requests[index];
          final isUrgent = req.urgency == 'High';
          final statusColor = req.status == 'Accepted'
              ? DoctorConstants.statusNormal
              : req.status == 'Declined'
                  ? DoctorConstants.statusDanger
                  : DoctorConstants.statusWarning;
          final patientSubtitle = req.age > 0
              ? '${req.patientName} (${req.age} yrs, ${req.gender})'
              : '${req.patientName} (${req.gender})';

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: AnimatedStaggeredEntrance(
              index: index + 1,
              child: Card(
                margin: EdgeInsets.zero,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => _showRequestDetailsModal(context, req),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: isUrgent
                                ? DoctorConstants.statusDanger.withValues(alpha: 0.14)
                                : DoctorConstants.primaryTealLight,
                            child: Text(
                              req.patientName.isNotEmpty
                                  ? req.patientName[0].toUpperCase()
                                  : 'P',
                              style: TextStyle(
                                fontSize: 14,
                                color: isUrgent
                                    ? DoctorConstants.statusDanger
                                    : DoctorConstants.primaryTealDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    patientSubtitle,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                          fontSize: 13.8,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Slot: ${req.requestedSlot}',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                        fontSize: 11.5,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          if (isUrgent)
                            const DoctorStatusChip(
                              label: 'Urgent',
                              color: DoctorConstants.statusDanger,
                            ),
                          DoctorStatusChip(label: req.status, color: statusColor),
                          if (req.status == 'Accepted' && req.scheduledLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: DoctorConstants.primaryTealLight,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.schedule_rounded,
                                    size: 13.5,
                                    color: DoctorConstants.primaryTealDark,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    req.scheduledLabel,
                                    style: const TextStyle(
                                      color: DoctorConstants.primaryTealDark,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          req.symptoms,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                fontSize: 13,
                                height: 1.4,
                              ),
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: req.status == 'Pending'
                            ? Padding(
                                key: ValueKey('actions-${req.id}'),
                                padding: const EdgeInsets.only(top: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => _showAcceptScheduleDialog(context, req),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: DoctorConstants.statusNormal,
                                          minimumSize: const Size(0, 42),
                                          textStyle: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        icon: const Icon(Icons.check_rounded, size: 17),
                                        label: const Text('Accept'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => onUpdateStatus(req.id, 'Declined'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: DoctorConstants.statusDanger,
                                          side: const BorderSide(color: DoctorConstants.statusDanger),
                                          minimumSize: const Size(0, 42),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(DoctorConstants.buttonRadius),
                                          ),
                                          textStyle: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        icon: const Icon(Icons.close_rounded, size: 17),
                                        label: const Text('Decline'),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : req.status == 'Accepted'
                                ? Padding(
                                    key: ValueKey('contact-${req.id}'),
                                    padding: const EdgeInsets.only(top: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            onPressed: () => _launchPatientWhatsApp(
                                              context,
                                              req.patientPhone,
                                              req.patientName,
                                            ),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: const Color(0xFF25D366),
                                              foregroundColor: Colors.white,
                                              minimumSize: const Size(0, 40),
                                              textStyle: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            icon: const Icon(Icons.chat_rounded, size: 16),
                                            label: const Text('WhatsApp'),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: OutlinedButton.icon(
                                            onPressed: () => _launchPatientCall(
                                              context,
                                              req.patientPhone,
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: DoctorConstants.primaryTealDark,
                                              side: const BorderSide(color: DoctorConstants.primaryTeal),
                                              minimumSize: const Size(0, 40),
                                              shape: RoundedRectangleBorder(
                                                borderRadius: BorderRadius.circular(DoctorConstants.buttonRadius),
                                              ),
                                              textStyle: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            icon: const Icon(Icons.call_rounded, size: 16),
                                            label: const Text('Call'),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  ),
                ),
              ),
            ),
          );
        }),
      ],
    );

    if (onRefresh != null) {
      return RefreshIndicator(
        color: DoctorConstants.primaryTeal,
        onRefresh: onRefresh!,
        child: listView,
      );
    }
    return listView;
  }

  void _showRequestDetailsModal(BuildContext context, PatientRequestItem req) {
    final isUrgent = req.urgency == 'High';
    final statusColor = req.status == 'Accepted'
        ? DoctorConstants.statusNormal
        : req.status == 'Declined'
            ? DoctorConstants.statusDanger
            : DoctorConstants.statusWarning;

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: isUrgent
                          ? DoctorConstants.statusDanger.withValues(alpha: 0.14)
                          : DoctorConstants.primaryTealLight,
                      child: Text(
                        req.patientName.isNotEmpty
                            ? req.patientName[0].toUpperCase()
                            : 'P',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isUrgent
                              ? DoctorConstants.statusDanger
                              : DoctorConstants.primaryTealDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            req.patientName,
                            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            req.age > 0
                                ? '${req.age} yrs • ${req.gender}'
                                : req.gender,
                            style: Theme.of(ctx).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                      tooltip: 'Close',
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (isUrgent)
                      const DoctorStatusChip(
                        label: 'Urgent',
                        color: DoctorConstants.statusDanger,
                      ),
                    DoctorStatusChip(label: req.status, color: statusColor),
                  ],
                ),
                const Divider(height: 24),
                _detailRow(
                  ctx,
                  Icons.schedule_rounded,
                  'Requested Slot',
                  req.requestedSlot,
                ),
                if (req.patientPhone.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _detailRow(
                    ctx,
                    Icons.phone_outlined,
                    'Patient Phone',
                    req.patientPhone,
                  ),
                ],
                if (req.createdAt.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _detailRow(
                    ctx,
                    Icons.calendar_today_outlined,
                    'Requested On',
                    req.createdAt,
                  ),
                ],
                if (req.status == 'Accepted' && req.scheduledLabel.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _detailRow(
                    ctx,
                    Icons.event_available_rounded,
                    'Scheduled Time',
                    req.scheduledLabel,
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Symptoms / Reason',
                  style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade600,
                      ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).scaffoldBackgroundColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    req.symptoms.isNotEmpty ? req.symptoms : 'No details provided.',
                    style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                          height: 1.45,
                          color: Theme.of(ctx).colorScheme.onSurface,
                        ),
                  ),
                ),
                const SizedBox(height: 18),
                if (req.status == 'Pending')
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _showAcceptScheduleDialog(context, req);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: DoctorConstants.statusNormal,
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.check_rounded, size: 18),
                          label: const Text('Accept'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            onUpdateStatus(req.id, 'Declined');
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DoctorConstants.statusDanger,
                            side: const BorderSide(color: DoctorConstants.statusDanger),
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Decline'),
                        ),
                      ),
                    ],
                  )
                else if (req.status == 'Accepted')
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _launchPatientWhatsApp(
                            context,
                            req.patientPhone,
                            req.patientName,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF25D366),
                            foregroundColor: Colors.white,
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.chat_rounded, size: 18),
                          label: const Text('WhatsApp'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _launchPatientCall(
                            context,
                            req.patientPhone,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DoctorConstants.primaryTealDark,
                            side: const BorderSide(color: DoctorConstants.primaryTeal),
                            minimumSize: const Size(0, 44),
                          ),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          label: const Text('Call'),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: const Text('Close'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showAcceptScheduleDialog(
    BuildContext context,
    PatientRequestItem req,
  ) async {
    final now = DateTime.now();
    DateTime selectedDate = DateTime(now.year, now.month, now.day);
    TimeOfDay startTime = TimeOfDay.fromDateTime(now.add(const Duration(minutes: 5)));
    TimeOfDay endTime = TimeOfDay.fromDateTime(now.add(const Duration(minutes: 35)));

    String fmtTime(TimeOfDay t) {
      final dt = DateTime(2000, 1, 1, t.hour, t.minute);
      return DateFormat('hh:mm a').format(dt);
    }

    String to24h(TimeOfDay t) =>
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

    int toMinutes(TimeOfDay t) => t.hour * 60 + t.minute;

    await showDialog<void>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) {
          final isInvalidRange = toMinutes(endTime) <= toMinutes(startTime);
          return AlertDialog(
            title: const Text('Schedule & Accept Patient'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Set consultation date & time for ${req.patientName}. During this time, your profile will be hidden from other customers.',
                  style: Theme.of(dialogCtx).textTheme.bodySmall?.copyWith(height: 1.4),
                ),
                const SizedBox(height: 14),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_rounded, color: DoctorConstants.primaryTeal),
                  title: const Text('Schedule Date', style: TextStyle(fontSize: 12.5)),
                  subtitle: Text(
                    DateFormat('dd MMM yyyy').format(selectedDate),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  trailing: const Text('Change', style: TextStyle(color: DoctorConstants.primaryTeal)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: dialogCtx,
                      initialDate: selectedDate,
                      firstDate: DateTime(now.year, now.month, now.day),
                      lastDate: now.add(const Duration(days: 90)),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.access_time_rounded, color: DoctorConstants.primaryTeal),
                  title: const Text('Start Time', style: TextStyle(fontSize: 12.5)),
                  subtitle: Text(
                    fmtTime(startTime),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  trailing: const Text('Change', style: TextStyle(color: DoctorConstants.primaryTeal)),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: dialogCtx,
                      initialTime: startTime,
                    );
                    if (picked != null) {
                      setDialogState(() {
                        startTime = picked;
                        if (toMinutes(endTime) <= toMinutes(startTime)) {
                          final endMins = (toMinutes(startTime) + 30).clamp(0, 23 * 60 + 59);
                          endTime = TimeOfDay(hour: endMins ~/ 60, minute: endMins % 60);
                        }
                      });
                    }
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.timelapse_rounded, color: DoctorConstants.primaryTeal),
                  title: const Text('End Time', style: TextStyle(fontSize: 12.5)),
                  subtitle: Text(
                    fmtTime(endTime),
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  trailing: const Text('Change', style: TextStyle(color: DoctorConstants.primaryTeal)),
                  onTap: () async {
                    final picked = await showTimePicker(
                      context: dialogCtx,
                      initialTime: endTime,
                    );
                    if (picked != null) {
                      setDialogState(() => endTime = picked);
                    }
                  },
                ),
                if (isInvalidRange)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'End time must be after start time.',
                      style: TextStyle(color: DoctorConstants.statusDanger, fontSize: 12),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: isInvalidRange
                    ? null
                    : () {
                        Navigator.of(dialogCtx).pop();
                        onUpdateStatus(
                          req.id,
                          'Accepted',
                          scheduledDate: DateFormat('yyyy-MM-dd').format(selectedDate),
                          scheduledStartTime: to24h(startTime),
                          scheduledEndTime: to24h(endTime),
                        );
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: DoctorConstants.statusNormal,
                ),
                icon: const Icon(Icons.check_rounded, size: 17),
                label: const Text('Confirm & Accept'),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _detailRow(BuildContext context, IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: DoctorConstants.primaryTeal),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryPill(String count, String label) {
    return Column(
      children: [
        Text(
          count,
          style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 12),
        ),
      ],
    );
  }
}

class AppointmentsSection extends StatefulWidget {
  final List<AppointmentItem> appointments;
  final void Function(String id, String status) onUpdateStatus;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;

  const AppointmentsSection({
    super.key,
    required this.appointments,
    required this.onUpdateStatus,
    this.isLoading = false,
    this.errorMessage,
    this.onRefresh,
  });

  @override
  State<AppointmentsSection> createState() => _AppointmentsSectionState();
}

class _AppointmentsSectionState extends State<AppointmentsSection> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.appointments.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.errorMessage != null && widget.appointments.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: DoctorConstants.statusDanger,
                size: 44,
              ),
              const SizedBox(height: 12),
              Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (widget.onRefresh != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: widget.onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final items = _filter == 'All'
        ? widget.appointments
        : widget.appointments.where((a) => a.status == _filter).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'Scheduled', 'Completed', 'Cancelled'].map((status) {
                final selected = _filter == status;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      status,
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                    visualDensity: VisualDensity.compact,
                    selected: selected,
                    selectedColor: DoctorConstants.primaryTealLight,
                    onSelected: (_) => setState(() => _filter = status),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  children: [
                    const SizedBox(height: 60),
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 48,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _filter == 'All'
                          ? 'No appointments yet'
                          : 'No $_filter appointments',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Accepted patient consultation requests will appear here as scheduled visits.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
              final apt = items[index];
              final color = apt.status == 'Completed'
                  ? DoctorConstants.statusNormal
                  : apt.status == 'Cancelled'
                      ? DoctorConstants.statusDanger
                      : DoctorConstants.primaryTeal;

              return AnimatedStaggeredEntrance(
                index: index,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                apt.visitType == 'Video'
                                    ? Icons.videocam_rounded
                                    : Icons.local_hospital_rounded,
                                color: color,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      apt.age > 0
                                          ? '${apt.patientName} (${apt.age} yrs)'
                                          : apt.patientName,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.8,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${apt.dateLabel} • ${apt.timeSlot} • ${apt.visitType}',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11.8,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            apt.chiefComplaint,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 12.2,
                                  height: 1.35,
                                ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () => _launchPatientWhatsApp(
                                  context,
                                  apt.patientPhone,
                                  apt.patientName,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: Colors.white,
                                  minimumSize: const Size(0, 38),
                                  textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                                icon: const Icon(Icons.chat_rounded, size: 15),
                                label: const Text('WhatsApp'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _launchPatientCall(
                                  context,
                                  apt.patientPhone,
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: DoctorConstants.primaryTealDark,
                                  side: const BorderSide(color: DoctorConstants.primaryTeal),
                                  minimumSize: const Size(0, 38),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(DoctorConstants.buttonRadius),
                                  ),
                                  textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                ),
                                icon: const Icon(Icons.call_rounded, size: 15),
                                label: const Text('Call'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              apt.status == 'Scheduled' ? 'Tap status to update' : 'Visit #${apt.id}',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11),
                            ),
                            apt.status == 'Scheduled'
                                ? PopupMenuButton<String>(
                                    onSelected: (val) => widget.onUpdateStatus(apt.id, val),
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(value: 'Completed', child: Text('Mark Completed')),
                                      PopupMenuItem(value: 'Cancelled', child: Text('Cancel Appointment')),
                                    ],
                                    child: DoctorStatusChip(label: apt.status, color: color),
                                  )
                                : DoctorStatusChip(label: apt.status, color: color),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class PatientHistorySection extends StatefulWidget {
  final List<PatientHistoryItem> history;
  final bool isLoading;
  final String? errorMessage;
  final Future<void> Function()? onRefresh;

  const PatientHistorySection({
    super.key,
    required this.history,
    this.isLoading = false,
    this.errorMessage,
    this.onRefresh,
  });

  @override
  State<PatientHistorySection> createState() => _PatientHistorySectionState();
}

class _PatientHistorySectionState extends State<PatientHistorySection> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    if (widget.isLoading && widget.history.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (widget.errorMessage != null && widget.history.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off_rounded, size: 46, color: Colors.grey),
              const SizedBox(height: 12),
              Text(
                widget.errorMessage!,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (widget.onRefresh != null) ...[
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: widget.onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final filtered = widget.history.where((h) {
      final q = _query.toLowerCase();
      return h.patientName.toLowerCase().contains(q) ||
          h.diagnosis.toLowerCase().contains(q) ||
          h.prescriptionSummary.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search patient name or diagnosis...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? RefreshIndicator(
                  onRefresh: widget.onRefresh ?? () async {},
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 80),
                      Center(
                        child: Column(
                          children: [
                            const Icon(Icons.history_edu_rounded, size: 48, color: Colors.grey),
                            const SizedBox(height: 12),
                            Text(
                              widget.history.isEmpty
                                  ? 'No patient history records yet'
                                  : 'No matching patients found',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              widget.history.isEmpty
                                  ? 'Accepted patient consultations will appear here.'
                                  : 'Try a different name or diagnosis keyword.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: widget.onRefresh ?? () async {},
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 14),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final initial = item.patientName.trim().isNotEmpty
                          ? item.patientName.trim()[0].toUpperCase()
                          : 'P';
                      final titleText = item.age > 0
                          ? '${item.patientName} (${item.age} yrs)'
                          : item.patientName;
                      return AnimatedStaggeredEntrance(
                        index: index,
                        child: Card(
                          margin: EdgeInsets.zero,
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 10,
                                  runSpacing: 8,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        CircleAvatar(
                                          radius: 18,
                                          backgroundColor: DoctorConstants.primaryTealLight,
                                          child: Text(
                                            initial,
                                            style: const TextStyle(
                                              color: DoctorConstants.primaryTealDark,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          titleText,
                                          style: Theme.of(context).textTheme.titleMedium,
                                        ),
                                      ],
                                    ),
                                    DoctorStatusChip(
                                      label: item.sugarReading,
                                      color: DoctorConstants.accentBlue,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text('Last Visit: ${item.lastVisit}', style: Theme.of(context).textTheme.bodyMedium),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).scaffoldBackgroundColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Diagnosis: ${item.diagnosis}',
                                        style: const TextStyle(fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 4),
                                      Text('Rx: ${item.prescriptionSummary}'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class NotificationsSection extends StatelessWidget {
  final List<DoctorNotificationItem> notifications;
  final VoidCallback onMarkAllRead;

  const NotificationsSection({
    super.key,
    required this.notifications,
    required this.onMarkAllRead,
  });

  @override
  Widget build(BuildContext context) {
    final unread = notifications.where((n) => !n.isRead).length;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text('Recent Alerts', style: Theme.of(context).textTheme.titleMedium),
                  if (unread > 0) ...[
                    const SizedBox(width: 8),
                    DoctorStatusChip(label: '$unread New', color: DoctorConstants.primaryTeal),
                  ],
                ],
              ),
              TextButton.icon(
                onPressed: onMarkAllRead,
                icon: const Icon(Icons.done_all_rounded, size: 18),
                label: const Text('Mark all read'),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = notifications[index];
              final isAlert = item.category == 'Alert';
              final iconColor = item.isRead
                  ? Colors.grey
                  : isAlert
                      ? DoctorConstants.statusDanger
                      : DoctorConstants.primaryTealDark;

              return AnimatedStaggeredEntrance(
                index: index,
                child: Card(
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: item.isRead
                            ? Colors.grey.withValues(alpha: 0.12)
                            : iconColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isAlert
                            ? Icons.warning_amber_rounded
                            : Icons.notifications_active_outlined,
                        color: iconColor,
                      ),
                    ),
                    title: Text(
                      item.title,
                      style: TextStyle(
                        fontWeight: item.isRead ? FontWeight.w500 : FontWeight.bold,
                      ),
                    ),
                    subtitle: Text('${item.message}\n${item.timeAgo}'),
                    isThreeLine: true,
                    trailing: item.isRead
                        ? null
                        : const Icon(Icons.circle, size: 10, color: DoctorConstants.primaryTeal),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SettingsSection extends StatefulWidget {
  final VoidCallback onLogout;
  const SettingsSection({super.key, required this.onLogout});

  @override
  State<SettingsSection> createState() => _SettingsSectionState();
}

class _SettingsSectionState extends State<SettingsSection> {
  bool _consultationAlerts = true;
  bool _soundReminders = true;
  bool _autoConfirmReturning = false;
  bool _showClinicalPolicy = false;

  void _copyContact(String label, String value) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$label copied: $value'),
        backgroundColor: DoctorConstants.primaryTeal,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8, top: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text.toUpperCase(),
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            color: Theme.of(context).textTheme.bodyMedium?.color,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<DoctorThemeProvider>();
    final auth = context.watch<DoctorAuthProvider>();
    final doctor = auth.doctor;
    final apiUrl = DoctorApiService().baseUrl;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              // 1. Animated Header Banner
              AnimatedStaggeredEntrance(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF262C36), Color(0xFF161920), Color(0xFF0F1115)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.16),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: DoctorConstants.primaryTeal.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.tune_rounded,
                          color: DoctorConstants.primaryTeal,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Portal Preferences & Support',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              doctor != null
                                  ? 'Signed in as ${doctor.name} • ${doctor.specialization}'
                                  : 'Manage appearance, alerts, support contacts, and session',
                              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 2. Appearance & Clinical Preferences
              AnimatedStaggeredEntrance(
                index: 1,
                child: Column(
                  children: [
                    _sectionLabel(context, 'Appearance & Alerts'),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text('Dark Mode'),
                            subtitle: const Text('Switch between light and dark clinical themes'),
                            secondary: const Icon(Icons.dark_mode_outlined),
                            activeThumbColor: DoctorConstants.primaryTeal,
                            value: themeProv.isDarkMode,
                            onChanged: (_) => themeProv.toggleTheme(),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text('Consultation Alerts'),
                            subtitle: const Text('Instant notifications for new patient booking requests'),
                            secondary: const Icon(Icons.notifications_active_outlined),
                            activeThumbColor: DoctorConstants.primaryTeal,
                            value: _consultationAlerts,
                            onChanged: (v) => setState(() => _consultationAlerts = v),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text('Appointment Sound Reminders'),
                            subtitle: const Text('Play a subtle chime 10 minutes before a visit'),
                            secondary: const Icon(Icons.volume_up_outlined),
                            activeThumbColor: DoctorConstants.primaryTeal,
                            value: _soundReminders,
                            onChanged: (v) => setState(() => _soundReminders = v),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text('Auto-Accept Follow-ups'),
                            subtitle: const Text('Automatically approve returning diabetes follow-up visits'),
                            secondary: const Icon(Icons.autorenew_rounded),
                            activeThumbColor: DoctorConstants.primaryTeal,
                            value: _autoConfirmReturning,
                            onChanged: (v) => setState(() => _autoConfirmReturning = v),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 3. Doctor Support & Contact Directory
              AnimatedStaggeredEntrance(
                index: 2,
                child: Column(
                  children: [
                    _sectionLabel(context, 'Doctor Support & Contact'),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.support_agent_rounded, color: DoctorConstants.primaryTeal),
                            title: const Text('24/7 Doctor Helpline'),
                            subtitle: const Text('+91 1800-120-4580 (Toll-Free)'),
                            trailing: IconButton(
                              tooltip: 'Copy number',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () => _copyContact('Helpline', '+91 1800-120-4580'),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.email_outlined, color: DoctorConstants.primaryTeal),
                            title: const Text('Clinical Support Email'),
                            subtitle: const Text('doctor-support@diacare.in'),
                            trailing: IconButton(
                              tooltip: 'Copy email',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () => _copyContact('Support Email', 'doctor-support@diacare.in'),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.emergency_outlined, color: DoctorConstants.statusDanger),
                            title: const Text('Emergency Escalation Desk'),
                            subtitle: const Text('+91 98765 43210 • Urgent clinical cases'),
                            trailing: IconButton(
                              tooltip: 'Copy number',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () => _copyContact('Emergency Desk', '+91 98765 43210'),
                            ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.verified_user_outlined, color: DoctorConstants.accentBlue),
                            title: const Text('Hospital & Verification Desk'),
                            subtitle: const Text('onboarding@diacare.in • Mon–Sat, 8 AM – 10 PM'),
                            trailing: IconButton(
                              tooltip: 'Copy email',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () => _copyContact('Onboarding Email', 'onboarding@diacare.in'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 4. System, Security & Expandable Clinical Terms
              AnimatedStaggeredEntrance(
                index: 3,
                child: Column(
                  children: [
                    _sectionLabel(context, 'System & Security'),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.dns_outlined),
                            title: const Text('Connected Backend API'),
                            subtitle: Text(apiUrl),
                            trailing: IconButton(
                              tooltip: 'Copy URL',
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              onPressed: () => _copyContact('API URL', apiUrl),
                            ),
                          ),
                          const Divider(height: 1),
                          const ListTile(
                            leading: Icon(Icons.shield_outlined, color: DoctorConstants.statusNormal),
                            title: Text('Session Security'),
                            subtitle: Text('OTP Verified • Encrypted JWT Session Active'),
                          ),
                          const Divider(height: 1),
                          const ListTile(
                            leading: Icon(Icons.info_outline_rounded),
                            title: Text('Application Version'),
                            subtitle: Text('${DoctorConstants.appName} v${DoctorConstants.appVersion}'),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            leading: const Icon(Icons.policy_outlined),
                            title: const Text('Clinical Data & Privacy Policy'),
                            subtitle: const Text('Tap to view doctor portal compliance guidelines'),
                            trailing: AnimatedRotation(
                              turns: _showClinicalPolicy ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              child: const Icon(Icons.keyboard_arrow_down_rounded),
                            ),
                            onTap: () => setState(() => _showClinicalPolicy = !_showClinicalPolicy),
                          ),
                          AnimatedSize(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            child: _showClinicalPolicy
                                ? Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Text(
                                      'DiaCare Doctor Portal encrypts all consultation schedules and patient glucose summaries in transit. Please keep your registered mobile number and hospital timings up to date for accurate patient routing.',
                                      style: TextStyle(fontSize: 12.5, height: 1.45),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // 5. Logout
              AnimatedStaggeredEntrance(
                index: 4,
                child: DoctorSecondaryButton(
                  label: 'Logout from Doctor Portal',
                  icon: Icons.logout_rounded,
                  onPressed: widget.onLogout,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}

String _normalizeIndiaPhone(String rawPhone) {
  final digits = rawPhone.replaceAll(RegExp(r'[^\d]'), '');
  if (digits.length == 10) {
    return '91$digits';
  }
  if (digits.length == 11 && digits.startsWith('0')) {
    return '91${digits.substring(1)}';
  }
  return digits;
}

Future<void> _launchPatientCall(BuildContext context, String rawPhone) async {
  final digits = rawPhone.replaceAll(RegExp(r'[^\d+]'), '');
  if (digits.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Patient phone number is not available.')),
    );
    return;
  }
  final uri = Uri(scheme: 'tel', path: digits);
  if (await canLaunchUrl(uri)) {
    await launchUrl(uri);
  } else if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Patient phone: $digits')),
    );
  }
}

Future<void> _launchPatientWhatsApp(
  BuildContext context,
  String rawPhone,
  String patientName,
) async {
  final waPhone = _normalizeIndiaPhone(rawPhone);
  if (waPhone.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Patient phone number is not available for WhatsApp.')),
    );
    return;
  }
  final text = Uri.encodeComponent(
    'Hello $patientName, your DiaCare consultation has been accepted.',
  );
  final uri = Uri.parse('https://wa.me/$waPhone?text=$text');
  final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!launched && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open WhatsApp on this device.')),
    );
  }
}
