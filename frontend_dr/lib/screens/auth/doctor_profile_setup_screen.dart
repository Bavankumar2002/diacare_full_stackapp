import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../core/api_service.dart';
import '../../core/constants.dart';
import '../../providers/doctor_auth_provider.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/doctor_avatar.dart';
import '../dashboard/doctor_dashboard_shell.dart';
import 'doctor_pending_approval_screen.dart';

class DoctorProfileSetupScreen extends StatefulWidget {
  final bool isInitialSetup;

  const DoctorProfileSetupScreen({
    super.key,
    this.isInitialSetup = false,
  });

  @override
  State<DoctorProfileSetupScreen> createState() => _DoctorProfileSetupScreenState();
}

class _DoctorProfileSetupScreenState extends State<DoctorProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _nameController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _customSpecializationController = TextEditingController();
  final _altPhoneController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  Uint8List? _localPhotoBytes;
  bool _isUploadingPhoto = false;
  Uint8List? _localIdProofBytes;
  bool _isUploadingIdProof = false;
  String? _selectedSpecialization;
  String _morningFrom = '09:00 AM';
  String _morningTo = '01:00 PM';
  String _eveningFrom = '05:00 PM';
  String _eveningTo = '09:00 PM';
  List<String> _selectedDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  bool _noAltPhone = false;

  @override
  void initState() {
    super.initState();
    final doc = context.read<DoctorAuthProvider>().doctor;
    if (doc != null && doc.isProfileComplete) {
      _nameController.text = doc.name;
      _hospitalController.text = doc.hospitalName;
      if (DoctorConstants.specializations.contains(doc.specialization)) {
        _selectedSpecialization = doc.specialization;
      } else if (doc.specialization.isNotEmpty) {
        _selectedSpecialization = 'Other';
        _customSpecializationController.text = doc.specialization;
      }
      if (doc.morningFrom.isNotEmpty) _morningFrom = doc.morningFrom;
      if (doc.morningTo.isNotEmpty) _morningTo = doc.morningTo;
      if (doc.eveningFrom.isNotEmpty) _eveningFrom = doc.eveningFrom;
      if (doc.eveningTo.isNotEmpty) _eveningTo = doc.eveningTo;
      if (doc.availableDays.isNotEmpty) {
        _selectedDays = List<String>.from(doc.availableDays);
      }
      _noAltPhone = doc.noAltPhone;
      _altPhoneController.text = doc.altPhone;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameController.dispose();
    _hospitalController.dispose();
    _customSpecializationController.dispose();
    _altPhoneController.dispose();
    super.dispose();
  }

  TimeOfDay _parse12HourTime(String formatted, TimeOfDay fallback) {
    final match = RegExp(r'^(\d{1,2}):(\d{2})\s*(AM|PM)$', caseSensitive: false)
        .firstMatch(formatted.trim());
    if (match == null) return fallback;
    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();
    if (period == 'PM' && hour != 12) hour += 12;
    if (period == 'AM' && hour == 12) hour = 0;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String _format12HourTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  Future<void> _pickTime({
    required String current,
    required TimeOfDay fallback,
    required void Function(String) onPicked,
  }) async {
    final initial = _parse12HourTime(current, fallback);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => onPicked(_format12HourTime(picked)));
    }
  }

  Future<void> _pickAndUploadPhoto(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 85,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() {
        _localPhotoBytes = bytes;
        _isUploadingPhoto = true;
      });

      final auth = context.read<DoctorAuthProvider>();
      final ok = await auth.uploadProfilePhoto(bytes, picked.name);

      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Profile photo uploaded successfully!'
                : (auth.errorMessage ?? 'Failed to upload profile photo.'),
          ),
          backgroundColor:
              ok ? DoctorConstants.statusNormal : DoctorConstants.statusDanger,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isUploadingPhoto = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not pick image: $e'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    }
  }

  Future<void> _pickAndUploadIdProof(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1400,
        maxHeight: 1400,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      final bytes = await picked.readAsBytes();
      if (!mounted) return;

      setState(() {
        _localIdProofBytes = bytes;
        _isUploadingIdProof = true;
      });

      final auth = context.read<DoctorAuthProvider>();
      final ok = await auth.uploadIdProof(bytes, picked.name);
      if (!mounted) return;

      setState(() => _isUploadingIdProof = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Doctor ID proof uploaded successfully!'
                : (auth.errorMessage ?? 'Failed to upload ID proof.'),
          ),
          backgroundColor:
              ok ? DoctorConstants.statusNormal : DoctorConstants.statusDanger,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isUploadingIdProof = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to pick ID proof image.'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    }
  }

  void _showIdProofSourceSheet() {
    if (_isUploadingIdProof) return;
    showModalBottomSheet(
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
              const Text(
                'Upload Doctor ID Proof',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadIdProof(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickAndUploadIdProof(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPhotoSourceSheet() {
    if (_isUploadingPhoto) return;
    showModalBottomSheet(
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'Select Profile Photo',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined,
                    color: DoctorConstants.primaryTeal),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadPhoto(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined,
                    color: DoctorConstants.primaryTeal),
                title: const Text('Take a Photo'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _pickAndUploadPhoto(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitProfile() async {
    if (!_formKey.currentState!.validate()) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
        );
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all required fields highlighted above.'),
          backgroundColor: DoctorConstants.statusWarning,
        ),
      );
      return;
    }

    if (_selectedDays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one available consultation day.'),
          backgroundColor: DoctorConstants.statusWarning,
        ),
      );
      return;
    }

    final effectiveSpecialization = _selectedSpecialization == 'Other'
        ? _customSpecializationController.text.trim()
        : _selectedSpecialization!;

    final auth = context.read<DoctorAuthProvider>();
    final hasIdProof = _localIdProofBytes != null ||
        (auth.doctor?.idProofPhoto.trim().isNotEmpty ?? false);
    if (widget.isInitialSetup && !hasIdProof) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please upload your Doctor ID Proof for admin verification.'),
          backgroundColor: DoctorConstants.statusWarning,
        ),
      );
      return;
    }

    final ok = await auth.saveProfile(
      name: _nameController.text,
      hospitalName: _hospitalController.text,
      specialization: effectiveSpecialization,
      morningFrom: _morningFrom,
      morningTo: _morningTo,
      eveningFrom: _eveningFrom,
      eveningTo: _eveningTo,
      availableDays: _selectedDays,
      altPhone: _altPhoneController.text,
      noAltPhone: _noAltPhone,
    );

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Doctor profile saved successfully!'),
          backgroundColor: DoctorConstants.statusNormal,
        ),
      );
      if (widget.isInitialSetup) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => auth.isApproved
                ? const DoctorDashboardShell()
                : const DoctorPendingApprovalScreen(),
          ),
          (_) => false,
        );
      } else {
        Navigator.of(context).pop(true);
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Failed to save profile.'),
          backgroundColor: DoctorConstants.statusDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<DoctorAuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isInitialSetup ? 'Doctor Profile Registration' : 'Edit Doctor Profile',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.isInitialSetup
                              ? 'Step 2: Complete Your Clinical Profile'
                              : 'Update Consultation Details',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Provide your practice details and consultation timings for patients.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 22),
                        Center(
                          child: Column(
                            children: [
                              GestureDetector(
                                onTap: _showPhotoSourceSheet,
                                child: Stack(
                                  alignment: Alignment.bottomRight,
                                  children: [
                                    Container(
                                      width: 96,
                                      height: 96,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: DoctorConstants.primaryTeal
                                              .withValues(alpha: 0.35),
                                          width: 2.5,
                                        ),
                                      ),
                                      child: ClipOval(
                                        child: _localPhotoBytes != null
                                            ? Image.memory(
                                                _localPhotoBytes!,
                                                width: 96,
                                                height: 96,
                                                fit: BoxFit.cover,
                                              )
                                            : (auth.doctor?.profilePhoto
                                                        .trim()
                                                        .isNotEmpty ??
                                                    false)
                                                ? DoctorAvatarWidget(
                                                    name: auth.doctor?.name ??
                                                        'Doctor',
                                                    profilePhoto: auth
                                                        .doctor!.profilePhoto,
                                                    radius: 48,
                                                  )
                                                : Container(
                                                    color: DoctorConstants
                                                        .primaryTealLight,
                                                    child: const Icon(
                                                      Icons
                                                          .person_add_alt_1_rounded,
                                                      size: 40,
                                                      color: DoctorConstants
                                                          .primaryTealDark,
                                                    ),
                                                  ),
                                      ),
                                    ),
                                    if (_isUploadingPhoto)
                                      Positioned.fill(
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Colors.black38,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Center(
                                            child: SizedBox(
                                              width: 26,
                                              height: 26,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    Container(
                                      padding: const EdgeInsets.all(7),
                                      decoration: BoxDecoration(
                                        color: DoctorConstants.primaryTeal,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .surface,
                                          width: 2,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: _isUploadingPhoto
                                    ? null
                                    : _showPhotoSourceSheet,
                                icon: const Icon(Icons.upload_rounded, size: 18),
                                label: Text(
                                  (_localPhotoBytes != null ||
                                          (auth.doctor?.profilePhoto
                                                  .trim()
                                                  .isNotEmpty ??
                                              false))
                                      ? 'Change Profile Photo'
                                      : 'Upload Profile Photo',
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Doctor ID Proof Upload Card
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: (_localIdProofBytes != null ||
                                      (auth.doctor?.idProofPhoto.trim().isNotEmpty ?? false))
                                  ? DoctorConstants.statusNormal.withValues(alpha: 0.5)
                                  : Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.badge_outlined, size: 20, color: DoctorConstants.primaryTeal),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Doctor ID Proof * (Medical Reg / ID Card)',
                                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                                    ),
                                  ),
                                  if (_localIdProofBytes != null ||
                                      (auth.doctor?.idProofPhoto.trim().isNotEmpty ?? false))
                                    const Icon(Icons.check_circle_rounded, color: DoctorConstants.statusNormal, size: 18),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (_localIdProofBytes != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.memory(
                                    _localIdProofBytes!,
                                    height: 130,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              else if (auth.doctor?.idProofPhoto.trim().isNotEmpty ?? false)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    '${DoctorApiService().baseUrl.replaceAll(RegExp(r'/+$'), '')}/${auth.doctor!.idProofPhoto.trim()}',
                                    height: 130,
                                    width: double.infinity,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _isUploadingIdProof ? null : _showIdProofSourceSheet,
                                  icon: _isUploadingIdProof
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(strokeWidth: 2),
                                        )
                                      : const Icon(Icons.upload_file_rounded, size: 18),
                                  label: Text(
                                    _isUploadingIdProof
                                        ? 'Uploading ID Proof...'
                                        : ((_localIdProofBytes != null ||
                                                (auth.doctor?.idProofPhoto.trim().isNotEmpty ?? false))
                                            ? 'Change Doctor ID Proof'
                                            : 'Upload Doctor ID Proof'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        DoctorTextField(
                          controller: _nameController,
                          label: 'Doctor Name *',
                          hint: 'e.g. Dr. Rajesh Sharma',
                          prefixIcon: Icons.person_outline_rounded,
                          validator: (val) {
                            if (val == null || val.trim().length < 2) {
                              return 'Doctor Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        DoctorTextField(
                          controller: _hospitalController,
                          label: 'Working Hospital Name *',
                          hint: 'e.g. Apollo Specialty Hospital',
                          prefixIcon: Icons.local_hospital_outlined,
                          validator: (val) {
                            if (val == null || val.trim().length < 2) {
                              return 'Working Hospital Name is required';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Working Specialization *',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                        ),
                        const SizedBox(height: 8),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedSpecialization,
                          decoration: const InputDecoration(
                            hintText: 'Select specialization',
                            prefixIcon: Icon(Icons.medical_information_outlined, size: 20),
                          ),
                          items: DoctorConstants.specializations
                              .map((spec) => DropdownMenuItem(value: spec, child: Text(spec)))
                              .toList(),
                          onChanged: (val) => setState(() {
                            _selectedSpecialization = val;
                            if (val != 'Other') {
                              _customSpecializationController.clear();
                            }
                          }),
                          validator: (val) =>
                              val == null || val.isEmpty ? 'Please select specialization' : null,
                        ),
                        if (_selectedSpecialization == 'Other') ...[
                          const SizedBox(height: 16),
                          DoctorTextField(
                            controller: _customSpecializationController,
                            label: 'Specify Specialization *',
                            hint: 'e.g. Endocrinologist, Diabetologist',
                            prefixIcon: Icons.edit_note_rounded,
                            maxLength: 100,
                            validator: (val) {
                              if (_selectedSpecialization == 'Other' &&
                                  (val == null || val.trim().length < 2)) {
                                return 'Please enter your specialization';
                              }
                              return null;
                            },
                          ),
                        ],
                        const SizedBox(height: 24),
                        Text(
                          'Consultation Timing (12-Hour AM/PM)',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        _buildTimingRow(
                          title: 'Morning Consultation',
                          fromValue: _morningFrom,
                          toValue: _morningTo,
                          onPickFrom: () => _pickTime(
                            current: _morningFrom,
                            fallback: const TimeOfDay(hour: 9, minute: 0),
                            onPicked: (v) => _morningFrom = v,
                          ),
                          onPickTo: () => _pickTime(
                            current: _morningTo,
                            fallback: const TimeOfDay(hour: 13, minute: 0),
                            onPicked: (v) => _morningTo = v,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _buildTimingRow(
                          title: 'Evening / Night Consultation',
                          fromValue: _eveningFrom,
                          toValue: _eveningTo,
                          onPickFrom: () => _pickTime(
                            current: _eveningFrom,
                            fallback: const TimeOfDay(hour: 17, minute: 0),
                            onPicked: (v) => _eveningFrom = v,
                          ),
                          onPickTo: () => _pickTime(
                            current: _eveningTo,
                            fallback: const TimeOfDay(hour: 21, minute: 0),
                            onPicked: (v) => _eveningTo = v,
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Available Days *',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  if (_selectedDays.length == DoctorConstants.weekDays.length) {
                                    _selectedDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
                                  } else {
                                    _selectedDays = List<String>.from(DoctorConstants.weekDays);
                                  }
                                });
                              },
                              child: Text(
                                _selectedDays.length == DoctorConstants.weekDays.length
                                    ? 'Mon–Sat'
                                    : 'Select All',
                              ),
                            ),
                          ],
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: DoctorConstants.weekDays.map((day) {
                            final selected = _selectedDays.contains(day);
                            return FilterChip(
                              label: Text(day),
                              selected: selected,
                              selectedColor: DoctorConstants.primaryTealLight,
                              checkmarkColor: DoctorConstants.primaryTealDark,
                              onSelected: (isSel) {
                                setState(() {
                                  if (isSel) {
                                    _selectedDays.add(day);
                                  } else {
                                    _selectedDays.remove(day);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 22),
                        DoctorTextField(
                          controller: _altPhoneController,
                          label: 'Alternative Mobile Number (Optional)',
                          hint: '10-digit alternative mobile number',
                          prefixIcon: Icons.phone_forwarded_outlined,
                          keyboardType: TextInputType.phone,
                          maxLength: 10,
                          enabled: !_noAltPhone,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          validator: (val) {
                            if (_noAltPhone) return null;
                            final digits = (val ?? '').trim();
                            if (digits.isEmpty) return null;
                            if (!RegExp(r'^[6-9]\d{9}$').hasMatch(digits)) {
                              return 'Enter a valid 10-digit alternative number';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 6),
                        CheckboxListTile(
                          value: _noAltPhone,
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: const Text(
                            "I don't have an alternative number.",
                            style: TextStyle(fontSize: 14),
                          ),
                          onChanged: (val) {
                            setState(() {
                              _noAltPhone = val ?? false;
                              if (_noAltPhone) {
                                _altPhoneController.clear();
                              }
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        if (auth.errorMessage != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: DoctorConstants.statusDanger.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.error_outline,
                                  color: DoctorConstants.statusDanger,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    auth.errorMessage!,
                                    style: const TextStyle(
                                      color: DoctorConstants.statusDanger,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],
                        DoctorPrimaryButton(
                          label: 'Submit Profile',
                          icon: Icons.check_circle_outline_rounded,
                          isLoading: auth.isLoading,
                          onPressed: _submitProfile,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimingRow({
    required String title,
    required String fromValue,
    required String toValue,
    required VoidCallback onPickFrom,
    required VoidCallback onPickTo,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _TimePickerBox(
                  label: 'From',
                  value: fromValue,
                  onTap: onPickFrom,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text('to', style: TextStyle(fontWeight: FontWeight.w500)),
              ),
              Expanded(
                child: _TimePickerBox(
                  label: 'To',
                  value: toValue,
                  onTap: onPickTo,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimePickerBox extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimePickerBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          contentPadding: const EdgeInsets.fromLTRB(10, 12, 6, 12),
          suffixIcon: const Padding(
            padding: EdgeInsets.only(right: 8),
            child: Icon(Icons.access_time_rounded, size: 17),
          ),
          suffixIconConstraints: const BoxConstraints(minWidth: 26, minHeight: 26),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            softWrap: false,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          ),
        ),
      ),
    );
  }
}
