import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class DoctorConstants {
  static const String appName = 'DiaCare Doctor';
  static const String appVersion = '1.0.0';
  static const String appTagline = 'Clinical Care. Seamless Consultations.';
  static const String defaultCountryCode = '+91';

  // Local XAMPP Backend URLs (completely independent session keys)
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost/diacare_full_stack/backend';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/diacare_full_stack/backend';
    }
    return 'http://localhost/diacare_full_stack/backend';
  }

  // Separate SharedPreferences keys for Doctor App
  static const String keyJwtToken = 'diacare_doctor_jwt_token';
  static const String keyDoctorData = 'diacare_doctor_profile_data';
  static const String keyDarkMode = 'diacare_doctor_dark_mode';
  static const String keyBaseUrl = 'diacare_doctor_base_url';

  // Professional Healthcare Palette (consistent with DiaCare)
  static const Color primaryTeal = Color(0xFF0FA3B1);
  static const Color primaryTealDark = Color(0xFF0C828E);
  static const Color primaryTealLight = Color(0xFFE2F6F8);
  static const Color primaryNavy = Color(0xFF1E293B);
  static const Color accentBlue = Color(0xFF0284C7);

  static const Color statusNormal = Color(0xFF10B981);
  static const Color statusWarning = Color(0xFFF59E0B);
  static const Color statusDanger = Color(0xFFEF4444);

  static const Color bgLight = Color(0xFFF8FAFC);
  static const Color surfaceLight = Colors.white;
  static const Color bgDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);

  static const double cardRadius = 16.0;
  static const double buttonRadius = 14.0;

  static const List<String> specializations = [
    'General Physician',
    'Cardiologist',
    'Dermatologist',
    'Neurologist',
    'Orthopedic',
    'Pediatrician',
    'Gynecologist',
    'Dentist',
    'Psychiatrist',
    'Ophthalmologist',
    'ENT Specialist',
    'Other',
  ];

  static const List<String> weekDays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];
}
