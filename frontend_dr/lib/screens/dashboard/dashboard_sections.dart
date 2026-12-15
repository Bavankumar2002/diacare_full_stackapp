import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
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

class DashboardOverviewSection extends StatelessWidget {
  final DoctorModel doctor;
  final List<PatientRequestItem> requests;
  final List<AppointmentItem> appointments;
  final int totalPatientsCount;
  final void Function(int) onNavigateTab;

  const DashboardOverviewSection({
    super.key,
    required this.doctor,
    required this.requests,
    required this.appointments,
    required this.totalPatientsCount,
    required this.onNavigateTab,
  });

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final kpiColumns = width >= 1150 ? 4 : (width >= 680 ? 2 : 1);
    final isWideWorkspace = width >= 1050;
    final pendingCount = requests.where((r) => r.status == 'Pending').length;
    final todayAppointments = appointments.where((a) => a.dateLabel == 'Today').toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? DoctorConstants.bgDark : DoctorConstants.bgLight;
    final firstName = doctor.name.trim().isNotEmpty ? doctor.name.trim().split(' ').first : 'Doctor';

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
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Executive Clinical Hero Banner inside dark top header (matches customer app)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [DoctorConstants.primaryTeal, DoctorConstants.primaryTealDark],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: DoctorConstants.primaryTeal.withValues(alpha: 0.28),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DoctorAvatarWidget(
                          name: doctor.name,
                          profilePhoto: doctor.profilePhoto,
                          radius: 28,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          textColor: Colors.white,
                        ),
                        const SizedBox(width: 16),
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
                                    'Welcome, ${doctor.name}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 17,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.verified_rounded, color: Colors.white, size: 14),
                                        SizedBox(width: 4),
                                        Text(
                                          'Verified',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${doctor.specialization}  •  ${doctor.hospitalName}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        _bannerPill(Icons.wb_sunny_outlined, 'Morning: ${doctor.formattedMorning}'),
                        _bannerPill(Icons.nights_stay_outlined, 'Evening: ${doctor.formattedEvening}'),
                        _bannerPill(
                          Icons.event_available_outlined,
                          'Days: ${doctor.availableDays.join(", ")}',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Rounded Dashboard Panel Container (matches customer app)
            Container(
              decoration: BoxDecoration(
                color: sheetBg,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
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
                  Row(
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
                                  'Dr. $firstName',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'On Duty • ${todayAppointments.length} visits today',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onNavigateTab(2),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: DoctorConstants.primaryTeal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule_rounded, color: DoctorConstants.primaryTeal, size: 18),
                              SizedBox(width: 6),
                              Text(
                                'Schedule',
                                style: TextStyle(
                                  color: DoctorConstants.primaryTeal,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  Text(
                    'Practice Overview',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 14),

                  // KPI Grid
                  GridView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: kpiColumns,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 146,
                    ),
                    children: [
                      AnimatedStaggeredEntrance(
                        index: 1,
                        child: StatMetricCard(
                          title: 'Pending Requests',
                          value: '$pendingCount',
                          subtitle: 'Awaiting your approval',
                          icon: Icons.pending_actions_rounded,
                          color: DoctorConstants.statusWarning,
                        ),
                      ),
                      AnimatedStaggeredEntrance(
                        index: 2,
                        child: StatMetricCard(
                          title: "Today's Visits",
                          value: '${todayAppointments.length}',
                          subtitle: 'Scheduled consultations',
                          icon: Icons.calendar_today_rounded,
                          color: DoctorConstants.primaryTeal,
                        ),
                      ),
                      AnimatedStaggeredEntrance(
                        index: 3,
                        child: StatMetricCard(
                          title: 'Patients Treated',
                          value: '$totalPatientsCount',
                          subtitle: 'Active clinical records',
                          icon: Icons.groups_rounded,
                          color: DoctorConstants.statusNormal,
                        ),
                      ),
                      AnimatedStaggeredEntrance(
                        index: 4,
                        child: StatMetricCard(
                          title: 'Available Days',
                          value: '${doctor.availableDays.length}/7',
                          subtitle: 'Weekly consultation days',
                          icon: Icons.schedule_rounded,
                          color: DoctorConstants.accentBlue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Two-column Workspace: Today's Queue + Clinical Profile Summary
                  if (isWideWorkspace)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 5,
                          child: AnimatedStaggeredEntrance(
                            index: 5,
                            child: _buildTodayQueueCard(context, todayAppointments),
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          flex: 6,
                          child: AnimatedStaggeredEntrance(
                            index: 6,
                            child: _buildClinicalProfileCard(context),
                          ),
                        ),
                      ],
                    )
                  else ...[
                    AnimatedStaggeredEntrance(
                      index: 5,
                      child: _buildClinicalProfileCard(context),
                    ),
                    const SizedBox(height: 20),
                    AnimatedStaggeredEntrance(
                      index: 6,
                      child: _buildTodayQueueCard(context, todayAppointments),
                    ),
                  ],
                ],
              ),
            ),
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

  Widget _bannerPill(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 15),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w500),
          ),
        ],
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
  final void Function(String id, String status) onUpdateStatus;

  const PatientRequestsSection({
    super.key,
    required this.requests,
    required this.onUpdateStatus,
  });

  @override
  Widget build(BuildContext context) {
    final pendingCount = requests.where((r) => r.status == 'Pending').length;
    final acceptedCount = requests.where((r) => r.status == 'Accepted').length;

    return ListView(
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
        ...List.generate(requests.length, (index) {
          final req = requests[index];
          final isUrgent = req.urgency == 'High';
          final statusColor = req.status == 'Accepted'
              ? DoctorConstants.statusNormal
              : req.status == 'Declined'
                  ? DoctorConstants.statusDanger
                  : DoctorConstants.statusWarning;

          return Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: AnimatedStaggeredEntrance(
              index: index + 1,
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: isUrgent
                                ? DoctorConstants.statusDanger.withValues(alpha: 0.14)
                                : DoctorConstants.primaryTealLight,
                            child: Text(
                              req.patientName[0],
                              style: TextStyle(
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
                                Text(
                                  '${req.patientName} (${req.age} yrs, ${req.gender})',
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  'Slot: ${req.requestedSlot}',
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          if (isUrgent) ...[
                            const DoctorStatusChip(
                              label: 'Urgent',
                              color: DoctorConstants.statusDanger,
                            ),
                            const SizedBox(width: 6),
                          ],
                          DoctorStatusChip(label: req.status, color: statusColor),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).scaffoldBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(req.symptoms, style: Theme.of(context).textTheme.bodyLarge),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: req.status == 'Pending'
                            ? Padding(
                                key: ValueKey('actions-${req.id}'),
                                padding: const EdgeInsets.only(top: 14),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () => onUpdateStatus(req.id, 'Accepted'),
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
                                        onPressed: () => onUpdateStatus(req.id, 'Declined'),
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
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }),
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

  const AppointmentsSection({
    super.key,
    required this.appointments,
    required this.onUpdateStatus,
  });

  @override
  State<AppointmentsSection> createState() => _AppointmentsSectionState();
}

class _AppointmentsSectionState extends State<AppointmentsSection> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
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
                    label: Text(status),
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
          child: ListView.separated(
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
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            apt.visitType == 'Video'
                                ? Icons.videocam_rounded
                                : Icons.local_hospital_rounded,
                            color: color,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${apt.patientName} (${apt.age} yrs)',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${apt.dateLabel} • ${apt.timeSlot} • ${apt.visitType}',
                                style: TextStyle(color: color, fontWeight: FontWeight.w500, fontSize: 12.5),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                apt.chiefComplaint,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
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
          child: ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: filtered.length,
            separatorBuilder: (_, _) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = filtered[index];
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
                                    item.patientName[0],
                                    style: const TextStyle(
                                      color: DoctorConstants.primaryTealDark,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '${item.patientName} (${item.age} yrs)',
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

class SettingsSection extends StatelessWidget {
  final VoidCallback onLogout;
  const SettingsSection({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<DoctorThemeProvider>();
    final apiUrl = DoctorApiService().baseUrl;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            children: [
              AnimatedStaggeredEntrance(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.tune_rounded, color: Color(0xFF5EEAD4), size: 30),
                      SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Portal Preferences',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Manage appearance, API connection, and session',
                              style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              AnimatedStaggeredEntrance(
                index: 1,
                child: Card(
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
              ),
              const SizedBox(height: 20),
              AnimatedStaggeredEntrance(
                index: 2,
                child: DoctorSecondaryButton(
                  label: 'Logout from Doctor Portal',
                  icon: Icons.logout_rounded,
                  onPressed: onLogout,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
