import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth_session.dart';
import '../models/employee.dart';
import '../models/employee_payload.dart';

/// Default API base URL configured via `--dart-define=API_BASE_URL=...`.
///
/// - Chrome / Web: `http://127.0.0.1:8000` (default)
/// - Android emulator: `http://10.0.2.2:8000`
const String kDefaultApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://127.0.0.1:8000',
);

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

/// Thrown when Laravel responds with `422 Unprocessable Entity`.
class ValidationException extends ApiException {
  const ValidationException(
    super.message,
    this.fieldErrors, {
    super.statusCode = 422,
  });

  final Map<String, String> fieldErrors;
}

class EmployeeApiService {
  EmployeeApiService({
    String baseUrl = kDefaultApiBaseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _baseUrl = baseUrl.replaceAll(RegExp(r'/+$'), ''),
       _client = client ?? http.Client();

  final String _baseUrl;
  final http.Client _client;
  final Duration timeout;
  String? _fiveYearCutoff;
  String? _authToken;
  void Function()? onUnauthorized;

  String get baseUrl => _baseUrl;
  String? get fiveYearCutoff => _fiveYearCutoff;
  String? get authToken => _authToken;

  void setAuthToken(String? token) {
    _authToken = (token != null && token.isNotEmpty) ? token : null;
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Uri _employeesUri([int? id]) =>
      _uri(id == null ? '/api/employees' : '/api/employees/$id');

  Map<String, String> _headers({bool includeJsonContentType = false}) {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (includeJsonContentType) 'Content-Type': 'application/json',
      if (_authToken != null) 'Authorization': 'Bearer $_authToken',
    };
    return headers;
  }

  Future<AuthSession> login({
    required String organisationCode,
    required String email,
    required String password,
  }) async {
    final response = await _send(
      () => _client.post(
        _uri('/api/login'),
        headers: const {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'organisation_code': organisationCode.trim().toLowerCase(),
          'email': email.trim().toLowerCase(),
          'password': password,
        }),
      ),
    );

    if (response.statusCode == 401) {
      throw _parseValidationLikeError(
        response.body,
        statusCode: 401,
        fallback: 'Invalid login details.',
      );
    }

    if (response.statusCode == 429) {
      throw const ApiException(
        'Too many attempts. Please wait a moment and try again.',
        statusCode: 429,
      );
    }

    if (response.statusCode != 200) {
      throw _errorFromResponse(
        response,
        fallback: 'Unable to sign in right now. Please try again.',
        notifyUnauthorized: false,
      );
    }

    final decoded = _decodeJsonMap(response.body);
    try {
      return AuthSession.fromJson(decoded);
    } catch (_) {
      throw const ApiException('Received an invalid login response from the server.');
    }
  }

  Future<void> logout() async {
    final response = await _send(
      () => _client.post(
        _uri('/api/logout'),
        headers: _headers(),
      ),
    );

    if (response.statusCode != 204 &&
        response.statusCode != 200 &&
        response.statusCode != 401) {
      throw _errorFromResponse(
        response,
        fallback: 'Could not sign out cleanly.',
        notifyUnauthorized: false,
      );
    }
  }

  Future<List<Employee>> fetchEmployees() async {
    final response = await _send(
      () => _client.get(_employeesUri(), headers: _headers()),
    );

    if (response.statusCode != 200) {
      throw _errorFromResponse(response, fallback: 'Unable to load employees right now.');
    }

    final decoded = _decodeJsonMap(response.body);
    final meta = decoded['meta'];
    if (meta is Map && meta['five_year_cutoff'] is String) {
      _fiveYearCutoff = meta['five_year_cutoff'] as String;
    }
    final data = decoded['data'];
    if (data is! List) {
      throw const ApiException('Received an unexpected employee list format.');
    }

    try {
      return data
          .map((item) => Employee.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      throw const ApiException('Received malformed employee data from the server.');
    }
  }

  Future<Employee> createEmployee(EmployeePayload payload) async {
    final response = await _send(
      () => _client.post(
        _employeesUri(),
        headers: _headers(includeJsonContentType: true),
        body: jsonEncode(payload.toJson()),
      ),
    );

    if (response.statusCode != 201 && response.statusCode != 200) {
      throw _errorFromResponse(response, fallback: 'Could not add employee. Please try again.');
    }

    return _parseSingleEmployee(response.body);
  }

  Future<Employee> updateEmployee(int id, EmployeePayload payload) async {
    final response = await _send(
      () => _client.put(
        _employeesUri(id),
        headers: _headers(includeJsonContentType: true),
        body: jsonEncode(payload.toJson()),
      ),
    );

    if (response.statusCode != 200) {
      throw _errorFromResponse(response, fallback: 'Could not update employee. Please try again.');
    }

    return _parseSingleEmployee(response.body);
  }

  Future<void> deleteEmployee(int id) async {
    final response = await _send(
      () => _client.delete(_employeesUri(id), headers: _headers()),
    );

    if (response.statusCode != 204 && response.statusCode != 200) {
      throw _errorFromResponse(response, fallback: 'Could not delete employee. Please try again.');
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Please check your connection and try again.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach the server. Confirm the Laravel API is running and try again.',
      );
    }
  }

  Employee _parseSingleEmployee(String body) {
    final decoded = _decodeJsonMap(body);
    final data = decoded['data'];
    if (data is! Map) {
      throw const ApiException('Received an unexpected employee response format.');
    }
    try {
      return Employee.fromJson(Map<String, dynamic>.from(data));
    } catch (_) {
      throw const ApiException('Received malformed employee data from the server.');
    }
  }

  Map<String, dynamic> _decodeJsonMap(String body) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // Handled by exception below.
    }
    throw const ApiException('Received an invalid response from the server.');
  }

  ApiException _errorFromResponse(
    http.Response response, {
    required String fallback,
    bool notifyUnauthorized = true,
  }) {
    if (response.statusCode == 401) {
      if (notifyUnauthorized) {
        onUnauthorized?.call();
      }
      return const ApiException(
        'Your session expired. Please sign in again.',
        statusCode: 401,
      );
    }

    if (response.statusCode == 422) {
      return _parseValidationLikeError(
        response.body,
        statusCode: 422,
        fallback: 'Please check the entered values.',
      );
    }

    if (response.statusCode == 404) {
      return const ApiException('This employee record could not be found.', statusCode: 404);
    }

    return ApiException(fallback, statusCode: response.statusCode);
  }

  ApiException _parseValidationLikeError(
    String body, {
    required int statusCode,
    required String fallback,
  }) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        final rawErrors = decoded['errors'];
        final fieldErrors = <String, String>{};
        if (rawErrors is Map) {
          rawErrors.forEach((key, value) {
            if (value is List && value.isNotEmpty) {
              fieldErrors[key.toString()] = value.first.toString();
            }
          });
        }
        final message = decoded['message']?.toString() ?? fallback;
        if (statusCode == 422 || fieldErrors.isNotEmpty) {
          return ValidationException(message, fieldErrors, statusCode: statusCode);
        }
        return ApiException(message, statusCode: statusCode);
      }
    } catch (_) {
      // Fall through to fallback message.
    }
    return ApiException(fallback, statusCode: statusCode);
  }

  void dispose() {
    _client.close();
  }
}
