class DoctorConsultationModel {
  final int id;
  final String countryCode;
  final String phone;
  final String name;
  final String hospitalName;
  final String city;
  final String pincode;
  final String specialization;
  final String morningFrom;
  final String morningTo;
  final String eveningFrom;
  final String eveningTo;
  final List<String> availableDays;
  final String altPhone;
  final bool noAltPhone;
  final String profilePhoto;

  DoctorConsultationModel({
    required this.id,
    required this.countryCode,
    required this.phone,
    required this.name,
    required this.hospitalName,
    this.city = '',
    this.pincode = '',
    required this.specialization,
    required this.morningFrom,
    required this.morningTo,
    required this.eveningFrom,
    required this.eveningTo,
    required this.availableDays,
    required this.altPhone,
    required this.noAltPhone,
    this.profilePhoto = '',
  });

  factory DoctorConsultationModel.fromJson(Map<String, dynamic> json) {
    final daysRaw = json['available_days'];
    List<String> days = [];
    if (daysRaw is List) {
      days = daysRaw.map((e) => e.toString()).toList();
    } else if (daysRaw is String && daysRaw.trim().isNotEmpty) {
      days = daysRaw.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    }

    return DoctorConsultationModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      countryCode: json['country_code']?.toString() ?? '+91',
      phone: json['phone']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      hospitalName: json['hospital_name']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      pincode: json['pincode']?.toString() ?? '',
      specialization: json['specialization']?.toString() ?? '',
      morningFrom: json['morning_from']?.toString() ?? '',
      morningTo: json['morning_to']?.toString() ?? '',
      eveningFrom: json['evening_from']?.toString() ?? '',
      eveningTo: json['evening_to']?.toString() ?? '',
      availableDays: days,
      altPhone: json['alt_phone']?.toString() ?? '',
      noAltPhone: json['no_alt_phone'] == true || json['no_alt_phone'] == 1,
      profilePhoto: json['profile_photo']?.toString() ?? '',
    );
  }

  String get formattedMorning =>
      (morningFrom.isNotEmpty && morningTo.isNotEmpty)
          ? '$morningFrom – $morningTo'
          : 'Not scheduled';

  String get formattedEvening =>
      (eveningFrom.isNotEmpty && eveningTo.isNotEmpty)
          ? '$eveningFrom – $eveningTo'
          : 'Not scheduled';

  String get formattedContact => '$countryCode $phone';
}
