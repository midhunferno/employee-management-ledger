import 'package:flutter/material.dart';

import 'controllers/auth_controller.dart';
import 'controllers/employee_controller.dart';
import 'screens/employee_list_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_storage.dart';
import 'services/employee_api_service.dart';
import 'theme/ledger_theme.dart';

void main() {
  runApp(const TenureLedgerApp());
}

class TenureLedgerApp extends StatefulWidget {
  const TenureLedgerApp({
    super.key,
    this.apiService,
    this.authStorage,
  });

  final EmployeeApiService? apiService;
  final AuthStorage? authStorage;

  @override
  State<TenureLedgerApp> createState() => _TenureLedgerAppState();
}

class _TenureLedgerAppState extends State<TenureLedgerApp> {
  late final EmployeeApiService _apiService;
  late final bool _ownsApiService;
  late final AuthStorage _authStorage;
  late final EmployeeController _employeeController;
  late final AuthController _authController;

  @override
  void initState() {
    super.initState();
    _ownsApiService = widget.apiService == null;
    _apiService = widget.apiService ?? EmployeeApiService();
    _authStorage = widget.authStorage ?? SharedPreferencesAuthStorage();
    _employeeController = EmployeeController(apiService: _apiService);
    _authController = AuthController(
      apiService: _apiService,
      storage: _authStorage,
      onSignedIn: _employeeController.loadEmployees,
      onSignedOut: _employeeController.reset,
    );
    _apiService.onUnauthorized = _authController.handleUnauthorized;
    _authController.restoreSession();
  }

  @override
  void dispose() {
    _apiService.onUnauthorized = null;
    _authController.dispose();
    _employeeController.dispose();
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
      home: ListenableBuilder(
        listenable: _authController,
        builder: (context, _) {
          if (_authController.isInitializing) {
            return const Scaffold(
              backgroundColor: LedgerColors.surface,
              body: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: LedgerColors.ink,
                  ),
                ),
              ),
            );
          }

          if (!_authController.isAuthenticated) {
            return LoginScreen(controller: _authController);
          }

          return EmployeeListScreen(
            controller: _employeeController,
            onLogout: _authController.logout,
          );
        },
      ),
    );
  }
}
