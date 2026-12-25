import 'package:flutter/material.dart';

import '../controllers/employee_controller.dart';
import '../theme/ledger_theme.dart';

class FilterToolbar extends StatelessWidget {
  const FilterToolbar({
    super.key,
    required this.searchController,
    required this.activeFilter,
    required this.totalCount,
    required this.veteranCount,
    required this.activeCount,
    required this.inactiveCount,
    required this.onSearchChanged,
    required this.onFilterChanged,
    this.availableRoles = const [],
    this.selectedRole,
    this.joinedFrom,
    this.joinedTo,
    this.onRoleChanged,
    this.onDateRangeChanged,
  });

  final TextEditingController searchController;
  final EmployeeFilter activeFilter;
  final int totalCount;
  final int veteranCount;
  final int activeCount;
  final int inactiveCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<EmployeeFilter> onFilterChanged;
  final List<String> availableRoles;
  final String? selectedRole;
  final String? joinedFrom;
  final String? joinedTo;
  final ValueChanged<String?>? onRoleChanged;
  final void Function({String? from, String? to})? onDateRangeChanged;

  int _countFor(EmployeeFilter filter) => switch (filter) {
    EmployeeFilter.all => totalCount,
    EmployeeFilter.veterans => veteranCount,
    EmployeeFilter.active => activeCount,
    EmployeeFilter.inactive => inactiveCount,
  };

  int get _extraFilterCount =>
      (selectedRole != null ? 1 : 0) +
      (joinedFrom != null ? 1 : 0) +
      (joinedTo != null ? 1 : 0);

  void _openAdvancedFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: LedgerColors.surface,
      barrierColor: const Color(0x88111111),
      shape: const RoundedRectangleBorder(
        side: BorderSide(color: LedgerColors.ink, width: 1.5),
      ),
      constraints: const BoxConstraints(maxWidth: 460),
      builder: (_) => _AdvancedFilterSheet(
        availableRoles: availableRoles,
        initialRole: selectedRole,
        initialFrom: joinedFrom,
        initialTo: joinedTo,
        onApply: (role, from, to) {
          onRoleChanged?.call(role);
          onDateRangeChanged?.call(from: from, to: to);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeExtraCount = _extraFilterCount;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: searchController,
                  builder: (context, value, _) {
                    return TextField(
                      key: const Key('search_field'),
                      controller: searchController,
                      onChanged: onSearchChanged,
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(
                        fontFamily: LedgerFonts.mono,
                        fontSize: 14,
                        color: LedgerColors.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search by name',
                        hintStyle: const TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 14,
                          color: LedgerColors.hintInk,
                        ),
                        filled: false,
                        contentPadding: const EdgeInsets.only(top: 8, bottom: 10),
                        border: const UnderlineInputBorder(
                          borderSide: BorderSide(color: LedgerColors.ink, width: 1.5),
                        ),
                        enabledBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: LedgerColors.ink, width: 1.5),
                        ),
                        focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: LedgerColors.ink, width: 2.0),
                        ),
                        suffixIcon: value.text.isEmpty
                            ? null
                            : IconButton(
                                key: const Key('clear_search_button'),
                                tooltip: 'Clear search',
                                icon: const Icon(
                                  Icons.close,
                                  size: 18,
                                  color: LedgerColors.ink,
                                ),
                                onPressed: () {
                                  searchController.clear();
                                  onSearchChanged('');
                                },
                              ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Material(
                color: activeExtraCount > 0
                    ? LedgerColors.ink
                    : LedgerColors.surface,
                shape: const RoundedRectangleBorder(
                  side: BorderSide(color: LedgerColors.ink, width: 1.5),
                ),
                child: InkWell(
                  key: const Key('open_filters_button'),
                  onTap: () => _openAdvancedFilterSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 9,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 16,
                          color: activeExtraCount > 0
                              ? LedgerColors.surface
                              : LedgerColors.ink,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          activeExtraCount > 0
                              ? 'FILTER $activeExtraCount'
                              : 'FILTER',
                          style: TextStyle(
                            fontFamily: LedgerFonts.mono,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                            color: activeExtraCount > 0
                                ? LedgerColors.surface
                                : LedgerColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 18,
            runSpacing: 10,
            children: EmployeeFilter.values.map((filter) {
              final selected = filter == activeFilter;
              final label = '${filter.label.toUpperCase()} ${_countFor(filter)}';

              return InkWell(
                key: Key('filter_chip_${filter.name}'),
                onTap: () => onFilterChanged(filter),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        label,
                        style: TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 11.5,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          letterSpacing: 0.4,
                          color: selected
                              ? LedgerColors.ink
                              : LedgerColors.mutedYear,
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      height: 3,
                      width: 44,
                      color: selected ? LedgerColors.ink : Colors.transparent,
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          if (activeExtraCount > 0) ...[
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (selectedRole != null)
                    _ActiveFilterTag(
                      key: const Key('active_role_filter_tag'),
                      label: 'Role: $selectedRole',
                      onRemove: () => onRoleChanged?.call(null),
                    ),
                  if (joinedFrom != null)
                    _ActiveFilterTag(
                      key: const Key('active_from_date_tag'),
                      label: 'From: $joinedFrom',
                      onRemove: () =>
                          onDateRangeChanged?.call(from: null, to: joinedTo),
                    ),
                  if (joinedTo != null)
                    _ActiveFilterTag(
                      key: const Key('active_to_date_tag'),
                      label: 'To: $joinedTo',
                      onRemove: () =>
                          onDateRangeChanged?.call(from: joinedFrom, to: null),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActiveFilterTag extends StatelessWidget {
  const _ActiveFilterTag({
    super.key,
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 4, 4, 4),
      decoration: BoxDecoration(
        color: LedgerColors.subtleSurface,
        border: Border.all(color: LedgerColors.ink),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: LedgerColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onRemove,
            child: const Icon(Icons.close, size: 14, color: LedgerColors.ink),
          ),
        ],
      ),
    );
  }
}

class _AdvancedFilterSheet extends StatefulWidget {
  const _AdvancedFilterSheet({
    required this.availableRoles,
    required this.initialRole,
    required this.initialFrom,
    required this.initialTo,
    required this.onApply,
  });

  final List<String> availableRoles;
  final String? initialRole;
  final String? initialFrom;
  final String? initialTo;
  final void Function(String? role, String? from, String? to) onApply;

  @override
  State<_AdvancedFilterSheet> createState() => _AdvancedFilterSheetState();
}

class _AdvancedFilterSheetState extends State<_AdvancedFilterSheet> {
  String? _role;
  String? _from;
  String? _to;

  @override
  void initState() {
    super.initState();
    _role = widget.availableRoles.contains(widget.initialRole)
        ? widget.initialRole
        : null;
    _from = widget.initialFrom;
    _to = widget.initialTo;
  }

  String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final minDate = DateTime(1950, 1, 1);

    final fromParsed = _from != null ? DateTime.tryParse(_from!) : null;
    final toParsed = _to != null ? DateTime.tryParse(_to!) : null;

    final firstDate = isFrom
        ? minDate
        : (fromParsed != null && fromParsed.isAfter(minDate) ? fromParsed : minDate);
    final lastDate = isFrom
        ? (toParsed != null && toParsed.isBefore(today) ? toParsed : today)
        : today;

    var initialDate = isFrom ? (fromParsed ?? lastDate) : (toParsed ?? lastDate);
    if (initialDate.isBefore(firstDate)) {
      initialDate = firstDate;
    }
    if (initialDate.isAfter(lastDate)) {
      initialDate = lastDate;
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: isFrom ? 'Joined on or after' : 'Joined on or before',
    );

    if (picked != null && mounted) {
      setState(() {
        final formatted = _formatIsoDate(picked);
        if (isFrom) {
          _from = formatted;
        } else {
          _to = formatted;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 3,
                color: LedgerColors.border,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Filter by role & date',
              style: TextStyle(
                fontFamily: LedgerFonts.display,
                fontSize: 21,
                fontWeight: FontWeight.w800,
                color: LedgerColors.ink,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'ROLE',
              style: TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
                color: LedgerColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              key: const Key('filter_role_dropdown'),
              initialValue: _role,
              isExpanded: true,
              decoration: const InputDecoration(
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              ),
              style: const TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 13,
                color: LedgerColors.ink,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All roles'),
                ),
                for (final role in widget.availableRoles)
                  DropdownMenuItem<String?>(
                    value: role,
                    child: Text(role, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) => setState(() => _role = value),
            ),
            const SizedBox(height: 20),
            const Text(
              'JOINING DATE RANGE',
              style: TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.7,
                color: LedgerColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _DateFieldButton(
                    key: const Key('filter_from_date_button'),
                    label: 'FROM',
                    value: _from,
                    onTap: () => _pickDate(isFrom: true),
                    onClear: _from == null ? null : () => setState(() => _from = null),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateFieldButton(
                    key: const Key('filter_to_date_button'),
                    label: 'TO',
                    value: _to,
                    onTap: () => _pickDate(isFrom: false),
                    onClear: _to == null ? null : () => setState(() => _to = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      key: const Key('filter_clear_button'),
                      onPressed: () {
                        widget.onApply(null, null, null);
                        Navigator.of(context).pop();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: LedgerColors.ink,
                        side: const BorderSide(color: LedgerColors.ink, width: 1.5),
                        shape: const RoundedRectangleBorder(),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('CLEAR'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: ElevatedButton(
                      key: const Key('filter_apply_button'),
                      onPressed: () {
                        widget.onApply(_role, _from, _to);
                        Navigator.of(context).pop();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.ink,
                        foregroundColor: LedgerColors.surface,
                        elevation: 0,
                        shape: const RoundedRectangleBorder(),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('APPLY'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DateFieldButton extends StatelessWidget {
  const _DateFieldButton({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    required this.onClear,
  });

  final String label;
  final String? value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(
            color: value != null ? LedgerColors.ink : LedgerColors.border,
            width: value != null ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: LedgerColors.hintInk,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value ?? 'Any date',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 12,
                      fontWeight: value != null ? FontWeight.w600 : FontWeight.w400,
                      color: value != null
                          ? LedgerColors.ink
                          : LedgerColors.hintInk,
                    ),
                  ),
                ],
              ),
            ),
            if (onClear != null)
              InkWell(
                onTap: onClear,
                child: const Icon(Icons.close, size: 15, color: LedgerColors.ink),
              )
            else
              const Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: LedgerColors.secondaryInk,
              ),
          ],
        ),
      ),
    );
  }
}
