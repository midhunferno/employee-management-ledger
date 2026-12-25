import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tenure_ledger/models/employee.dart';
import 'package:tenure_ledger/models/employee_payload.dart';
import 'package:tenure_ledger/services/employee_api_service.dart';

Map<String, dynamic> _sampleJson({
  int id = 1,
  String name = 'Tomasz Kowalski',
  String email = 'tomasz@tenureledger.example',
  String joiningDate = '2020-09-25',
  bool isActive = true,
  int tenureYears = 6,
  int tenureMonths = 3,
  bool isHighlighted = true,
}) {
  return {
    'id': id,
    'name': name,
    'email': email,
    'designation': 'Staff Backend Engineer',
    'department': 'Engineering',
    'joining_date': joiningDate,
    'is_active': isActive,
    'tenure_years': tenureYears,
    'tenure_months': tenureMonths,
    'is_highlighted': isHighlighted,
    'created_at': '2026-12-25T05:00:00.000000Z',
    'updated_at': '2026-12-25T05:00:00.000000Z',
  };
}

void main() {
  group('Employee model', () {
    test('consumes backend tenure and highlight values directly without recalculating', () {
      // Even with a recent joining_date, Flutter must trust the backend values.
      final employee = Employee.fromJson(
        _sampleJson(
          joiningDate: '2026-12-20',
          tenureYears: 5,
          tenureMonths: 0,
          isHighlighted: true,
        ),
      );

      expect(employee.tenureYears, 5);
      expect(employee.tenureMonths, 0);
      expect(employee.isHighlighted, isTrue);
      expect(employee.tenureLabel, '5y 0m');
      expect(employee.formattedJoiningDate, '20 Dec 2026');
    });

    test('rejects non-boolean flags from malformed API payloads', () {
      expect(
        () => Employee.fromJson({
          ..._sampleJson(),
          'is_active': 1,
        }),
        throwsFormatException,
      );
      expect(
        () => Employee.fromJson({
          ..._sampleJson(),
          'is_highlighted': 'true',
        }),
        throwsFormatException,
      );
    });

    test('computes initials, labels, and five-year subtitles safely', () {
      final singleWord = Employee.fromJson(
        _sampleJson(
          name: '  Cher  ',
          isActive: false,
          isHighlighted: false,
          tenureYears: 5,
          tenureMonths: 0,
        ),
      );
      expect(singleWord.initials, 'CH');
      expect(singleWord.statusLabel, 'Inactive');
      expect(
        singleWord.ledgerSubtitle(cutoffDate: '2021-12-25'),
        'Staff Backend Engineer · Inactive',
      );

      final blankName = Employee.fromJson(
        _sampleJson(
          name: '   ',
          tenureYears: 11,
          tenureMonths: 4,
          isHighlighted: true,
        ),
      );
      expect(blankName.initials, '?');
      expect(
        blankName.ledgerSubtitle(cutoffDate: '2021-12-25'),
        'Staff Backend Engineer',
      );

      final almostVeteran = Employee.fromJson(
        _sampleJson(
          isActive: true,
          isHighlighted: false,
          tenureYears: 4,
          tenureMonths: 4,
        ),
      );

      final exactFiveYears = Employee.fromJson(
        _sampleJson(
          joiningDate: '2021-12-25',
          isActive: true,
          isHighlighted: false,
          tenureYears: 5,
          tenureMonths: 0,
        ),
      );
      expect(exactFiveYears.joiningYear, '2021');
      expect(
        exactFiveYears.ledgerSubtitle(cutoffDate: '2021-12-25'),
        'Staff Backend Engineer · exactly 5 years',
      );
      expect(
        almostVeteran.ledgerSubtitle(cutoffDate: '2021-12-25'),
        'Staff Backend Engineer · 8 months to go',
      );
    });
  });

  group('EmployeePayload', () {
    test('serializes only the 6 trimmed editable fields', () {
      const payload = EmployeePayload(
        name: '  Maya Lin  ',
        email: '  maya@tenureledger.example  ',
        designation: '  Architect  ',
        department: '  Engineering  ',
        joiningDate: '2020-01-15',
        isActive: true,
      );

      final json = payload.toJson();
      expect(json.keys.toSet(), {
        'name',
        'email',
        'designation',
        'department',
        'joining_date',
        'is_active',
      });
      expect(json['name'], 'Maya Lin');
      expect(json['email'], 'maya@tenureledger.example');
    });
  });

  group('EmployeeApiService', () {
    test('fetches, creates, updates, and deletes employees cleanly', () async {
      final seenRequests = <String>[];

      final client = MockClient((request) async {
        seenRequests.add('${request.method} ${request.url}');

        if (request.method == 'GET' && request.url.path == '/api/employees') {
          return http.Response(
            jsonEncode({
              'data': [_sampleJson()],
              'meta': {'five_year_cutoff': '2021-12-25'},
            }),
            200,
          );
        }
        if (request.method == 'POST' && request.url.path == '/api/employees') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body.containsKey('is_highlighted'), isFalse);
          return http.Response(
            jsonEncode({'data': _sampleJson(id: 2, name: body['name'] as String)}),
            201,
          );
        }
        if (request.method == 'PUT' && request.url.path == '/api/employees/2') {
          return http.Response(
            jsonEncode({'data': _sampleJson(id: 2, isActive: false, isHighlighted: false)}),
            200,
          );
        }
        if (request.method == 'DELETE' && request.url.path == '/api/employees/2') {
          return http.Response('', 204);
        }
        return http.Response('Not found', 404);
      });

      final service = EmployeeApiService(
        baseUrl: 'http://127.0.0.1:8000///',
        client: client,
      );

      final list = await service.fetchEmployees();
      expect(list, hasLength(1));
      expect(list.first.tenureLabel, '6y 3m');
      expect(service.fiveYearCutoff, '2021-12-25');

      const payload = EmployeePayload(
        name: 'Maya Lin',
        email: 'maya@tenureledger.example',
        designation: 'Architect',
        department: 'Engineering',
        joiningDate: '2020-01-15',
        isActive: true,
      );

      final created = await service.createEmployee(payload);
      expect(created.id, 2);
      expect(created.name, 'Maya Lin');

      final updated = await service.updateEmployee(2, payload);
      expect(updated.isActive, isFalse);
      expect(updated.isHighlighted, isFalse);

      await service.deleteEmployee(2);

      expect(seenRequests, [
        'GET http://127.0.0.1:8000/api/employees',
        'POST http://127.0.0.1:8000/api/employees',
        'PUT http://127.0.0.1:8000/api/employees/2',
        'DELETE http://127.0.0.1:8000/api/employees/2',
      ]);
    });

    test('maps 422, 404, 500, invalid JSON, and network failures to typed exceptions', () async {
      final validationService = EmployeeApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'message': 'The email has already been taken.',
              'errors': {
                'email': ['The email has already been taken.'],
              },
            }),
            422,
          ),
        ),
      );

      const payload = EmployeePayload(
        name: 'Dup User',
        email: 'dup@tenureledger.example',
        designation: 'Engineer',
        department: 'Engineering',
        joiningDate: '2022-01-01',
        isActive: true,
      );

      await expectLater(
        validationService.createEmployee(payload),
        throwsA(
          isA<ValidationException>().having(
            (e) => e.fieldErrors['email'],
            'email error',
            'The email has already been taken.',
          ),
        ),
      );

      final notFoundService = EmployeeApiService(
        client: MockClient((_) async => http.Response('{}', 404)),
      );
      await expectLater(
        notFoundService.deleteEmployee(99),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );

      final serverErrorService = EmployeeApiService(
        client: MockClient((_) async => http.Response('error', 500)),
      );
      await expectLater(
        serverErrorService.fetchEmployees(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 500)),
      );

      final badJsonService = EmployeeApiService(
        client: MockClient((_) async => http.Response('not-json', 200)),
      );
      await expectLater(
        badJsonService.fetchEmployees(),
        throwsA(isA<ApiException>()),
      );

      final networkService = EmployeeApiService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      await expectLater(
        networkService.fetchEmployees(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('Unable to reach the server'),
          ),
        ),
      );
    });

    test('attaches Bearer token, handles login/logout, and triggers onUnauthorized on 401', () async {
      String? capturedAuthHeader;
      var unauthorizedCalled = false;

      final client = MockClient((request) async {
        capturedAuthHeader = request.headers['Authorization'];

        if (request.method == 'POST' && request.url.path == '/api/login') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['organisation_code'], 'demo-org');
          expect(body['email'], 'admin@demo.example');
          if (body['password'] == 'wrong') {
            return http.Response(
              jsonEncode({
                'message': 'Incorrect password. Please try again.',
                'errors': {
                  'password': ['Incorrect password. Please try again.'],
                },
              }),
              401,
            );
          }
          if (body['password'] == 'limit') {
            return http.Response(jsonEncode({'message': 'Too many attempts.'}), 429);
          }
          return http.Response(
            jsonEncode({
              'token': 'sanctum-token-xyz',
              'user': {'id': 1, 'name': 'Demo Admin', 'email': 'admin@demo.example'},
              'organisation': {'id': 1, 'name': 'Demo Organisation', 'code': 'demo-org'},
            }),
            200,
          );
        }

        if (request.method == 'GET' && request.url.path == '/api/employees') {
          if (capturedAuthHeader != 'Bearer sanctum-token-xyz') {
            return http.Response(jsonEncode({'message': 'Unauthenticated.'}), 401);
          }
          return http.Response(jsonEncode({'data': [_sampleJson()]}), 200);
        }

        if (request.method == 'POST' && request.url.path == '/api/logout') {
          return http.Response('', 204);
        }

        return http.Response('', 404);
      });

      final service = EmployeeApiService(client: client);
      service.onUnauthorized = () => unauthorizedCalled = true;

      await expectLater(
        service.login(
          organisationCode: '  DEMO-ORG  ',
          email: '  ADMIN@DEMO.EXAMPLE ',
          password: 'wrong',
        ),
        throwsA(
          isA<ValidationException>()
              .having((e) => e.statusCode, 'status', 401)
              .having((e) => e.message, 'msg', 'Incorrect password. Please try again.')
              .having((e) => e.fieldErrors['password'], 'field', 'Incorrect password. Please try again.'),
        ),
      );
      expect(unauthorizedCalled, isFalse);

      await expectLater(
        service.login(
          organisationCode: 'demo-org',
          email: 'admin@demo.example',
          password: 'limit',
        ),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 429)),
      );

      final session = await service.login(
        organisationCode: 'demo-org',
        email: 'admin@demo.example',
        password: 'password',
      );
      expect(session.token, 'sanctum-token-xyz');
      expect(session.organisationCode, 'demo-org');

      service.setAuthToken(session.token);
      final employees = await service.fetchEmployees();
      expect(employees, hasLength(1));
      expect(capturedAuthHeader, 'Bearer sanctum-token-xyz');

      await service.logout();

      service.setAuthToken('bad-token');
      await expectLater(
        service.fetchEmployees(),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 401)),
      );
      expect(unauthorizedCalled, isTrue);
    });
  });
}
