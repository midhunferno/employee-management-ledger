import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tenure_ledger/main.dart';
import 'package:tenure_ledger/models/employee.dart';
import 'package:tenure_ledger/models/employee_payload.dart';
import 'package:tenure_ledger/services/employee_api_service.dart';
import 'package:tenure_ledger/theme/ledger_theme.dart';
import 'package:tenure_ledger/widgets/employee_card.dart';

class FakeEmployeeApiService extends EmployeeApiService {
  FakeEmployeeApiService({
    List<Employee>? initialEmployees,
    this.fetchHandler,
    this.createHandler,
    this.updateHandler,
    this.deleteHandler,
  }) : _store = List<Employee>.of(initialEmployees ?? const []);

  final List<Employee> _store;
  Future<List<Employee>> Function()? fetchHandler;
  Future<Employee> Function(EmployeePayload payload)? createHandler;
  Future<Employee> Function(int id, EmployeePayload payload)? updateHandler;
  Future<void> Function(int id)? deleteHandler;

  int fetchCalls = 0;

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
];

BoxDecoration _cardDecorationFor(WidgetTester tester, int employeeId) {
  final cardFinder = find.byKey(ValueKey('employee_card_$employeeId'));
  final boxFinder = find.descendant(
    of: cardFinder,
    matching: find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).borderRadius ==
              BorderRadius.circular(20),
    ),
  );
  final decoratedBox = tester.widget<DecoratedBox>(boxFinder.first);
  return decoratedBox.decoration as BoxDecoration;
}

void main() {
  testWidgets('highlighted card uses green style and Veteran badge while others do not, and header ring calculates counts from data', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    // Highlighted veteran card (id: 1)
    final veteranDecoration = _cardDecorationFor(tester, 1);
    expect(veteranDecoration.color, LedgerColors.veteranSurface);
    final veteranBorder = veteranDecoration.border! as Border;
    expect(veteranBorder.top.color, LedgerColors.veteranAccent);
    expect(veteranBorder.top.width, 1.5);
    expect(find.byKey(const Key('veteran_badge_1')), findsOneWidget);
    expect(find.text('Veteran'), findsOneWidget);
    expect(find.text('6y 3m'), findsOneWidget);

    // Inactive long-tenured card (id: 2) — muted, NO green, NO badge
    final inactiveDecoration = _cardDecorationFor(tester, 2);
    expect(inactiveDecoration.color, LedgerColors.inactiveSurface);
    expect(find.byKey(const Key('veteran_badge_2')), findsNothing);
    expect(find.text('Inactive'), findsOneWidget);

    // Active exactly 5y card (id: 3) — cream-white, neutral border, NO green, NO badge
    final activeDecoration = _cardDecorationFor(tester, 3);
    expect(activeDecoration.color, LedgerColors.cardSurface);
    final activeBorder = activeDecoration.border! as Border;
    expect(activeBorder.top.color, LedgerColors.cardBorder);
    expect(find.byKey(const Key('veteran_badge_3')), findsNothing);

    // Header KPIs & percentage ring calculated strictly from data (1 of 3 = 33%)
    expect(find.byKey(const Key('kpi_veterans')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('kpi_veterans'))).data, '1');
    expect(tester.widget<Text>(find.byKey(const Key('kpi_veteran_percent'))).data, '33%');
    expect(find.text('of 3'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('kpi_total')), matching: find.text('3')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const Key('kpi_active')), matching: find.text('2')), findsOneWidget);

    // Chip labels show live counts
    expect(find.text('All 3'), findsOneWidget);
    expect(find.text('Veterans 1'), findsOneWidget);
    expect(find.text('Active 2'), findsOneWidget);
    expect(find.text('Inactive 1'), findsOneWidget);
  });

  testWidgets('tapping a card opens the details bottom sheet with full info and actions', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(TenureLedgerApp(apiService: service));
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

  testWidgets('search and filter chips work and keep header counts reflecting full dataset', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    // Veterans chip
    await tester.tap(find.byKey(const Key('filter_chip_veterans')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('Tomasz Kowalski'), findsOneWidget);
    // Header total still reflects full dataset (3)
    expect(find.descendant(of: find.byKey(const Key('kpi_total')), matching: find.text('3')), findsOneWidget);

    // Inactive chip
    await tester.tap(find.byKey(const Key('filter_chip_inactive')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('David Okafor'), findsOneWidget);

    // Active chip + trimmed case-insensitive search
    await tester.tap(find.byKey(const Key('filter_chip_active')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('search_field')), '  daniel  ');
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsOneWidget);
    expect(find.text('Daniel Cho'), findsOneWidget);

    // Non-matching search -> filtered-empty view + Clear filters restores all 3
    await tester.enterText(find.byKey(const Key('search_field')), 'zzzzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching employees'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clear_filters_button')));
    await tester.pumpAndSettle();
    expect(find.byType(EmployeeCard), findsNWidgets(3));
  });

  testWidgets('add employee flow validates input, shows server 422 errors, and inserts latest first', (tester) async {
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
          tenureYears: 7,
          tenureMonths: 2,
          isHighlighted: true,
        );
      },
    );

    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_employee_button')));
    await tester.pumpAndSettle();

    // Empty submit triggers client validation
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('Name is required.'), findsOneWidget);

    // Fill valid fields — first submit returns 422 from server
    await tester.enterText(find.byKey(const Key('form_name_field')), 'Maya Lin');
    await tester.enterText(find.byKey(const Key('form_email_field')), 'taken@tenureledger.example');
    await tester.enterText(find.byKey(const Key('form_designation_field')), 'Staff Designer');
    await tester.enterText(find.byKey(const Key('form_department_field')), 'Design');
    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '2019-10-25');

    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();
    expect(find.text('The email has already been taken.'), findsOneWidget);

    // Fix email and submit again -> dialog closes, card appears first, KPIs & % ring update (2/4 = 50%)
    await tester.enterText(find.byKey(const Key('form_email_field')), 'maya@tenureledger.example');
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();

    expect(find.text('Maya Lin'), findsOneWidget);
    expect(tester.widgetList<EmployeeCard>(find.byType(EmployeeCard)).first.employee.id, 99);
    expect(find.byKey(const Key('veteran_badge_99')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('kpi_veterans'))).data, '2');
    expect(tester.widget<Text>(find.byKey(const Key('kpi_veteran_percent'))).data, '50%');
    expect(find.descendant(of: find.byKey(const Key('kpi_total')), matching: find.text('4')), findsOneWidget);
  });

  testWidgets('edit employee flow via details sheet updates card and highlight state from backend response', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(
      initialEmployees: _sampleEmployees(),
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

    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('veteran_badge_3')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('employee_card_3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_edit_employee_3')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, 'Daniel Cho'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('form_joining_date_field')), '2021-12-24');
    await tester.tap(find.byKey(const Key('form_save_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('veteran_badge_3')), findsOneWidget);
    expect(_cardDecorationFor(tester, 3).color, LedgerColors.veteranSurface);
    expect(tester.widget<Text>(find.byKey(const Key('kpi_veterans'))).data, '2');
  });

  testWidgets('delete employee flow via details sheet supports cancel and confirm', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final service = FakeEmployeeApiService(initialEmployees: _sampleEmployees());
    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    // Cancel keeps card intact
    await tester.tap(find.byKey(const ValueKey('employee_card_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_delete_employee_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('cancel_delete_button')));
    await tester.pumpAndSettle();
    expect(find.text('David Okafor'), findsOneWidget);

    // Confirm removes card and updates counts
    await tester.tap(find.byKey(const ValueKey('employee_card_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sheet_delete_employee_2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm_delete_button')));
    await tester.pumpAndSettle();

    expect(find.text('David Okafor'), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('kpi_total')), matching: find.text('2')), findsOneWidget);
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

    await tester.pumpWidget(TenureLedgerApp(apiService: service));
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

  testWidgets('scrolls cleanly at 360px phone width with bottom padding so Add button does not cover the last card', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manyEmployees = List<Employee>.generate(8, (index) {
      final id = index + 1;
      return Employee(
        id: id,
        name: id == 1
            ? 'Alexandria Bartholomeo-Fernandez'
            : 'Employee Number $id',
        email: 'employee$id@very-long-company-domain.example',
        designation: 'Principal Distributed Systems Architect',
        department: 'Platform Engineering',
        joiningDate: '2019-03-14',
        isActive: id != 2,
        tenureYears: id == 4 ? 4 : 7,
        tenureMonths: id == 4 ? 4 : 2,
        isHighlighted: id.isOdd,
      );
    });

    final service = FakeEmployeeApiService(initialEmployees: manyEmployees);

    await tester.pumpWidget(TenureLedgerApp(apiService: service));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Tenure Ledger'), findsOneWidget);
    expect(find.text('8 months to 5-year mark'), findsOneWidget);

    // Verify generous bottom padding on the scroll view
    final scrollView = tester.widget<SingleChildScrollView>(
      find.byKey(const Key('employee_scroll_view')),
    );
    expect((scrollView.padding! as EdgeInsets).bottom, greaterThanOrEqualTo(96));

    // Scroll to the very bottom and confirm the last card clears the floating + Add button
    final lastCardFinder = find.byKey(const ValueKey('employee_card_1'));
    await tester.dragUntilVisible(
      lastCardFinder,
      find.byKey(const Key('employee_scroll_view')),
      const Offset(0, -400),
    );
    await tester.drag(find.byKey(const Key('employee_scroll_view')), const Offset(0, -400));
    await tester.pumpAndSettle();

    final lastCardRect = tester.getRect(lastCardFinder);
    final fabRect = tester.getRect(find.byKey(const Key('add_employee_button')));
    expect(lastCardRect.bottom, lessThanOrEqualTo(fabRect.top));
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

    await tester.pumpWidget(TenureLedgerApp(apiService: service));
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
}
