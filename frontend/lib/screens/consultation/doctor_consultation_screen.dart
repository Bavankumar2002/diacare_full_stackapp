import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  List<String> _availableCities = [];
  String _selectedSpecialization = 'All';
  String _nearMeLocation = '';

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
    _initLocationAndDoctors();
  }

  Future<void> _initLocationAndDoctors() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLoc = prefs.getString('near_me_location') ?? '';
    if (mounted) {
      setState(() => _nearMeLocation = savedLoc.trim());
    }
    _fetchDoctors();
  }

  Future<void> _saveLocation(String location) async {
    final clean = location.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('near_me_location', clean);
    if (mounted) {
      setState(() => _nearMeLocation = clean);
    }
    _fetchDoctors();
  }

  void _openLocationPicker() {
    final controller = TextEditingController(text: _nearMeLocation);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Doctors Near Me', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your City, Area, or Pincode to view doctors near you:',
              style: TextStyle(fontSize: 12.5, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'e.g., Madurai or 625001',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              onSubmitted: (val) {
                Navigator.pop(ctx);
                _saveLocation(val);
              },
            ),
            if (_availableCities.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Available Cities:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _availableCities.map((c) => ActionChip(
                  label: Text(c, style: const TextStyle(fontSize: 11.5)),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _saveLocation(c);
                  },
                )).toList(),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              _saveLocation(controller.text);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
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
        'near_me': '1',
        if (_nearMeLocation.isNotEmpty) 'city': _nearMeLocation,
        if (_searchController.text.trim().isNotEmpty) 'q': _searchController.text.trim(),
        if (_selectedSpecialization != 'All') 'specialization': _selectedSpecialization,
      },
    );

    if (!mounted) return;

    if (response.success && response.data != null) {
      final rawList = response.data['doctors'] as List<dynamic>? ?? [];
      final rawCities = response.data['cities'] as List<dynamic>? ?? [];
      setState(() {
        _doctors = rawList
            .map((e) => DoctorConsultationModel.fromJson(e as Map<String, dynamic>))
            .toList();
        _availableCities = rawCities.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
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
    String selectedUrgency = 'Normal';
    final symptomsController = TextEditingController();
    bool isSubmitting = false;
    String? sheetError;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return SingleChildScrollView(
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
                        onSelected: isSubmitting
                            ? null
                            : (_) => setSheetState(() => selectedSession = session),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Priority',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Normal'),
                        selected: selectedUrgency == 'Normal',
                        selectedColor: AppConstants.primaryTealLight,
                        onSelected: isSubmitting
                            ? null
                            : (_) => setSheetState(() => selectedUrgency = 'Normal'),
                      ),
                      ChoiceChip(
                        label: const Text('Urgent'),
                        selected: selectedUrgency == 'High',
                        selectedColor: AppConstants.statusDanger.withValues(alpha: 0.16),
                        onSelected: isSubmitting
                            ? null
                            : (_) => setSheetState(() => selectedUrgency = 'High'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: symptomsController,
                    maxLines: 3,
                    enabled: !isSubmitting,
                    decoration: const InputDecoration(
                      labelText: 'Symptoms / Reason for Consultation',
                      hintText: 'e.g. Fasting sugar 180 mg/dL, routine review...',
                    ),
                  ),
                  if (sheetError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      sheetError!,
                      style: const TextStyle(
                        color: AppConstants.statusDanger,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: isSubmitting
                          ? null
                          : () async {
                              final symptoms = symptomsController.text.trim();
                              if (symptoms.isEmpty) {
                                setSheetState(() {
                                  sheetError = 'Please enter your symptoms or reason for consultation.';
                                });
                                return;
                              }

                              setSheetState(() {
                                isSubmitting = true;
                                sheetError = null;
                              });

                              final res = await _api.post(
                                '/api/consultation/request.php',
                                body: {
                                  'doctor_id': doctor.id,
                                  'requested_slot': selectedSession,
                                  'symptoms': symptoms,
                                  'urgency': selectedUrgency,
                                },
                              );

                              if (!ctx.mounted) return;

                              if (res.success) {
                                Navigator.of(ctx).pop();
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Consultation request sent to ${doctor.name} ($selectedSession).',
                                      ),
                                      backgroundColor: AppConstants.statusNormal,
                                    ),
                                  );
                                }
                              } else {
                                setSheetState(() {
                                  isSubmitting = false;
                                  sheetError = res.message.isNotEmpty
                                      ? res.message
                                      : 'Failed to send consultation request.';
                                });
                              }
                            },
                      icon: isSubmitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline_rounded),
                      label: Text(
                        isSubmitting ? 'Sending Request...' : 'Confirm Consultation Request',
                      ),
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

  Future<void> _openMyRequestsSheet() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (ctx, scrollController) {
            return FutureBuilder<ApiResponse>(
              future: _api.get('/api/consultation/my-requests.php'),
              builder: (ctx, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final res = snapshot.data;
                if (res == null || !res.success || res.data == null) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(res?.message ?? 'Could not load consultation requests.'),
                    ),
                  );
                }

                final list = (res.data['requests'] as List<dynamic>? ?? [])
                    .cast<Map<String, dynamic>>();

                return Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'My Consultation Requests',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    Expanded(
                      child: list.isEmpty
                          ? const Center(
                              child: Text('You have not sent any consultation requests yet.'),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: list.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final item = list[index];
                                final status = item['status']?.toString() ?? 'Pending';
                                final statusColor = status == 'Accepted'
                                    ? AppConstants.statusNormal
                                    : status == 'Declined'
                                        ? AppConstants.statusDanger
                                        : AppConstants.statusWarning;
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item['doctor_name']?.toString() ?? 'Doctor',
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 15,
                                                ),
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: statusColor.withValues(alpha: 0.14),
                                                borderRadius: BorderRadius.circular(20),
                                              ),
                                              child: Text(
                                                status,
                                                style: TextStyle(
                                                  color: statusColor,
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${item['doctor_specialization'] ?? ''} • ${item['doctor_hospital'] ?? ''}',
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                            fontSize: 12.5,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'Slot: ${item['requested_slot'] ?? ''}',
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                        if ((item['scheduled_label']?.toString() ?? '').isNotEmpty) ...[
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppConstants.primaryTealLight,
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                  Icons.event_available_rounded,
                                                  size: 15,
                                                  color: AppConstants.primaryTealDark,
                                                ),
                                                const SizedBox(width: 6),
                                                Flexible(
                                                  child: Text(
                                                    'Scheduled: ${item['scheduled_label']}',
                                                    style: const TextStyle(
                                                      color: AppConstants.primaryTealDark,
                                                      fontWeight: FontWeight.w600,
                                                      fontSize: 12.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Text(
                                          item['symptoms']?.toString() ?? '',
                                          style: TextStyle(
                                            color: Colors.grey.shade700,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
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
            tooltip: 'My Requests',
            onPressed: _openMyRequestsSheet,
            icon: const Icon(Icons.assignment_outlined),
          ),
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

            // Near Me Location Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
              child: InkWell(
                onTap: _openLocationPicker,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: AppConstants.primaryTealLight.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppConstants.primaryTeal.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_rounded, size: 17, color: AppConstants.primaryTealDark),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _nearMeLocation.isNotEmpty
                              ? 'Near Me: $_nearMeLocation'
                              : 'Set your City or Pincode for Near Me doctors',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppConstants.primaryTealDark,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _nearMeLocation.isNotEmpty ? 'Change' : 'Set',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppConstants.primaryTeal,
                        ),
                      ),
                    ],
                  ),
                ),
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
                                      _nearMeLocation.isEmpty
                                          ? 'Set your City or Pincode to see doctors near you.'
                                          : 'No doctors found near "$_nearMeLocation".',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                    const SizedBox(height: 12),
                                    ElevatedButton.icon(
                                      onPressed: _openLocationPicker,
                                      icon: const Icon(Icons.location_on_rounded, size: 16),
                                      label: Text(_nearMeLocation.isEmpty ? 'Set Your Location' : 'Change Location'),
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
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 15),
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
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        doc.city.isNotEmpty
                            ? '${doc.hospitalName} • ${doc.city}${doc.pincode.isNotEmpty ? ' (${doc.pincode})' : ''}'
                            : doc.hospitalName,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 11.5),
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
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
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
                          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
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
                          style: const TextStyle(fontSize: 11.5),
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
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 42),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.calendar_month_rounded, size: 16),
                    label: const Text(
                      'Book Consultation',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: () => _callDoctor(doc),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppConstants.primaryTealDark,
                    side: const BorderSide(color: AppConstants.primaryTeal),
                    minimumSize: const Size(86, 42),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.call_rounded, size: 16),
                  label: const Text('Call', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
