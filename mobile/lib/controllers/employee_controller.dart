import 'package:flutter/foundation.dart';

import '../models/employee.dart';
import '../models/employee_payload.dart';
import '../services/employee_api_service.dart';

enum EmployeeFilter {
  all('All'),
  veterans('Veterans'),
  active('Active'),
  inactive('Inactive');

  const EmployeeFilter(this.label);

  final String label;
}

class EmployeeController extends ChangeNotifier {
  EmployeeController({required EmployeeApiService apiService})
    : _apiService = apiService;

  final EmployeeApiService _apiService;

  List<Employee> _employees = const [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;
  String _searchQuery = '';
  EmployeeFilter _activeFilter = EmployeeFilter.all;
  String? _selectedRole;
  String? _joinedFrom;
  String? _joinedTo;
  final Set<int> _deletingIds = {};
  bool _disposed = false;

  List<Employee> get employees => _employees;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  EmployeeFilter get activeFilter => _activeFilter;
  String? get selectedRole => _selectedRole;
  String? get joinedFrom => _joinedFrom;
  String? get joinedTo => _joinedTo;

  List<String> get availableRoles {
    final roles = _employees.map((e) => e.designation).toSet().toList()..sort();
    return roles;
  }

  int get extraFilterCount =>
      (_selectedRole != null ? 1 : 0) +
      (_joinedFrom != null ? 1 : 0) +
      (_joinedTo != null ? 1 : 0);

  bool isDeleting(int id) => _deletingIds.contains(id);

  // Header KPI figures always come from the full loaded dataset using backend flags only.
  int get totalCount => _employees.length;
  int get activeCount => _employees.where((e) => e.isActive).length;
  int get veteranCount => _employees.where((e) => e.isHighlighted).length;

  /// Backend-provided `today - 5 years` date (`YYYY-MM-DD`).
  /// Falls back to calendar `DateTime.now() - 5y` only if a response omits `meta`.
  String get fiveYearCutoff {
    final fromApi = _apiService.fiveYearCutoff;
    if (fromApi != null && fromApi.isNotEmpty) {
      return fromApi;
    }
    final now = DateTime.now();
    final cutoff = DateTime(now.year - 5, now.month, now.day);
    final y = cutoff.year.toString().padLeft(4, '0');
    final m = cutoff.month.toString().padLeft(2, '0');
    final d = cutoff.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// True when joining date is strictly earlier than `fiveYearCutoff` (tenure > 5 years).
  /// Note: row green fill is still controlled EXCLUSIVELY by `employee.isHighlighted`.
  bool isOverFiveYears(Employee employee) =>
      employee.joiningDate.compareTo(fiveYearCutoff) < 0;

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _activeFilter != EmployeeFilter.all ||
      extraFilterCount > 0;

  List<Employee> get filteredEmployees {
    final query = _searchQuery.trim().toLowerCase();

    return _employees.where((employee) {
      final matchesFilter = switch (_activeFilter) {
        EmployeeFilter.all => true,
        EmployeeFilter.veterans => employee.isHighlighted,
        EmployeeFilter.active => employee.isActive,
        EmployeeFilter.inactive => !employee.isActive,
      };

      if (!matchesFilter) {
        return false;
      }
      if (_selectedRole != null && employee.designation != _selectedRole) {
        return false;
      }
      if (_joinedFrom != null && employee.joiningDate.compareTo(_joinedFrom!) < 0) {
        return false;
      }
      if (_joinedTo != null && employee.joiningDate.compareTo(_joinedTo!) > 0) {
        return false;
      }
      if (query.isEmpty) {
        return true;
      }
      return employee.name.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> loadEmployees() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final fetched = await _apiService.fetchEmployees();
      _employees = _sortEmployees(fetched);
      _hasLoaded = true;
      _errorMessage = null;
    } on ApiException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Something went wrong while loading employees.';
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void setSearchQuery(String value) {
    if (_searchQuery == value) {
      return;
    }
    _searchQuery = value;
    _notify();
  }

  void setFilter(EmployeeFilter filter) {
    if (_activeFilter == filter) {
      return;
    }
    _activeFilter = filter;
    _notify();
  }

  void setRoleFilter(String? role) {
    final normalized = (role != null && role.trim().isNotEmpty) ? role : null;
    if (_selectedRole == normalized) {
      return;
    }
    _selectedRole = normalized;
    _notify();
  }

  void setDateRange({String? from, String? to}) {
    final nextFrom = (from != null && from.trim().isNotEmpty) ? from : null;
    final nextTo = (to != null && to.trim().isNotEmpty) ? to : null;
    if (_joinedFrom == nextFrom && _joinedTo == nextTo) {
      return;
    }
    _joinedFrom = nextFrom;
    _joinedTo = nextTo;
    _notify();
  }

  void clearFilters() {
    if (!hasActiveFilters) {
      return;
    }
    _searchQuery = '';
    _activeFilter = EmployeeFilter.all;
    _selectedRole = null;
    _joinedFrom = null;
    _joinedTo = null;
    _notify();
  }

  /// Clears in-memory employee data when signing out or after a `401`.
  void reset() {
    _employees = const [];
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
    _searchQuery = '';
    _activeFilter = EmployeeFilter.all;
    _selectedRole = null;
    _joinedFrom = null;
    _joinedTo = null;
    _deletingIds.clear();
    _notify();
  }

  /// Creates an employee on the backend and inserts the server-returned record
  /// (so `tenure_years`, `tenure_months`, and `is_highlighted` stay server-computed).
  Future<Employee> createEmployee(EmployeePayload payload) async {
    final created = await _apiService.createEmployee(payload);
    _employees = _sortEmployees([..._employees, created]);
    _hasLoaded = true;
    _errorMessage = null;
    _notify();
    return created;
  }

  /// Updates an employee on the backend and replaces the local entry with the
  /// server-returned record.
  Future<Employee> updateEmployee(int id, EmployeePayload payload) async {
    try {
      final updated = await _apiService.updateEmployee(id, payload);
      _employees = _sortEmployees([
        for (final existing in _employees)
          if (existing.id == id) updated else existing,
      ]);
      _notify();
      return updated;
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        _employees = _employees.where((e) => e.id != id).toList();
        _notify();
      }
      rethrow;
    }
  }

  Future<void> deleteEmployee(int id) async {
    if (_deletingIds.contains(id)) {
      return;
    }
    _deletingIds.add(id);
    _notify();

    try {
      await _apiService.deleteEmployee(id);
      _employees = _employees.where((e) => e.id != id).toList();
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        _employees = _employees.where((e) => e.id != id).toList();
      }
      rethrow;
    } finally {
      _deletingIds.remove(id);
      _notify();
    }
  }

  List<Employee> _sortEmployees(List<Employee> items) {
    final sorted = List<Employee>.of(items);
    sorted.sort((a, b) {
      final dateOrder = a.joiningDate.compareTo(b.joiningDate);
      if (dateOrder != 0) {
        return dateOrder;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return sorted;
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
