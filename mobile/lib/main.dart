import 'package:flutter/material.dart';

import 'controllers/employee_controller.dart';
import 'screens/employee_list_screen.dart';
import 'services/employee_api_service.dart';
import 'theme/ledger_theme.dart';

void main() {
  runApp(const TenureLedgerApp());
}

class TenureLedgerApp extends StatefulWidget {
  const TenureLedgerApp({super.key, this.apiService});

  final EmployeeApiService? apiService;

  @override
  State<TenureLedgerApp> createState() => _TenureLedgerAppState();
}

class _TenureLedgerAppState extends State<TenureLedgerApp> {
  late final EmployeeApiService _apiService;
  late final bool _ownsApiService;
  late final EmployeeController _controller;

  @override
  void initState() {
    super.initState();
    _ownsApiService = widget.apiService == null;
    _apiService = widget.apiService ?? EmployeeApiService();
    _controller = EmployeeController(apiService: _apiService);
    _controller.loadEmployees();
  }

  @override
  void dispose() {
    _controller.dispose();
    if (_ownsApiService) {
      _apiService.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tenure Ledger',
      debugShowCheckedModeBanner: false,
      theme: buildLedgerTheme(),
      home: EmployeeListScreen(controller: _controller),
    );
  }
}
