import 'package:flutter/foundation.dart';

import '../models/auth_session.dart';
import '../services/auth_storage.dart';
import '../services/employee_api_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required EmployeeApiService apiService,
    required AuthStorage storage,
    this.onSignedIn,
    this.onSignedOut,
  }) : _apiService = apiService,
       _storage = storage;

  final EmployeeApiService _apiService;
  final AuthStorage _storage;
  final VoidCallback? onSignedIn;
  final VoidCallback? onSignedOut;

  AuthSession? _session;
  bool _isInitializing = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = const {};
  bool _disposed = false;

  AuthSession? get session => _session;
  bool get isInitializing => _isInitializing;
  bool get isSubmitting => _isSubmitting;
  bool get isAuthenticated => _session != null;
  String? get errorMessage => _errorMessage;
  Map<String, String> get fieldErrors => _fieldErrors;

  Future<void> restoreSession() async {
    try {
      final saved = await _storage.read();
      if (saved != null && saved.token.isNotEmpty) {
        _session = saved;
        _apiService.setAuthToken(saved.token);
        onSignedIn?.call();
      }
    } catch (_) {
      _session = null;
      _apiService.setAuthToken(null);
    } finally {
      _isInitializing = false;
      _notify();
    }
  }

  Future<bool> login({
    required String organisationCode,
    required String email,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _fieldErrors = const {};
    _notify();

    try {
      final session = await _apiService.login(
        organisationCode: organisationCode,
        email: email,
        password: password,
      );
      try {
        await _storage.save(session);
      } catch (_) {
        // Keep the in-memory session active even if local storage is unavailable
        // (e.g., restricted browser storage or plugin not yet registered after hot reload).
      }
      _session = session;
      _apiService.setAuthToken(session.token);
      _errorMessage = null;
      _fieldErrors = const {};
      onSignedIn?.call();
      return true;
    } on ValidationException catch (error) {
      _fieldErrors = Map<String, String>.of(error.fieldErrors);
      _errorMessage = error.message;
      return false;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      return false;
    } catch (_) {
      _errorMessage = 'Unable to sign in right now. Please try again.';
      return false;
    } finally {
      _isSubmitting = false;
      _notify();
    }
  }

  Future<void> logout() async {
    try {
      if (_apiService.authToken != null) {
        await _apiService.logout();
      }
    } catch (_) {
      // Always clear local session even if the server is offline or token already expired.
    } finally {
      await _clearSession(message: null);
    }
  }

  Future<void> handleUnauthorized() async {
    if (_session == null) {
      return;
    }
    await _clearSession(message: 'Your session expired. Please sign in again.');
  }

  void clearError() {
    if (_errorMessage == null && _fieldErrors.isEmpty) {
      return;
    }
    _errorMessage = null;
    _fieldErrors = const {};
    _notify();
  }

  void clearFieldError(String field) {
    if (!_fieldErrors.containsKey(field) && _errorMessage == null) {
      return;
    }
    final next = Map<String, String>.of(_fieldErrors)..remove(field);
    _fieldErrors = next;
    _errorMessage = null;
    _notify();
  }

  Future<void> _clearSession({required String? message}) async {
    _session = null;
    _apiService.setAuthToken(null);
    _errorMessage = message;
    _fieldErrors = const {};
    onSignedOut?.call();
    _notify();
    try {
      await _storage.clear();
    } catch (_) {
      // Best-effort clear; in-memory session is already gone.
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
