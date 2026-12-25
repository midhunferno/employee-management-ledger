import 'package:flutter/material.dart';

import '../controllers/employee_controller.dart';
import '../models/employee.dart';
import '../services/employee_api_service.dart';
import '../theme/ledger_theme.dart';
import '../widgets/employee_card.dart';
import '../widgets/employee_details_sheet.dart';
import '../widgets/employee_form_dialog.dart';
import '../widgets/filter_toolbar.dart';
import '../widgets/ledger_header.dart';
import '../widgets/state_views.dart';

class EmployeeListScreen extends StatefulWidget {
  const EmployeeListScreen({super.key, required this.controller});

  final EmployeeController controller;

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
      backgroundColor: LedgerColors.background,
      barrierColor: const Color(0x99101D35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
            fontFamily: LedgerFonts.heading,
            fontWeight: FontWeight.w700,
            color: LedgerColors.ink,
          ),
        ),
        content: Text(
          'Remove ${employee.name} from the ledger? This action cannot be undone.',
          style: const TextStyle(
            fontFamily: LedgerFonts.body,
            fontSize: 14,
            height: 1.45,
            color: LedgerColors.secondaryInk,
          ),
        ),
        actions: [
          TextButton(
            key: const Key('cancel_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(foregroundColor: LedgerColors.secondaryInk),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const Key('confirm_delete_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: LedgerColors.destructive,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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

  int _columnCountForWidth(double width) {
    if (width >= 1100) {
      return 3;
    }
    if (width >= 700) {
      return 2;
    }
    return 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_employee_button'),
        onPressed: _openAddDialog,
        backgroundColor: LedgerColors.headerNavy,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: const StadiumBorder(),
        icon: const Icon(Icons.add, size: 20),
        label: const Text(
          'Add',
          style: TextStyle(
            fontFamily: LedgerFonts.body,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) {
          final controller = widget.controller;
          final filtered = controller.filteredEmployees;
          final inactiveCount = controller.totalCount - controller.activeCount;

          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth >= 700 ? 28.0 : 16.0;
              final columns = _columnCountForWidth(constraints.maxWidth);

              return RefreshIndicator(
                color: LedgerColors.ink,
                backgroundColor: LedgerColors.cardSurface,
                onRefresh: controller.loadEmployees,
                child: SingleChildScrollView(
                  key: const Key('employee_scroll_view'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Extra bottom padding guarantees the floating + Add button never covers the last card.
                  padding: const EdgeInsets.only(bottom: 104),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LedgerHeader(
                        totalCount: controller.totalCount,
                        activeCount: controller.activeCount,
                        veteranCount: controller.veteranCount,
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          18,
                          horizontalPadding,
                          0,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1280),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                FilterToolbar(
                                  searchController: _searchController,
                                  activeFilter: controller.activeFilter,
                                  totalCount: controller.totalCount,
                                  veteranCount: controller.veteranCount,
                                  activeCount: controller.activeCount,
                                  inactiveCount: inactiveCount,
                                  onSearchChanged: controller.setSearchQuery,
                                  onFilterChanged: controller.setFilter,
                                  onClearFilters: _clearFilters,
                                ),
                                const SizedBox(height: 16),
                                _buildBody(
                                  controller: controller,
                                  employees: filtered,
                                  columns: columns,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildBody({
    required EmployeeController controller,
    required List<Employee> employees,
    required int columns,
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

    const gap = 14.0;
    final rows = <Widget>[];

    for (var i = 0; i < employees.length; i += columns) {
      final rowItems = employees.skip(i).take(columns).toList();
      if (i > 0) {
        rows.add(const SizedBox(height: gap));
      }

      if (columns == 1) {
        final employee = rowItems.first;
        rows.add(
          EmployeeCard(
            key: ValueKey('employee_card_${employee.id}'),
            employee: employee,
            index: i,
            onTap: () => _openDetailsSheet(employee),
          ),
        );
      } else {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var col = 0; col < columns; col++) ...[
                  if (col > 0) const SizedBox(width: gap),
                  Expanded(
                    child: col < rowItems.length
                        ? EmployeeCard(
                            key: ValueKey('employee_card_${rowItems[col].id}'),
                            employee: rowItems[col],
                            index: i + col,
                            onTap: () => _openDetailsSheet(rowItems[col]),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (controller.errorMessage != null) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: LedgerColors.destructiveBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: LedgerColors.destructive),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    controller.errorMessage!,
                    style: const TextStyle(
                      fontFamily: LedgerFonts.body,
                      fontSize: 13,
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
        ],
        ...rows,
      ],
    );
  }
}
