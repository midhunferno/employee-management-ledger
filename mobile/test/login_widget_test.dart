import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenure_ledger/main.dart';
import 'package:tenure_ledger/models/auth_session.dart';
import 'package:tenure_ledger/models/employee.dart';
import 'package:tenure_ledger/services/auth_storage.dart';
import 'package:tenure_ledger/services/employee_api_service.dart';

class InMemoryAuthStorage implements AuthStorage {
  InMemoryAuthStorage({this.stored});

  AuthSession? stored;
  int saveCalls = 0;
  int clearCalls = 0;

  @override
  Future<AuthSession?> read() async => stored;

  @override
  Future<void> save(AuthSession session) async {
    saveCalls += 1;
    stored = session;
  }

  @override
  Future<void> clear() async {
    clearCalls += 1;
    stored = null;
  }
}

class FakeAuthApiService extends EmployeeApiService {
  FakeAuthApiService({
    this.loginHandler,
    this.logoutHandler,
    this.fetchHandler,
  });

  Future<AuthSession> Function(String orgCode, String email, String password)?
      loginHandler;
  Future<void> Function()? logoutHandler;
  Future<List<Employee>> Function()? fetchHandler;

  int logoutCalls = 0;

  @override
  String? get fiveYearCutoff => '2021-12-25';

  @override
  Future<AuthSession> login({
    required String organisationCode,
    required String email,
    required String password,
  }) async {
    if (loginHandler != null) {
      return loginHandler!(organisationCode, email, password);
    }
    return const AuthSession(
      token: 'demo-token-123',
      organisationName: 'Demo Organisation',
      organisationCode: 'demo-org',
      userName: 'Demo Admin',
      userEmail: 'admin@demo.example',
    );
  }

  @override
  Future<void> logout() async {
    logoutCalls += 1;
    if (logoutHandler != null) {
      return logoutHandler!();
    }
  }

  @override
  Future<List<Employee>> fetchEmployees() async {
    if (fetchHandler != null) {
      return fetchHandler!();
    }
    return const [
      Employee(
        id: 1,
        name: 'Priya Nair',
        email: 'priya@demo.example',
        designation: 'Design Lead',
        department: 'Design',
        joiningDate: '2020-01-10',
        isActive: true,
        tenureYears: 6,
        tenureMonths: 11,
        isHighlighted: true,
      ),
    ];
  }
}

void main() {
  testWidgets('login screen matches layout, hides sign-up/forgot links, validates fields, and fits 360px', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeAuthApiService();
    final storage = InMemoryAuthStorage();

    await tester.pumpWidget(TenureLedgerApp(apiService: service, authStorage: storage));
    await tester.pumpAndSettle();

    expect(find.text('TENURE LEDGER'), findsOneWidget);
    expect(find.text('Sign in to your\norganisation.'), findsOneWidget);
    expect(find.text('EVERY YEAR OF SERVICE, ON RECORD'), findsOneWidget);
    expect(find.text('ORGANISATION CODE'), findsOneWidget);
    expect(find.text('WORK EMAIL'), findsOneWidget);
    expect(find.text('PASSWORD'), findsOneWidget);
    expect(find.textContaining('Sign up', findRichText: true), findsNothing);
    expect(find.textContaining('Forgot', findRichText: true), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Organisation code is required.'), findsOneWidget);
    expect(find.text('Work email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login_email_field')), 'bad-email');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address.'), findsOneWidget);
  });

  testWidgets('login shows loading state, displays invalid details error on 401, and signs in on valid credentials', (tester) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final completer = Completer<AuthSession>();
    var attempt = 0;

    final service = FakeAuthApiService(
      loginHandler: (orgCode, email, password) {
        attempt += 1;
        if (attempt == 1) {
          return completer.future;
        }
        return Future.value(
          const AuthSession(
            token: 'valid-token',
            organisationName: 'Demo Organisation',
            organisationCode: 'demo-org',
          ),
        );
      },
    );
    final storage = InMemoryAuthStorage();

    await tester.pumpWidget(TenureLedgerApp(apiService: service, authStorage: storage));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_org_code_field')), 'demo-org');
    await tester.enterText(find.byKey(const Key('login_email_field')), 'admin@demo.example');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'wrong');

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.completeError(
      const ValidationException(
        'No organisation found with this code.',
        {'organisation_code': 'No organisation found with this code.'},
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login_error_banner')), findsNothing);
    expect(find.text('No organisation found with this code.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('login_org_code_field')), 'demo-org');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'password');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(storage.saveCalls, 1);
    expect(storage.stored?.token, 'valid-token');
    expect(service.authToken, 'valid-token');
    expect(find.text('Priya Nair'), findsOneWidget);
  });

  testWidgets('saved token stays signed in on restart and logout revokes session', (tester) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeAuthApiService();
    final storage = InMemoryAuthStorage(
      stored: const AuthSession(
        token: 'persisted-token',
        organisationName: 'Demo Organisation',
        organisationCode: 'demo-org',
      ),
    );

    await tester.pumpWidget(TenureLedgerApp(apiService: service, authStorage: storage));
    await tester.pumpAndSettle();

    // Skips login directly to employee list
    expect(find.text('Priya Nair'), findsOneWidget);
    expect(service.authToken, 'persisted-token');

    // Logout calls API, clears storage, and returns to login screen
    await tester.tap(find.byKey(const Key('logout_button')));
    await tester.pumpAndSettle();

    expect(service.logoutCalls, 1);
    expect(storage.clearCalls, 1);
    expect(storage.stored, isNull);
    expect(service.authToken, isNull);
    expect(find.text('Sign in to your\norganisation.'), findsOneWidget);
  });

  testWidgets('401 from employee API clears token and returns to login screen', (tester) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    late final FakeAuthApiService service;
    service = FakeAuthApiService(
      fetchHandler: () async {
        service.onUnauthorized?.call();
        throw const ApiException('Your session expired. Please sign in again.', statusCode: 401);
      },
    );
    final storage = InMemoryAuthStorage(
      stored: const AuthSession(
        token: 'expired-token',
        organisationName: 'Demo Organisation',
        organisationCode: 'demo-org',
      ),
    );

    await tester.pumpWidget(TenureLedgerApp(apiService: service, authStorage: storage));
    await tester.pumpAndSettle();

    expect(storage.clearCalls, 1);
    expect(storage.stored, isNull);
    expect(find.text('Sign in to your\norganisation.'), findsOneWidget);
    expect(find.text('Your session expired. Please sign in again.'), findsOneWidget);
  });

  testWidgets('login still succeeds in memory if local storage throws during save', (tester) async {
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeAuthApiService();
    final failingStorage = _ThrowingSaveAuthStorage();

    await tester.pumpWidget(TenureLedgerApp(apiService: service, authStorage: failingStorage));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('login_org_code_field')), 'demo-org');
    await tester.enterText(find.byKey(const Key('login_email_field')), 'admin@demo.example');
    await tester.enterText(find.byKey(const Key('login_password_field')), 'password');
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(service.authToken, 'demo-token-123');
    expect(find.text('Priya Nair'), findsOneWidget);
  });
}

class _ThrowingSaveAuthStorage implements AuthStorage {
  @override
  Future<AuthSession?> read() async => null;

  @override
  Future<void> save(AuthSession session) async {
    throw Exception('storage unavailable');
  }

  @override
  Future<void> clear() async {}
}
