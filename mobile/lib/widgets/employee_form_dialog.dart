import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/employee.dart';
import '../models/employee_payload.dart';
import '../services/employee_api_service.dart';
import '../theme/ledger_theme.dart';

/// Reusable Add / Edit employee dialog.
///
/// Submits through [onSubmit] and displays both client-side validation errors
/// and Laravel `422` field-level validation errors without discarding input.
class EmployeeFormDialog extends StatefulWidget {
  const EmployeeFormDialog({
    super.key,
    this.existing,
    this.existingEmails = const {},
    required this.onSubmit,
  });

  final Employee? existing;
  final Set<String> existingEmails;
  final Future<Employee> Function(EmployeePayload payload) onSubmit;

  @override
  State<EmployeeFormDialog> createState() => _EmployeeFormDialogState();
}

class _EmployeeFormDialogState extends State<EmployeeFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _designationController;
  late final TextEditingController _departmentController;
  late final TextEditingController _joiningDateController;
  late bool _isActive;

  bool _isSaving = false;
  String? _generalError;
  Map<String, String> _serverErrors = {};

  bool get _isEditMode => widget.existing != null;

  static final RegExp _emailPattern = RegExp(
    r"^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]+@[A-Za-z0-9-]+(?:\.[A-Za-z0-9-]+)+$",
  );
  static final RegExp _tldPattern = RegExp(r'^[A-Za-z]{2,}$');
  static final RegExp _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
  static final List<TextInputFormatter> _wordCapitalizeFormatters = [
    _CapitalizeWordsFormatter(),
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _emailController = TextEditingController(text: existing?.email ?? '');
    _designationController = TextEditingController(text: existing?.designation ?? '');
    _departmentController = TextEditingController(text: existing?.department ?? '');
    _joiningDateController = TextEditingController(
      text: existing?.joiningDate ?? _formatIsoDate(DateTime.now()),
    );
    _isActive = existing?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _designationController.dispose();
    _departmentController.dispose();
    _joiningDateController.dispose();
    super.dispose();
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  DateTime _parseInitialPickerDate() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final parsed = DateTime.tryParse(_joiningDateController.text.trim());
    if (parsed == null) {
      return today;
    }
    if (parsed.isAfter(today)) {
      return today;
    }
    final minDate = DateTime(1950, 1, 1);
    return parsed.isBefore(minDate) ? minDate : parsed;
  }

  Future<void> _pickJoiningDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final picked = await showDatePicker(
      context: context,
      initialDate: _parseInitialPickerDate(),
      firstDate: DateTime(1950, 1, 1),
      lastDate: today,
      helpText: 'Select joining date',
    );

    if (picked != null && mounted) {
      setState(() {
        _joiningDateController.text = _formatIsoDate(picked);
        _serverErrors.remove('joining_date');
      });
    }
  }

  void _clearServerError(String field) {
    if (_serverErrors.containsKey(field) || _generalError != null) {
      setState(() {
        _serverErrors.remove(field);
        _generalError = null;
      });
    }
  }

  String? _validateRequired(String? value, String label, {int maxLength = 120}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$label is required.';
    }
    if (trimmed.length > maxLength) {
      return '$label must be $maxLength characters or fewer.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Email is required.';
    }
    if (trimmed.length > 255) {
      return 'Email must be 255 characters or fewer.';
    }
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }

    final parts = trimmed.split('@');
    if (parts.length != 2) {
      return 'Enter a valid email address.';
    }

    final local = parts[0];
    final domain = parts[1];
    if (local.isEmpty ||
        local.length > 64 ||
        local.startsWith('.') ||
        local.endsWith('.') ||
        local.contains('..')) {
      return 'Enter a valid email address.';
    }

    if (domain.length > 253) {
      return 'Enter a valid email address.';
    }
    final labels = domain.split('.');
    for (final label in labels) {
      if (label.isEmpty ||
          label.length > 63 ||
          label.startsWith('-') ||
          label.endsWith('-')) {
        return 'Enter a valid email address.';
      }
    }
    if (!_tldPattern.hasMatch(labels.last)) {
      return 'Enter a valid email address.';
    }

    final normalized = trimmed.toLowerCase();
    final ownEmail = widget.existing?.email.trim().toLowerCase();
    final blockedEmails = widget.existingEmails
        .map((email) => email.trim().toLowerCase())
        .toSet();
    if (normalized != ownEmail && blockedEmails.contains(normalized)) {
      return 'This email address is already registered.';
    }

    return null;
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _serverErrors = {};
      _generalError = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final payload = EmployeePayload(
      name: _nameController.text,
      email: _emailController.text,
      designation: _designationController.text,
      department: _departmentController.text,
      joiningDate: _joiningDateController.text,
      isActive: _isActive,
    );

    setState(() => _isSaving = true);

    try {
      final saved = await widget.onSubmit(payload);
      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } on ValidationException catch (error) {
      if (mounted) {
        setState(() {
          _serverErrors = Map<String, String>.of(error.fieldErrors);
          _generalError = error.fieldErrors.isEmpty ? error.message : null;
          _isSaving = false;
        });
      }
    } on ApiException catch (error) {
      if (mounted) {
        setState(() {
          _generalError = error.message;
          _isSaving = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _generalError = 'Something went wrong while saving. Please try again.';
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _isEditMode ? 'Edit Employee' : 'Add Employee',
                        style: const TextStyle(
                          fontFamily: LedgerFonts.heading,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: LedgerColors.ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close, color: LedgerColors.secondaryInk),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tenure and 5-year veteran status are calculated automatically by the backend.',
                  style: TextStyle(
                    fontFamily: LedgerFonts.body,
                    fontSize: 12.5,
                    color: LedgerColors.secondaryInk,
                  ),
                ),
                if (_generalError != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    key: const Key('form_general_error'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: LedgerColors.destructiveBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: LedgerColors.destructive),
                    ),
                    child: Text(
                      _generalError!,
                      style: const TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 13,
                        color: LedgerColors.destructive,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('form_name_field'),
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: _wordCapitalizeFormatters,
                  decoration: InputDecoration(
                    labelText: 'Full name *',
                    errorText: _serverErrors['name'],
                  ),
                  onChanged: (_) => _clearServerError('name'),
                  validator: (value) => _validateRequired(value, 'Name'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('form_email_field'),
                  controller: _emailController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email *',
                    errorText: _serverErrors['email'],
                  ),
                  onChanged: (_) => _clearServerError('email'),
                  validator: _validateEmail,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('form_designation_field'),
                  controller: _designationController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: _wordCapitalizeFormatters,
                  decoration: InputDecoration(
                    labelText: 'Designation *',
                    errorText: _serverErrors['designation'],
                  ),
                  onChanged: (_) => _clearServerError('designation'),
                  validator: (value) => _validateRequired(value, 'Designation'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('form_department_field'),
                  controller: _departmentController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  inputFormatters: _wordCapitalizeFormatters,
                  decoration: InputDecoration(
                    labelText: 'Department *',
                    errorText: _serverErrors['department'],
                  ),
                  onChanged: (_) => _clearServerError('department'),
                  validator: (value) => _validateRequired(value, 'Department'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('form_joining_date_field'),
                  controller: _joiningDateController,
                  enabled: !_isSaving,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                    labelText: 'Joining date (YYYY-MM-DD) *',
                    errorText: _serverErrors['joining_date'],
                    suffixIcon: IconButton(
                      tooltip: 'Pick date',
                      onPressed: _isSaving ? null : _pickJoiningDate,
                      icon: const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: LedgerColors.secondaryInk,
                      ),
                    ),
                  ),
                  onChanged: (_) => _clearServerError('joining_date'),
                  validator: (value) {
                    final trimmed = (value ?? '').trim();
                    if (trimmed.isEmpty) {
                      return 'Joining date is required.';
                    }
                    if (!_datePattern.hasMatch(trimmed)) {
                      return 'Use YYYY-MM-DD format.';
                    }
                    final parsed = DateTime.tryParse(trimmed);
                    if (parsed == null || _formatIsoDate(parsed) != trimmed) {
                      return 'Enter a valid calendar date.';
                    }
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);
                    if (parsed.isAfter(today)) {
                      return 'Joining date cannot be in the future.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  decoration: BoxDecoration(
                    color: LedgerColors.background,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: LedgerColors.cardBorder),
                  ),
                  child: SwitchListTile(
                    key: const Key('form_is_active_switch'),
                    title: const Text(
                      'Active employee',
                      style: TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: LedgerColors.ink,
                      ),
                    ),
                    subtitle: Text(
                      _isActive
                          ? 'Eligible for veteran status after 5 years.'
                          : 'Inactive employees are never highlighted.',
                      style: const TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 12,
                        color: LedgerColors.secondaryInk,
                      ),
                    ),
                    value: _isActive,
                    onChanged: _isSaving
                        ? null
                        : (val) => setState(() => _isActive = val),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: LedgerColors.secondaryInk,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      key: const Key('form_save_button'),
                      onPressed: _isSaving ? null : _handleSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.ink,
                        foregroundColor: LedgerColors.background,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: LedgerColors.background,
                              ),
                            )
                          : Text(_isEditMode ? 'Save Changes' : 'Add Employee'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Capitalizes the first letter of each word as the user types (works on desktop
/// and web physical keyboards as well as mobile keyboards) while preserving
/// already-uppercase letters inside acronyms like "VP" or "QA".
class _CapitalizeWordsFormatter extends TextInputFormatter {
  static final RegExp _wordStart = RegExp(r'(^|[\s\-])[a-z]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = newValue.text.replaceAllMapped(
      _wordStart,
      (match) => match.group(0)!.toUpperCase(),
    );

    if (formatted == newValue.text) {
      return newValue;
    }

    return newValue.copyWith(text: formatted);
  }
}
