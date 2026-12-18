class DoctorModel {
  final int id;
  final String countryCode;
  final String phone;
  final String name;
  final String hospitalName;
  final String specialization;
  final String morningFrom;
  final String morningTo;
  final String eveningFrom;
  final String eveningTo;
  final List<String> availableDays;
  final String altPhone;
  final bool noAltPhone;
  final String profilePhoto;
  final String idProofPhoto;
  final String approvalStatus;
  final String rejectionReason;
  final bool isProfileComplete;

  DoctorModel({
    required this.id,
    required this.countryCode,
    required this.phone,
    required this.name,
    required this.hospitalName,
    required this.specialization,
    required this.morningFrom,
    required this.morningTo,
    required this.eveningFrom,
    required this.eveningTo,
    required this.availableDays,
    required this.altPhone,
    required this.noAltPhone,
    this.profilePhoto = '',
    this.idProofPhoto = '',
    this.approvalStatus = 'pending',
    this.rejectionReason = '',
    required this.isProfileComplete,
  });

  factory DoctorModel.fromJson(Map<String, dynamic> json) {
    final daysRaw = json['available_days'];
    List<String> daysList = [];
    if (daysRaw is List) {
      daysList = daysRaw.map((e) => e.toString()).toList();
    } else if (daysRaw is String && daysRaw.trim().isNotEmpty) {
      daysList = daysRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    return DoctorModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      countryCode: json['country_code']?.toString() ?? '+91',
      phone: json['phone']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      hospitalName: json['hospital_name']?.toString() ?? '',
      specialization: json['specialization']?.toString() ?? '',
      morningFrom: json['morning_from']?.toString() ?? '',
      morningTo: json['morning_to']?.toString() ?? '',
      eveningFrom: json['evening_from']?.toString() ?? '',
      eveningTo: json['evening_to']?.toString() ?? '',
      availableDays: daysList,
      altPhone: json['alt_phone']?.toString() ?? '',
      noAltPhone: json['no_alt_phone'] == true || json['no_alt_phone'] == 1,
      profilePhoto: json['profile_photo']?.toString() ?? '',
      idProofPhoto: json['id_proof_photo']?.toString() ?? '',
      approvalStatus: (json['approval_status']?.toString().trim().isNotEmpty == true)
          ? json['approval_status'].toString().trim()
          : 'pending',
      rejectionReason: json['rejection_reason']?.toString() ?? '',
      isProfileComplete: json['is_profile_complete'] == true || json['is_profile_complete'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'country_code': countryCode,
        'phone': phone,
        'name': name,
        'hospital_name': hospitalName,
        'specialization': specialization,
        'morning_from': morningFrom,
        'morning_to': morningTo,
        'evening_from': eveningFrom,
        'evening_to': eveningTo,
        'available_days': availableDays,
        'alt_phone': altPhone,
        'no_alt_phone': noAltPhone,
        'profile_photo': profilePhoto,
        'id_proof_photo': idProofPhoto,
        'approval_status': approvalStatus,
        'rejection_reason': rejectionReason,
        'is_profile_complete': isProfileComplete,
      };

  String get formattedMorning =>
      (morningFrom.isNotEmpty && morningTo.isNotEmpty)
          ? '$morningFrom – $morningTo'
          : 'Not scheduled';

  String get formattedEvening =>
      (eveningFrom.isNotEmpty && eveningTo.isNotEmpty)
          ? '$eveningFrom – $eveningTo'
          : 'Not scheduled';

  String get formattedContact => '$countryCode $phone';

  String get formattedAltContact =>
      noAltPhone || altPhone.isEmpty ? 'Not provided' : '$countryCode $altPhone';

  bool get isApproved => approvalStatus == 'approved';
}
