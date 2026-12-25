import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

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
    this.fieldErrors,
  ) : super(statusCode: 422);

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

  String get baseUrl => _baseUrl;
  String? get fiveYearCutoff => _fiveYearCutoff;

  Uri _employeesUri([int? id]) =>
      Uri.parse(id == null ? '$_baseUrl/api/employees' : '$_baseUrl/api/employees/$id');

  Map<String, String> get _jsonHeaders => const {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  Future<List<Employee>> fetchEmployees() async {
    final response = await _send(
      () => _client.get(_employeesUri(), headers: const {'Accept': 'application/json'}),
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
        headers: _jsonHeaders,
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
        headers: _jsonHeaders,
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
      () => _client.delete(_employeesUri(id), headers: const {'Accept': 'application/json'}),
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

  ApiException _errorFromResponse(http.Response response, {required String fallback}) {
    if (response.statusCode == 422) {
      try {
        final decoded = jsonDecode(response.body);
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
          final message = decoded['message']?.toString() ?? 'Please fix the highlighted fields.';
          return ValidationException(message, fieldErrors);
        }
      } catch (_) {
        // Fall through to generic validation message.
      }
      return const ValidationException('Please check the entered values.', {});
    }

    if (response.statusCode == 404) {
      return const ApiException('This employee record could not be found.', statusCode: 404);
    }

    return ApiException(fallback, statusCode: response.statusCode);
  }

  void dispose() {
    _client.close();
  }
}
