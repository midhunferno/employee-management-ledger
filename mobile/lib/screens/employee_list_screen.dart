import 'package:flutter/material.dart';

import '../controllers/employee_controller.dart';
import '../models/employee.dart';
import '../services/employee_api_service.dart';
import '../theme/ledger_theme.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_details_sheet.dart';
import '../widgets/employee_form_dialog.dart';
import '../widgets/filter_toolbar.dart';
import '../widgets/five_year_divider.dart';
import '../widgets/ledger_header.dart';
import '../widgets/state_views.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({
    super.key,
    required this.controller,
    this.onLogout,
  });

  final EmployeeController controller;
  final VoidCallback? onLogout;

  @override
  State<EmployeeListScreen> createState() => _EmployeeListScreenState();
}

class _EmployeeListScreenState extends State<EmployeeListScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? LedgerColors.destructive : LedgerColors.ink,
        ),
      );
  }

  Future<void> _openDetailsSheet(Employee employee) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LedgerColors.surface,
      barrierColor: const Color(0x88111111),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      constraints: const BoxConstraints(maxWidth: 460),
      builder: (sheetContext) => EmployeeDetailsSheet(
        employee: employee,
        onEdit: () {
          Navigator.of(sheetContext).pop();
          _openEditDialog(employee);
        },
        onDelete: () {
          Navigator.of(sheetContext).pop();
          _confirmDelete(employee);
        },
      ),
    );
  }

  Future<void> _openAddDialog() async {
    final created = await showDialog<Employee>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EmployeeFormDialog(
        existingEmails: widget.controller.employees
            .map((e) => e.email.toLowerCase())
            .toSet(),
        onSubmit: widget.controller.createEmployee,
      ),
    );

    if (created != null) {
      _showMessage('${created.name} added.');
    }
  }

  Future<void> _openEditDialog(Employee employee) async {
    final updated = await showDialog<Employee>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EmployeeFormDialog(
        existing: employee,
        existingEmails: widget.controller.employees
            .where((e) => e.id != employee.id)
            .map((e) => e.email.toLowerCase())
            .toSet(),
        onSubmit: (payload) => widget.controller.updateEmployee(employee.id, payload),
      ),
    );

    if (updated != null) {
      _showMessage('${updated.name} updated.');
    }
  }

  Future<void> _confirmDelete(Employee employee) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'Delete employee?',
          style: TextStyle(
            fontFamily: LedgerFonts.display,
            fontWeight: FontWeight.w800,
            color: LedgerColors.ink,
          ),
        ),
        content: Text(
          'Remove ${employee.name} from the ledger? This action cannot be undone.',
          style: const TextStyle(
            fontFamily: LedgerFonts.mono,
            fontSize: 12.5,
            height: 1.45,
            color: LedgerColors.secondaryInk,
          ),
        ),
        actions: [
          TextButton(
            key: const Key('cancel_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: LedgerColors.secondaryInk,
              textStyle: const TextStyle(fontFamily: LedgerFonts.mono),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const Key('confirm_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: LedgerColors.destructive,
              foregroundColor: LedgerColors.surface,
              elevation: 0,
              shape: const RoundedRectangleBorder(),
              textStyle: const TextStyle(
                fontFamily: LedgerFonts.mono,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    try {
      await widget.controller.deleteEmployee(employee.id);
      _showMessage('${employee.name} deleted.');
    } on ApiException catch (error) {
      _showMessage(error.message, isError: true);
    } catch (_) {
      _showMessage('Could not delete employee. Please try again.', isError: true);
    }
  }

  void _clearFilters() {
    _searchController.clear();
    widget.controller.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LedgerColors.surface,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.controller,
          builder: (context, _) {
            final controller = widget.controller;
            final filtered = controller.filteredEmployees;
            final inactiveCount = controller.totalCount - controller.activeCount;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 960;

                return RefreshIndicator(
                  color: LedgerColors.ink,
                  backgroundColor: LedgerColors.surface,
                  onRefresh: controller.loadEmployees,
                  child: SingleChildScrollView(
                    key: const Key('employee_scroll_view'),
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 36),
                    child: Center(
                      child: Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 960),
                        decoration: isWide
                            ? const BoxDecoration(
                                color: LedgerColors.surface,
                                border: Border.symmetric(
                                  vertical: BorderSide(color: LedgerColors.hairline),
                                ),
                              )
                            : const BoxDecoration(color: LedgerColors.surface),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LedgerHeader(
                              totalCount: controller.totalCount,
                              veteranCount: controller.veteranCount,
                              onAddEmployee: _openAddDialog,
                              onLogout: widget.onLogout,
                            ),
                            FilterToolbar(
                              searchController: _searchController,
                              activeFilter: controller.activeFilter,
                              totalCount: controller.totalCount,
                              veteranCount: controller.veteranCount,
                              activeCount: controller.activeCount,
                              inactiveCount: inactiveCount,
                              onSearchChanged: controller.setSearchQuery,
                              onFilterChanged: controller.setFilter,
                              availableRoles: controller.availableRoles,
                              selectedRole: controller.selectedRole,
                              joinedFrom: controller.joinedFrom,
                              joinedTo: controller.joinedTo,
                              onRoleChanged: controller.setRoleFilter,
                              onDateRangeChanged: controller.setDateRange,
                            ),
                            _buildBody(
                              controller: controller,
                              employees: filtered,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody({
    required EmployeeController controller,
    required List<Employee> employees,
  }) {
    if (controller.isLoading && !controller.hasLoaded) {
      return const LoadingStateView();
    }

    if (controller.errorMessage != null && !controller.hasLoaded) {
      return ErrorStateView(
        message: controller.errorMessage!,
        onRetry: controller.loadEmployees,
      );
    }

    if (controller.employees.isEmpty) {
      return EmptyStateView(
        onRetry: controller.loadEmployees,
        onAddEmployee: _openAddDialog,
      );
    }

    if (employees.isEmpty) {
      return FilteredEmptyStateView(onClearFilters: _clearFilters);
    }

    final cutoffDate = controller.fiveYearCutoff;
    final aboveLine = employees
        .where(controller.isOverFiveYears)
        .toList();
    final belowLine = employees
        .where((employee) => !controller.isOverFiveYears(employee))
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.errorMessage != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            color: LedgerColors.destructiveBg,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.errorMessage!,
                    style: const TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 12.5,
                      color: LedgerColors.destructive,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: controller.loadEmployees,
                  style: TextButton.styleFrom(foregroundColor: LedgerColors.destructive),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        for (var i = 0; i < aboveLine.length; i++)
          EmployeeCard(
            key: ValueKey('employee_card_${aboveLine[i].id}'),
            employee: aboveLine[i],
            index: i,
            cutoffDate: cutoffDate,
            showBottomBorder: i < aboveLine.length - 1,
            onTap: () => _openDetailsSheet(aboveLine[i]),
          ),
        FiveYearDivider(cutoffDate: cutoffDate),
        for (var i = 0; i < belowLine.length; i++)
          EmployeeCard(
            key: ValueKey('employee_card_${belowLine[i].id}'),
            employee: belowLine[i],
            index: aboveLine.length + i,
            cutoffDate: cutoffDate,
            showBottomBorder: true,
            onTap: () => _openDetailsSheet(belowLine[i]),
          ),
      ],
    );
  }
}
