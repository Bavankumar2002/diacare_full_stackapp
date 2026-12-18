import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/api_service.dart';
import '../core/constants.dart';
import '../models/doctor_model.dart';

class DoctorAuthProvider extends ChangeNotifier {
  final DoctorApiService _api = DoctorApiService();

  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;
  String? _token;
  DoctorModel? _doctor;
  String? _lastDevOtp;

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  String? get token => _token;
  DoctorModel? get doctor => _doctor;
  String? get lastDevOtp => _lastDevOtp;

  bool get isAuthenticated => _token != null && _token!.isNotEmpty && _doctor != null;
  bool get isProfileComplete => _doctor?.isProfileComplete ?? false;
  bool get isApproved => _doctor?.isApproved ?? false;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  /// Restore doctor session from SharedPreferences and refresh profile if possible
  Future<void> initSession() async {
    if (_isInitialized) return;
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(DoctorConstants.keyJwtToken);
    final savedDocJson = prefs.getString(DoctorConstants.keyDoctorData);

    if (savedToken != null && savedToken.isNotEmpty && savedDocJson != null) {
      try {
        _token = savedToken;
        _api.setToken(savedToken);
        _doctor = DoctorModel.fromJson(jsonDecode(savedDocJson));
        _isInitialized = true;
        notifyListeners();

        // Refresh latest profile from backend silently
        await refreshProfile();
        return;
      } catch (_) {
        await logout();
      }
    }

    _isInitialized = true;
    notifyListeners();
  }

  /// Step 1A: Send OTP to doctor mobile number
  Future<bool> sendOtp({
    required String phone,
    String countryCode = DoctorConstants.defaultCountryCode,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    _lastDevOtp = null;

    final response = await _api.post(
      '/api/doctor/send-otp.php',
      body: {
        'country_code': countryCode,
        'phone': phone.trim(),
      },
    );

    _setLoading(false);

    if (response.success && response.data != null) {
      _lastDevOtp = response.data['dev_otp']?.toString();
      notifyListeners();
      return true;
    }

    _errorMessage = response.message;
    notifyListeners();
    return false;
  }

  /// Step 1B: Verify OTP and store JWT session
  Future<bool> verifyOtp({
    required String phone,
    required String otp,
    String countryCode = DoctorConstants.defaultCountryCode,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final response = await _api.post(
      '/api/doctor/verify-otp.php',
      body: {
        'country_code': countryCode,
        'phone': phone.trim(),
        'otp': otp.trim(),
      },
    );

    if (response.success && response.data != null) {
      final newToken = response.data['token']?.toString();
      final docMap = response.data['doctor'] as Map<String, dynamic>?;

      if (newToken != null && docMap != null) {
        _token = newToken;
        _doctor = DoctorModel.fromJson(docMap);
        _api.setToken(newToken);
        await _persistSession();
        _setLoading(false);
        return true;
      }
    }

    _errorMessage = response.message;
    _setLoading(false);
    return false;
  }

  /// Step 2 / Profile Edit: Submit Doctor Profile to backend
  Future<bool> saveProfile({
    required String name,
    required String hospitalName,
    required String specialization,
    required String morningFrom,
    required String morningTo,
    required String eveningFrom,
    required String eveningTo,
    required List<String> availableDays,
    required String altPhone,
    required bool noAltPhone,
  }) async {
    _setLoading(true);
    _errorMessage = null;

    final response = await _api.post(
      '/api/doctor/profile.php',
      body: {
        'name': name.trim(),
        'hospital_name': hospitalName.trim(),
        'specialization': specialization,
        'morning_from': morningFrom.trim(),
        'morning_to': morningTo.trim(),
        'evening_from': eveningFrom.trim(),
        'evening_to': eveningTo.trim(),
        'available_days': availableDays,
        'alt_phone': noAltPhone ? '' : altPhone.trim(),
        'no_alt_phone': noAltPhone,
      },
    );

    if (response.success && response.data != null && response.data['doctor'] != null) {
      _doctor = DoctorModel.fromJson(response.data['doctor'] as Map<String, dynamic>);
      await _persistSession();
      _setLoading(false);
      return true;
    }

    _errorMessage = response.message;
    _setLoading(false);
    return false;
  }

  /// Upload doctor profile photo
  Future<bool> uploadProfilePhoto(Uint8List bytes, String filename) async {
    _setLoading(true);
    _errorMessage = null;

    final response = await _api.post(
      '/api/doctor/upload-photo.php',
      body: {
        'photo_base64': base64Encode(bytes),
        'filename': filename,
      },
    );

    if (response.success && response.data != null && response.data['doctor'] != null) {
      _doctor = DoctorModel.fromJson(response.data['doctor'] as Map<String, dynamic>);
      await _persistSession();
      _setLoading(false);
      return true;
    }

    _errorMessage = response.message;
    _setLoading(false);
    return false;
  }

  /// Upload doctor ID proof document
  Future<bool> uploadIdProof(Uint8List bytes, String filename) async {
    _setLoading(true);
    _errorMessage = null;

    final response = await _api.post(
      '/api/doctor/upload-id-proof.php',
      body: {
        'photo_base64': base64Encode(bytes),
        'filename': filename,
      },
    );

    if (response.success && response.data != null && response.data['doctor'] != null) {
      _doctor = DoctorModel.fromJson(response.data['doctor'] as Map<String, dynamic>);
      await _persistSession();
      _setLoading(false);
      return true;
    }

    _errorMessage = response.message;
    _setLoading(false);
    return false;
  }

  /// Refresh doctor profile from backend
  Future<void> refreshProfile() async {
    if (_token == null || _token!.isEmpty) return;
    final response = await _api.get('/api/doctor/profile.php');
    if (response.success && response.data != null && response.data['doctor'] != null) {
      _doctor = DoctorModel.fromJson(response.data['doctor'] as Map<String, dynamic>);
      await _persistSession();
      notifyListeners();
    } else if (response.statusCode == 401) {
      await logout();
    }
  }

  Future<void> _persistSession() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) {
      await prefs.setString(DoctorConstants.keyJwtToken, _token!);
    }
    if (_doctor != null) {
      await prefs.setString(DoctorConstants.keyDoctorData, jsonEncode(_doctor!.toJson()));
    }
  }

  Future<void> logout() async {
    _token = null;
    _doctor = null;
    _lastDevOtp = null;
    _errorMessage = null;
    _api.setToken(null);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(DoctorConstants.keyJwtToken);
    await prefs.remove(DoctorConstants.keyDoctorData);
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
