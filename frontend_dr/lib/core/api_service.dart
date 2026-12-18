import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'constants.dart';

class DoctorApiResponse {
  final bool success;
  final String message;
  final dynamic data;
  final int statusCode;

  DoctorApiResponse({
    required this.success,
    required this.message,
    this.data,
    required this.statusCode,
  });
}

class DoctorApiService {
  static final DoctorApiService _instance = DoctorApiService._internal();
  factory DoctorApiService() => _instance;
  DoctorApiService._internal();

  String _baseUrl = DoctorConstants.defaultBaseUrl;
  String? _authToken;

  String get baseUrl => _baseUrl;
  String? get token => _authToken;

  static const List<String> _candidateUrls = [
    'http://localhost/diacare_full_stack/backend',
    'http://10.0.2.2/diacare_full_stack/backend',
    'http://192.168.1.49/diacare_full_stack/backend',
  ];

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _authToken = prefs.getString(DoctorConstants.keyJwtToken);
    final customUrl = prefs.getString(DoctorConstants.keyBaseUrl);
    if (customUrl != null &&
        customUrl.trim().isNotEmpty &&
        !customUrl.contains('diacare.ct.ws')) {
      _baseUrl = customUrl.trim();
    } else {
      _baseUrl = DoctorConstants.defaultBaseUrl;
      await prefs.setString(DoctorConstants.keyBaseUrl, _baseUrl);
    }

    unawaited(_autoDetectWorkingBaseUrl());
  }

  void setToken(String? token) {
    _authToken = token;
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = url.trim();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(DoctorConstants.keyBaseUrl, _baseUrl);
  }

  Future<String?> _autoDetectWorkingBaseUrl() async {
    for (final candidate in _candidateUrls) {
      try {
        final uri = Uri.parse('$candidate/index.php');
        final response = await http
            .get(uri)
            .timeout(const Duration(milliseconds: 2500));
        if (response.statusCode == 200) {
          _baseUrl = candidate;
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(DoctorConstants.keyBaseUrl, _baseUrl);
          debugPrint('Doctor App auto-detected API base URL: $_baseUrl');
          return candidate;
        }
      } catch (_) {}
    }
    return null;
  }

  Map<String, String> _buildHeaders() {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (_authToken != null && _authToken!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_authToken';
    }
    return headers;
  }

  Uri _buildUri(String baseUrl, String endpoint, [Map<String, dynamic>? queryParams]) {
    final cleanBase = baseUrl.replaceAll(RegExp(r'/+$'), '');
    final cleanEndpoint = endpoint.replaceAll(RegExp(r'^/+'), '');
    final uri = Uri.parse('$cleanBase/$cleanEndpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(
        queryParameters: queryParams.map((k, v) => MapEntry(k, v.toString())),
      );
    }
    return uri;
  }

  Future<DoctorApiResponse> get(
    String endpoint, {
    Map<String, dynamic>? queryParams,
  }) async {
    try {
      final uri = _buildUri(_baseUrl, endpoint, queryParams);
      final response = await http
          .get(uri, headers: _buildHeaders())
          .timeout(const Duration(seconds: 8));
      return _handleResponse(response);
    } on SocketException catch (_) {
      return _retryWithFallback('GET', endpoint, queryParams: queryParams);
    } on TimeoutException catch (_) {
      return _retryWithFallback('GET', endpoint, queryParams: queryParams);
    } catch (e) {
      return DoctorApiResponse(
        success: false,
        message: 'Network error: $e',
        statusCode: 0,
      );
    }
  }

  Future<DoctorApiResponse> post(
    String endpoint, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final uri = _buildUri(_baseUrl, endpoint);
      final response = await http
          .post(
            uri,
            headers: _buildHeaders(),
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(const Duration(seconds: 8));
      return _handleResponse(response);
    } on SocketException catch (_) {
      return _retryWithFallback('POST', endpoint, body: body);
    } on TimeoutException catch (_) {
      return _retryWithFallback('POST', endpoint, body: body);
    } catch (e) {
      return DoctorApiResponse(
        success: false,
        message: 'Network error: $e',
        statusCode: 0,
      );
    }
  }

  Future<DoctorApiResponse> _retryWithFallback(
    String method,
    String endpoint, {
    Map<String, dynamic>? queryParams,
    Map<String, dynamic>? body,
  }) async {
    final workingUrl = await _autoDetectWorkingBaseUrl();
    if (workingUrl != null && workingUrl != _baseUrl) {
      _baseUrl = workingUrl;
      try {
        final uri = _buildUri(workingUrl, endpoint, queryParams);
        final response = method == 'POST'
            ? await http
                .post(
                  uri,
                  headers: _buildHeaders(),
                  body: body != null ? jsonEncode(body) : null,
                )
                .timeout(const Duration(seconds: 8))
            : await http
                .get(uri, headers: _buildHeaders())
                .timeout(const Duration(seconds: 8));
        return _handleResponse(response);
      } catch (_) {}
    }

    return DoctorApiResponse(
      success: false,
      message: 'Cannot connect to backend server at $_baseUrl. Ensure XAMPP Apache & MySQL are running.',
      statusCode: 0,
    );
  }

  DoctorApiResponse _handleResponse(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      final bool isSuccess =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded['status'] == 'success';
      return DoctorApiResponse(
        success: isSuccess,
        message: decoded['message'] ?? 'Response received',
        data: decoded['data'],
        statusCode: response.statusCode,
      );
    } catch (e) {
      return DoctorApiResponse(
        success: false,
        message: 'Server response parsing failed (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }
  }
}
