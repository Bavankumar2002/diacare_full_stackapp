import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/api_service.dart';
import '../../core/constants.dart';
import '../../models/doctor_consultation_model.dart';

class DoctorConsultationScreen extends StatefulWidget {
  const DoctorConsultationScreen({super.key});

  @override
  State<DoctorConsultationScreen> createState() => _DoctorConsultationScreenState();
}

class _DoctorConsultationScreenState extends State<DoctorConsultationScreen> {
  final ApiService _api = ApiService();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  List<DoctorConsultationModel> _doctors = [];
  String _selectedSpecialization = 'All';

  static const List<String> _filters = [
    'All',
    'General Physician',
    'Cardiologist',
    'Dentist',
    'Dermatologist',
    'Neurologist',
    'Orthopedic',
    'Pediatrician',
  ];

  @override
  void initState() {
    super.initState();
    _fetchDoctors();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchDoctors() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _api.get(
      '/api/doctor/list.php',
      queryParams: {
        if (_searchController.text.trim().isNotEmpty) 'q': _searchController.text.trim(),
        if (_selectedSpecialization != 'All') 'specialization': _selectedSpecialization,
      },
    );

    if (!mounted) return;

    if (response.success && response.data != null) {
      final rawList = response.data['doctors'] as List<dynamic>? ?? [];
      setState(() {
        _doctors = rawList
            .map((e) => DoctorConsultationModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = response.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _callDoctor(DoctorConsultationModel doctor) async {
    final uri = Uri(scheme: 'tel', path: '${doctor.countryCode}${doctor.phone}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Doctor contact: ${doctor.formattedContact}')),
      );
    }
  }

  void _openBookingSheet(DoctorConsultationModel doctor) {
    String selectedSession = 'Morning (${doctor.formattedMorning})';
    final symptomsController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppConstants.primaryTealLight,
                        child: Text(
                          doctor.name.isNotEmpty ? doctor.name[0].toUpperCase() : 'D',
                          style: const TextStyle(
                            color: AppConstants.primaryTealDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Book with ${doctor.name}',
                              style: Theme.of(ctx).textTheme.titleMedium,
                            ),
                            Text(
                              '${doctor.specialization} • ${doctor.hospitalName}',
                              style: Theme.of(ctx).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Select Consultation Session',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Morning (${doctor.formattedMorning})',
                      'Evening (${doctor.formattedEvening})',
                    ].map((session) {
                      return ChoiceChip(
                        label: Text(session),
                        selected: selectedSession == session,
                        selectedColor: AppConstants.primaryTealLight,
                        onSelected: (_) => setSheetState(() => selectedSession = session),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: symptomsController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Symptoms / Reason for Consultation',
                      hintText: 'e.g. Fasting sugar 180 mg/dL, routine review...',
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Consultation request sent to ${doctor.name} ($selectedSession).',
                            ),
                            backgroundColor: AppConstants.statusNormal,
                          ),
                        );
                      },
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: const Text('Confirm Consultation Request'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Doctor Consultation'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _fetchDoctors,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppConstants.primaryTeal,
        onRefresh: _fetchDoctors,
        child: Column(
          children: [
            // Hero Banner
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppConstants.primaryTeal, AppConstants.primaryTealDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Consult Verified Doctors',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 3),
                        Text(
                          'Browse available specialists, hospital timings, and book a visit.',
                          style: TextStyle(color: Colors.white70, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: TextField(
                controller: _searchController,
                onSubmitted: (_) => _fetchDoctors(),
                decoration: InputDecoration(
                  hintText: 'Search doctor, hospital, or specialization...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            _searchController.clear();
                            _fetchDoctors();
                          },
                        )
                      : null,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),

            // Specialization Chips
            SizedBox(
              height: 46,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final spec = _filters[index];
                  final selected = _selectedSpecialization == spec;
                  return ChoiceChip(
                    label: Text(spec),
                    selected: selected,
                    selectedColor: AppConstants.primaryTealLight,
                    onSelected: (_) {
                      setState(() => _selectedSpecialization = spec);
                      _fetchDoctors();
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // Doctor List
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.error_outline, color: AppConstants.statusDanger, size: 42),
                                const SizedBox(height: 10),
                                Text(_errorMessage!, textAlign: TextAlign.center),
                                const SizedBox(height: 14),
                                ElevatedButton(
                                  onPressed: _fetchDoctors,
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _doctors.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.medical_information_outlined,
                                      size: 48,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      'No doctors found matching your filter.',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                              itemCount: _doctors.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                return _buildDoctorCard(_doctors[index]);
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoctorCard(DoctorConsultationModel doc) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppConstants.primaryTealLight,
                  child: doc.profilePhoto.isNotEmpty
                      ? ClipOval(
                          child: Image.network(
                            '${_api.baseUrl.replaceAll(RegExp(r'/+$'), '')}/${doc.profilePhoto}',
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Text(
                              doc.name.isNotEmpty ? doc.name[0].toUpperCase() : 'D',
                              style: const TextStyle(
                                color: AppConstants.primaryTealDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 20,
                              ),
                            ),
                          ),
                        )
                      : Text(
                          doc.name.isNotEmpty ? doc.name[0].toUpperCase() : 'D',
                          style: const TextStyle(
                            color: AppConstants.primaryTealDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              doc.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.verified_rounded,
                            color: AppConstants.statusNormal,
                            size: 16,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        doc.specialization,
                        style: const TextStyle(
                          color: AppConstants.primaryTealDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        doc.hospitalName,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.wb_sunny_outlined, size: 16, color: AppConstants.statusWarning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Morning: ${doc.formattedMorning}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.nights_stay_outlined, size: 16, color: Color(0xFF0284C7)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Evening: ${doc.formattedEvening}',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.event_available_outlined, size: 16, color: AppConstants.primaryTeal),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Days: ${doc.availableDays.join(', ')}',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _openBookingSheet(doc),
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                    icon: const Icon(Icons.calendar_month_rounded, size: 18),
                    label: const Text('Book Consultation'),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _callDoctor(doc),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppConstants.primaryTealDark,
                    side: const BorderSide(color: AppConstants.primaryTeal),
                    minimumSize: const Size(92, 44),
                  ),
                  icon: const Icon(Icons.call_rounded, size: 18),
                  label: const Text('Call'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
