import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/api_service.dart';
import '../../core/constants.dart';
import '../../models/consultation_models.dart';
import '../../models/doctor_model.dart';
import '../../providers/theme_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/info_card.dart';
import '../auth/doctor_profile_setup_screen.dart';

class DashboardOverviewSection extends StatelessWidget {
  final DoctorModel doctor;
  final int pendingRequestsCount;
  final int todayAppointmentsCount;
  final int totalPatientsCount;
  final void Function(int) onNavigateTab;

  const DashboardOverviewSection({
    super.key,
    required this.doctor,
    required this.pendingRequestsCount,
    required this.todayAppointmentsCount,
    required this.totalPatientsCount,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 1100 ? 3 : (width >= 650 ? 2 : 1);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, ${doctor.name}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${doctor.specialization} • ${doctor.hospitalName}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.92),
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _bannerPill(Icons.wb_sunny_outlined, 'Morning: ${doctor.formattedMorning}'),
                    _bannerPill(Icons.nights_stay_outlined, 'Evening: ${doctor.formattedEvening}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Metric Cards
          GridView.count(
            crossAxisCount: crossAxisCount,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 16,
            mainAxisSpacing: 16,
            childAspectRatio: width >= 650 ? 1.85 : 2.2,
            children: [
              StatMetricCard(
                title: 'Patient Requests',
                value: '$pendingRequestsCount',
                subtitle: 'Awaiting your review',
                icon: Icons.pending_actions_rounded,
                color: DoctorConstants.statusWarning,
              ),
              StatMetricCard(
                title: "Today's Appointments",
                value: '$todayAppointmentsCount',
                subtitle: 'Scheduled consultations',
                icon: Icons.calendar_today_rounded,
                color: DoctorConstants.primaryTeal,
              ),
              StatMetricCard(
                title: 'Patients Treated',
                value: '$totalPatientsCount',
                subtitle: 'Active clinical records',
                icon: Icons.groups_rounded,
                color: DoctorConstants.statusNormal,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Doctor Profile & Availability Summary Card
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Clinical Profile & Availability',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: false),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  _detailRow(Icons.person_outline, 'Doctor Name', doctor.name),
                  _detailRow(Icons.local_hospital_outlined, 'Working Hospital', doctor.hospitalName),
                  _detailRow(Icons.medical_information_outlined, 'Specialization', doctor.specialization),
                  _detailRow(Icons.wb_sunny_outlined, 'Morning Timings', doctor.formattedMorning),
                  _detailRow(Icons.nights_stay_outlined, 'Evening / Night Timings', doctor.formattedEvening),
                  _detailRow(
                    Icons.event_available_outlined,
                    'Available Days',
                    doctor.availableDays.isEmpty ? 'Not set' : doctor.availableDays.join(', '),
                  ),
                  _detailRow(Icons.phone_outlined, 'Primary Contact', doctor.formattedContact),
                  _detailRow(Icons.phone_forwarded_outlined, 'Alternative Contact', doctor.formattedAltContact),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => onNavigateTab(3),
                        style: ElevatedButton.styleFrom(minimumSize: const Size(180, 44)),
                        icon: const Icon(Icons.pending_actions_rounded, size: 18),
                        label: const Text('View Patient Requests'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => onNavigateTab(4),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(180, 44)),
                        icon: const Icon(Icons.calendar_month_rounded, size: 18),
                        label: const Text('Manage Appointments'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: DoctorConstants.primaryTeal),
          const SizedBox(width: 12),
          SizedBox(
            width: 170,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF64748B)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class MyProfileSection extends StatelessWidget {
  final DoctorModel doctor;
  const MyProfileSection({super.key, required this.doctor});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: DoctorConstants.primaryTealLight,
                      child: Text(
                        doctor.name.isNotEmpty ? doctor.name[0].toUpperCase() : 'D',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                          color: DoctorConstants.primaryTealDark,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doctor.name, style: Theme.of(context).textTheme.titleLarge),
                          Text(
                            '${doctor.specialization} • ${doctor.hospitalName}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ],
                      ),
                    ),
                    const DoctorStatusChip(
                      label: 'Verified',
                      color: DoctorConstants.statusNormal,
                    ),
                  ],
                ),
                const Divider(height: 32),
                _profileTile('Registered Mobile', doctor.formattedContact),
                _profileTile('Alternative Mobile', doctor.formattedAltContact),
                _profileTile('Hospital / Clinic', doctor.hospitalName),
                _profileTile('Specialization', doctor.specialization),
                _profileTile('Morning Hours', doctor.formattedMorning),
                _profileTile('Evening / Night Hours', doctor.formattedEvening),
                _profileTile('Available Days', doctor.availableDays.join(', ')),
                const SizedBox(height: 22),
                DoctorPrimaryButton(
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileTile(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 165,
            child: Text(label, style: const TextStyle(color: Color(0xFF64748B))),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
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
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Active Consultation Slots', style: Theme.of(context).textTheme.titleLarge),
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DoctorProfileSetupScreen(isInitialSetup: false),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                        label: const Text('Update Timings'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      _slotCard(
                        icon: Icons.wb_sunny_rounded,
                        title: 'Morning Session',
                        time: doctor.formattedMorning,
                        color: DoctorConstants.statusWarning,
                      ),
                      _slotCard(
                        icon: Icons.nights_stay_rounded,
                        title: 'Evening / Night Session',
                        time: doctor.formattedEvening,
                        color: DoctorConstants.accentBlue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text('Weekly Availability', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: DoctorConstants.weekDays.map((day) {
                      final active = doctor.availableDays.contains(day);
                      return Chip(
                        avatar: Icon(
                          active ? Icons.check_circle : Icons.cancel_outlined,
                          size: 18,
                          color: active ? DoctorConstants.statusNormal : Colors.grey,
                        ),
                        label: Text(day),
                        backgroundColor: active
                            ? DoctorConstants.statusNormal.withValues(alpha: 0.1)
                            : Colors.grey.withValues(alpha: 0.1),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _slotCard({
    required IconData icon,
    required String title,
    required String time,
    required Color color,
  }) {
    return Container(
      width: 280,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(time, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PatientRequestsSection extends StatelessWidget {
  final List<PatientRequestItem> requests;
  final void Function(String id, String status) onUpdateStatus;

  const PatientRequestsSection({
    super.key,
    required this.requests,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: requests.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final req = requests[index];
        final isUrgent = req.urgency == 'High';
        final statusColor = req.status == 'Accepted'
            ? DoctorConstants.statusNormal
            : req.status == 'Declined'
                ? DoctorConstants.statusDanger
                : DoctorConstants.statusWarning;

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${req.patientName} (${req.age} yrs, ${req.gender})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (isUrgent)
                      const DoctorStatusChip(
                        label: 'Urgent',
                        color: DoctorConstants.statusDanger,
                      ),
                    const SizedBox(width: 8),
                    DoctorStatusChip(label: req.status, color: statusColor),
                  ],
                ),
                const SizedBox(height: 8),
                Text(req.symptoms, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 8),
                Text(
                  'Requested Slot: ${req.requestedSlot}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (req.status == 'Pending') ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => onUpdateStatus(req.id, 'Accepted'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DoctorConstants.statusNormal,
                          minimumSize: const Size(120, 40),
                        ),
                        icon: const Icon(Icons.check, size: 18),
                        label: const Text('Accept'),
                      ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        onPressed: () => onUpdateStatus(req.id, 'Declined'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: DoctorConstants.statusDanger,
                          side: const BorderSide(color: DoctorConstants.statusDanger),
                          minimumSize: const Size(120, 40),
                        ),
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Decline'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class AppointmentsSection extends StatelessWidget {
  final List<AppointmentItem> appointments;
  final void Function(String id, String status) onUpdateStatus;

  const AppointmentsSection({
    super.key,
    required this.appointments,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: appointments.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final apt = appointments[index];
        final color = apt.status == 'Completed'
            ? DoctorConstants.statusNormal
            : apt.status == 'Cancelled'
                ? DoctorConstants.statusDanger
                : DoctorConstants.primaryTeal;

        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.14),
              child: Icon(
                apt.visitType == 'Video' ? Icons.videocam_rounded : Icons.local_hospital_rounded,
                color: color,
              ),
            ),
            title: Text(
              '${apt.patientName} (${apt.age} yrs)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                Text('${apt.dateLabel} at ${apt.timeSlot} • ${apt.visitType}'),
                Text(apt.chiefComplaint),
              ],
            ),
            trailing: apt.status == 'Scheduled'
                ? PopupMenuButton<String>(
                    onSelected: (val) => onUpdateStatus(apt.id, val),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'Completed', child: Text('Mark Completed')),
                      PopupMenuItem(value: 'Cancelled', child: Text('Cancel Appointment')),
                    ],
                    child: DoctorStatusChip(label: apt.status, color: color),
                  )
                : DoctorStatusChip(label: apt.status, color: color),
          ),
        );
      },
    );
  }
}

class PatientHistorySection extends StatefulWidget {
  final List<PatientHistoryItem> history;
  const PatientHistorySection({super.key, required this.history});

  @override
  State<PatientHistorySection> createState() => _PatientHistorySectionState();
}

class _PatientHistorySectionState extends State<PatientHistorySection> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.history.where((h) {
      final q = _query.toLowerCase();
      return h.patientName.toLowerCase().contains(q) ||
          h.diagnosis.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
          child: TextField(
            decoration: const InputDecoration(
              hintText: 'Search patient name or diagnosis...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(24),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = filtered[index];
              return Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${item.patientName} (${item.age} yrs)',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            item.lastVisit,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Diagnosis: ${item.diagnosis}', style: const TextStyle(fontWeight: FontWeight.w500)),
                      const SizedBox(height: 4),
                      Text('Latest Sugar: ${item.sugarReading}'),
                      const SizedBox(height: 4),
                      Text('Rx: ${item.prescriptionSummary}'),
                    ],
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Recent Alerts', style: Theme.of(context).textTheme.titleMedium),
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
            padding: const EdgeInsets.all(24),
            itemCount: notifications.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final item = notifications[index];
              return Card(
                margin: EdgeInsets.zero,
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: item.isRead
                        ? Colors.grey.withValues(alpha: 0.15)
                        : DoctorConstants.primaryTealLight,
                    child: Icon(
                      item.category == 'Alert'
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_active_outlined,
                      color: item.isRead
                          ? Colors.grey
                          : DoctorConstants.primaryTealDark,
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
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class SettingsSection extends StatelessWidget {
  final VoidCallback onLogout;
  const SettingsSection({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<DoctorThemeProvider>();
    final apiUrl = DoctorApiService().baseUrl;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Dark Mode'),
                    subtitle: const Text('Switch between light and dark clinical themes'),
                    secondary: const Icon(Icons.dark_mode_outlined),
                    value: themeProv.isDarkMode,
                    onChanged: (_) => themeProv.toggleTheme(),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.dns_outlined),
                    title: const Text('Connected Backend API'),
                    subtitle: Text(apiUrl),
                  ),
                  const Divider(height: 1),
                  const ListTile(
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('Application Version'),
                    subtitle: Text('${DoctorConstants.appName} v${DoctorConstants.appVersion}'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DoctorSecondaryButton(
              label: 'Logout from Doctor Portal',
              icon: Icons.logout_rounded,
              onPressed: onLogout,
            ),
          ],
        ),
      ),
    );
  }
}
