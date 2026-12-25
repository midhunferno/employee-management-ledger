import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenure_ledger/main.dart';
import 'package:tenure_ledger/models/auth_session.dart';
import 'package:tenure_ledger/models/employee.dart';
import 'package:tenure_ledger/models/employee_payload.dart';
import 'package:tenure_ledger/services/auth_storage.dart';
import 'package:tenure_ledger/services/employee_api_service.dart';
import 'package:tenure_ledger/theme/ledger_theme.dart';
import 'package:tenure_ledger/widgets/employee_card.dart';

class _TestAuthStorage implements AuthStorage {
  AuthSession? _session = const AuthSession(
    token: 'test-token',
    organisationName: 'Demo Organisation',
    organisationCode: 'demo-org',
  );

  @override
  Future<AuthSession?> read() async => _session;

  @override
  Future<void> save(AuthSession session) async => _session = session;

  @override
  Future<void> clear() async => _session = null;
}

Widget _buildAuthedApp(EmployeeApiService service) => TenureLedgerApp(
  apiService: service,
  authStorage: _TestAuthStorage(),
);

class FakeEmployeeApiService extends EmployeeApiService {
  FakeEmployeeApiService({
    List<Employee>? initialEmployees,
    this.cutoff = '2021-12-25',
    this.fetchHandler,
    this.createHandler,
    this.updateHandler,
    this.deleteHandler,
  }) : _store = List<Employee>.of(initialEmployees ?? const []);

  final List<Employee> _store;
  final String? cutoff;
  Future<List<Employee>> Function()? fetchHandler;
  Future<Employee> Function(EmployeePayload payload)? createHandler;
  Future<Employee> Function(int id, EmployeePayload payload)? updateHandler;
  Future<void> Function(int id)? deleteHandler;

  int fetchCalls = 0;

  @override
  String? get fiveYearCutoff => cutoff;

  @override
  Future<List<Employee>> fetchEmployees() async {
    fetchCalls += 1;
    if (fetchHandler != null) {
      return fetchHandler!();
    }
    return List<Employee>.of(_store);
  }

  @override
  Future<Employee> createEmployee(EmployeePayload payload) async {
    if (createHandler != null) {
      return createHandler!(payload);
    }
    final created = Employee(
      id: 100 + _store.length,
      name: payload.name.trim(),
      email: payload.email.trim().toLowerCase(),
      designation: payload.designation.trim(),
      department: payload.department.trim(),
      joiningDate: payload.joiningDate.trim(),
      isActive: payload.isActive,
      tenureYears: 6,
      tenureMonths: 1,
      isHighlighted: payload.isActive,
    );
    _store.add(created);
    return created;
  }

  @override
  Future<Employee> updateEmployee(int id, EmployeePayload payload) async {
    if (updateHandler != null) {
      return updateHandler!(id, payload);
    }
    final updated = Employee(
      id: id,
      name: payload.name.trim(),
      email: payload.email.trim().toLowerCase(),
      designation: payload.designation.trim(),
      department: payload.department.trim(),
      joiningDate: payload.joiningDate.trim(),
      isActive: payload.isActive,
      tenureYears: 5,
      tenureMonths: 0,
      isHighlighted: payload.isActive,
    );
    final idx = _store.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _store[idx] = updated;
    }
    return updated;
  }

  @override
  Future<void> deleteEmployee(int id) async {
    if (deleteHandler != null) {
      return deleteHandler!(id);
    }
    _store.removeWhere((e) => e.id == id);
  }
}

List<Employee> _sampleEmployees() => const [
  Employee(
    id: 1,
    name: 'Tomasz Kowalski',
    email: 'tomasz@tenureledger.example',
    designation: 'Staff Backend Engineer',
    department: 'Engineering',
    joiningDate: '2020-09-25',
    isActive: true,
    tenureYears: 6,
    tenureMonths: 3,
    isHighlighted: true,
  ),
  Employee(
    id: 2,
    name: 'David Okafor',
    email: 'david@tenureledger.example',
    designation: 'Principal Architect',
    department: 'Engineering',
    joiningDate: '2017-12-25',
    isActive: false,
    tenureYears: 9,
    tenureMonths: 0,
    isHighlighted: false,
  ),
  Employee(
    id: 3,
    name: 'Daniel Cho',
    email: 'daniel@tenureledger.example',
    designation: 'Senior Product Manager',
    department: 'Product',
    joiningDate: '2021-12-25',
    isActive: true,
    tenureYears: 5,
    tenureMonths: 0,
    isHighlighted: false,
  ),
  Employee(
    id: 4,
    name: 'Rohan Mehta',
    email: 'rohan@tenureledger.example',
    designation: 'Developer',
    department: 'Engineering',
    joiningDate: '2022-08-25',
    isActive: true,
    tenureYears: 4,
    tenureMonths: 4,
    isHighlighted: false,
  ),
];

Color? _rowBackgroundFor(WidgetTester tester, int employeeId) {
  final rowFinder = find.byKey(ValueKey('employee_card_$employeeId'));
  final materialFinder = find.descendant(
    of: rowFinder,
    matching: find.byType(Material),
  );
  return tester.widget<Material>(materialFinder.first).color;
}

void main() {
  testWidgets('five-year line sorts oldest first, places >5y above divider, and fills green only when is_highlighted is true', (tester) async {
    tester.view.physicalSize = const Size(420, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(
      initialEmployees: _sampleEmployees(),
      cutoff: '2021-12-25',
    );
    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    // Headline and tab counts calculated strictly from data
    expect(find.byKey(const Key('kpi_veterans')), findsOneWidget);
    expect(find.textContaining('1 of 4', findRichText: true), findsOneWidget);
    expect(find.text('ALL 4'), findsOneWidget);
    expect(find.text('VETERANS 1'), findsOneWidget);
    expect(find.text('ACTIVE 3'), findsOneWidget);
    expect(find.text('INACTIVE 1'), findsOneWidget);

    // Divider shows cutoff date (today - 5 years)
    expect(find.byKey(const Key('five_year_divider')), findsOneWidget);
    expect(find.text('MORE THAN 5 YEARS'), findsOneWidget);
    expect(find.text('25 DEC 2021'), findsOneWidget);

    // Oldest-first order: David (2017) -> Tomasz (2020) -> [divider] -> Daniel (2021) -> Rohan (2022)
    final orderedIds = tester
        .widgetList<EmployeeCard>(find.byType(EmployeeCard))
        .map((card) => card.employee.id)
        .toList();
    expect(orderedIds, [2, 1, 3, 4]);

    final dividerTop = tester.getRect(find.byKey(const Key('five_year_divider'))).top;
    expect(tester.getRect(find.byKey(const ValueKey('employee_card_2'))).bottom, lessThanOrEqualTo(dividerTop));
    expect(tester.getRect(find.byKey(const ValueKey('employee_card_1'))).bottom, lessThanOrEqualTo(dividerTop));
    expect(tester.getRect(find.byKey(const ValueKey('employee_card_3'))).top, greaterThanOrEqualTo(dividerTop));
    expect(tester.getRect(find.byKey(const ValueKey('employee_card_4'))).top, greaterThanOrEqualTo(dividerTop));

    // Initials avatar replaces joining year column on each row
    expect(find.byKey(const Key('employee_avatar_1')), findsOneWidget);
    expect(find.text('TK'), findsOneWidget);
    expect(find.text('DO'), findsOneWidget);
    expect(find.text('2020'), findsNothing);

    // Only is_highlighted == true (Tomasz, id: 1) fills green
    expect(_rowBackgroundFor(tester, 1), LedgerColors.veteranFill);
    expect(_rowBackgroundFor(tester, 2), LedgerColors.surface);
    expect(_rowBackgroundFor(tester, 3), LedgerColors.surface);
    expect(_rowBackgroundFor(tester, 4), LedgerColors.surface);

    // Highlighted Active/Inactive badge renders on every row
    expect(find.byKey(const Key('employee_status_1')), findsOneWidget);
    expect(find.byKey(const Key('employee_status_2')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('employee_status_1')), matching: find.text('Active')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('employee_status_2')), matching: find.text('Inactive')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('employee_status_3')), matching: find.text('Active')), findsOneWidget);

    // Monospace status subtitles match reference
    expect(find.text('Principal Architect'), findsOneWidget);
    expect(find.text('Senior Product Manager · exactly 5 years'), findsOneWidget);
    expect(find.text('Developer · 8 months to go'), findsOneWidget);
  });

  testWidgets('tapping a row opens the details bottom sheet with full info and actions', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('employee_card_1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sheet_veteran_badge_1')), findsOneWidget);
    expect(find.text('5+ Year Veteran'), findsOneWidget);
    expect(find.text('with the organisation'), findsOneWidget);
    expect(find.text('tomasz@tenureledger.example'), findsOneWidget);
    expect(find.text('25 Sep 2020'), findsOneWidget);
    expect(find.byKey(const Key('sheet_edit_employee_1')), findsOneWidget);
    expect(find.byKey(const Key('sheet_delete_employee_1')), findsOneWidget);
  });

  testWidgets('search and filter tabs work and keep headline counts reflecting full dataset', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter_chip_veterans')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('Tomasz Kowalski'), findsOneWidget);
    expect(find.textContaining('1 of 4', findRichText: true), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_chip_inactive')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('David Okafor'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_chip_active')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search_field')), '  daniel  ');
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('Daniel Cho'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('search_field')), 'zzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching employees'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clear_filters_button')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsNWidgets(4));
  });

  testWidgets('add employee flow validates input, shows server 422 errors, and inserts sorted oldest first', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var attempt = 0;
    final service = FakeEmployeeApiService(
      initialEmployees: _sampleEmployees(),
      createHandler: (payload) async {
        attempt += 1;
        if (attempt == 1) {
          throw const ValidationException(
            'Duplicate email',
            {'email': 'The email has already been taken.'},
          );
        }
        return Employee(
          id: 99,
          name: payload.name.trim(),
          email: payload.email.trim(),
          designation: payload.designation.trim(),
          department: payload.department.trim(),
          joiningDate: payload.joiningDate.trim(),
          isActive: payload.isActive,
          tenureYears: 11,
          tenureMonths: 4,
          isHighlighted: true,
        );
      },
    );

    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_employee_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Name is required.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form_name_field')), 'Maya Lin');
    await tester.enterText(find.byKey(const Key('form_email_field')), 'taken@tenureledger.example');
    await tester.enterText(find.byKey(const Key('form_designation_field')), 'VP Engineering');
    await tester.enterText(find.byKey(const Key('form_department_field')), 'Engineering');
    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '2015-08-25');

    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('The email has already been taken.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form_email_field')), 'maya@tenureledger.example');
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();

    // Oldest joining date (2015-08-25) sorts first and fills green
    expect(tester.widgetList<EmployeeCard>(find.byType(EmployeeCard)).first.employee.id, 99);
    expect(_rowBackgroundFor(tester, 99), LedgerColors.veteranFill);
    expect(find.textContaining('2 of 5', findRichText: true), findsOneWidget);
  });

  testWidgets('edit employee flow via details sheet updates row color and position', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(
      initialEmployees: _sampleEmployees(),
      cutoff: '2021-12-25',
      updateHandler: (id, payload) async {
        expect(id, 3);
        return Employee(
          id: 3,
          name: payload.name.trim(),
          email: payload.email.trim(),
          designation: payload.designation.trim(),
          department: payload.department.trim(),
          joiningDate: payload.joiningDate.trim(),
          isActive: payload.isActive,
          tenureYears: 5,
          tenureMonths: 0,
          isHighlighted: true,
        );
      },
    );

    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    expect(_rowBackgroundFor(tester, 3), LedgerColors.surface);

    await tester.tap(find.byKey(const ValueKey('employee_card_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_edit_employee_3')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Daniel Cho'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '2021-12-24');
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();

    expect(_rowBackgroundFor(tester, 3), LedgerColors.veteranFill);
    final dividerTop = tester.getRect(find.byKey(const Key('five_year_divider'))).top;
    expect(tester.getRect(find.byKey(const ValueKey('employee_card_3'))).bottom, lessThanOrEqualTo(dividerTop));
    expect(find.textContaining('2 of 4', findRichText: true), findsOneWidget);
  });

  testWidgets('delete employee flow via details sheet supports cancel and confirm', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('employee_card_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_delete_employee_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel_delete_button')));
    await tester.pumpAndSettle();
    expect(find.text('David Okafor'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('employee_card_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_delete_employee_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_button')));
    await tester.pumpAndSettle();

    expect(find.text('David Okafor'), findsNothing);
    expect(find.textContaining('1 of 3', findRichText: true), findsOneWidget);
  });

  testWidgets('renders loading, error with working retry, and empty states', (tester) async {
    final completer = Completer<List<Employee>>();
    var phase = 0;

    final service = FakeEmployeeApiService(
      fetchHandler: () {
        if (phase == 0) {
          phase = 1;
          return completer.future;
        }
        return Future<List<Employee>>.value(const []);
      },
    );

    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pump();

    expect(find.text('Loading employees...'), findsOneWidget);

    completer.completeError(const ApiException('Server is offline.'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the ledger'), findsOneWidget);
    expect(find.text('Server is offline.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('retry_button')));
    await tester.pumpAndSettle();
    expect(service.fetchCalls, 2);
    expect(find.text('No employees yet'), findsOneWidget);
  });

  testWidgets('scrolls cleanly at 360px phone width with no overflow', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manyEmployees = List<Employee>.generate(10, (index) {
      final id = index + 1;
      final year = 2015 + index;
      return Employee(
        id: id,
        name: id == 1
            ? 'Alexandria Bartholomeo-Fernandez'
            : 'Employee Number $id',
        email: 'employee$id@very-long-company-domain.example',
        designation: 'Principal Distributed Systems Architect',
        department: 'Platform Engineering',
        joiningDate: '$year-06-15',
        isActive: id != 2,
        tenureYears: 2026 - year,
        tenureMonths: 6,
        isHighlighted: year < 2021 && id != 2,
      );
    });

    final service = FakeEmployeeApiService(
      initialEmployees: manyEmployees,
      cutoff: '2021-12-25',
    );

    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('TENURE LEDGER'), findsOneWidget);
    expect(find.byKey(const Key('five_year_divider')), findsOneWidget);

    await tester.drag(find.byKey(const Key('employee_scroll_view')), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('form auto-capitalizes text fields, enforces all required fields, strong email, and duplicate check', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    var createCalls = 0;
    final service = FakeEmployeeApiService(
      initialEmployees: _sampleEmployees(),
      createHandler: (payload) async {
        createCalls += 1;
        return Employee(
          id: 50,
          name: payload.name,
          email: payload.email.toLowerCase(),
          designation: payload.designation,
          department: payload.department,
          joiningDate: payload.joiningDate,
          isActive: payload.isActive,
          tenureYears: 0,
          tenureMonths: 0,
          isHighlighted: false,
        );
      },
    );

    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_employee_button')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('form_name_field')), 'midhun al-mansoor');
    await tester.enterText(find.byKey(const Key('form_email_field')), 'midhunferno19@gmail.com');
    await tester.enterText(find.byKey(const Key('form_designation_field')), 'VP testing');
    await tester.enterText(find.byKey(const Key('form_department_field')), 'testing qa');
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextFormField>(find.byKey(const Key('form_name_field'))).controller!.text,
      'Midhun Al-Mansoor',
    );
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('form_email_field'))).controller!.text,
      'midhunferno19@gmail.com',
    );
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('form_designation_field'))).controller!.text,
      'VP Testing',
    );
    expect(
      tester.widget<TextFormField>(find.byKey(const Key('form_department_field'))).controller!.text,
      'Testing Qa',
    );

    await tester.enterText(find.byKey(const Key('form_name_field')), '');
    await tester.enterText(find.byKey(const Key('form_email_field')), '');
    await tester.enterText(find.byKey(const Key('form_designation_field')), '');
    await tester.enterText(find.byKey(const Key('form_department_field')), '');
    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '');
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Name is required.'), findsOneWidget);
    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Designation is required.'), findsOneWidget);
    expect(find.text('Department is required.'), findsOneWidget);
    expect(find.text('Joining date is required.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form_name_field')), 'midhun');
    await tester.enterText(find.byKey(const Key('form_designation_field')), 'testing');
    await tester.enterText(find.byKey(const Key('form_department_field')), 'testing');
    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '2026-12-25');

    for (final badEmail in [
      'a@b.c',
      'test@localhost',
      'test..1@gmail.com',
      '.test@gmail.com',
      'test@gmail-.com',
      'test@gmail.123',
    ]) {
      await tester.enterText(find.byKey(const Key('form_email_field')), badEmail);
      await tester.tap(find.byKey(const Key('form_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid email address.'), findsOneWidget, reason: 'Failed for $badEmail');
    }

    await tester.enterText(
      find.byKey(const Key('form_email_field')),
      'TOMASZ@tenureledger.example',
    );
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('This email address is already registered.'), findsOneWidget);
    expect(createCalls, 0);

    await tester.enterText(
      find.byKey(const Key('form_email_field')),
      'midhunferno19@gmail.com',
    );
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(createCalls, 1);
    expect(find.text('Midhun'), findsOneWidget);
  });

  testWidgets('role and joining date range filters narrow rows and clear cleanly', (tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(_buildAuthedApp(service));
    await tester.pumpAndSettle();

    // Open filter sheet and select a specific role
    await tester.tap(find.byKey(const Key('open_filters_button')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter_role_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Principal Architect').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('filter_apply_button')));
    await tester.pumpAndSettle();

    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('David Okafor'), findsOneWidget);
    expect(find.byKey(const Key('active_role_filter_tag')), findsOneWidget);
    expect(find.text('FILTER 1'), findsOneWidget);
    // Headline counts still reflect full dataset
    expect(find.textContaining('1 of 4', findRichText: true), findsOneWidget);

    // Clear role tag directly
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('active_role_filter_tag')),
        matching: find.byIcon(Icons.close),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsNWidgets(4));

    // Verify joining date range filter directly through controller logic
    await tester.tap(find.byKey(const Key('open_filters_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_from_date_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filter_apply_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('active_from_date_tag')), findsOneWidget);
    expect(find.text('FILTER 1'), findsOneWidget);
    expect(find.text('No matching employees'), findsOneWidget);

    // Clear filters from filtered-empty state restores all rows
    await tester.tap(find.byKey(const Key('clear_filters_button')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsNWidgets(4));
    expect(find.text('FILTER'), findsOneWidget);
  });
}
