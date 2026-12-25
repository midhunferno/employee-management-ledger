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
  });

  final TextEditingController searchController;
  final EmployeeFilter activeFilter;
  final int totalCount;
  final int veteranCount;
  final int activeCount;
  final int inactiveCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<EmployeeFilter> onFilterChanged;

  int _countFor(EmployeeFilter filter) => switch (filter) {
    EmployeeFilter.all => totalCount,
    EmployeeFilter.veterans => veteranCount,
    EmployeeFilter.active => activeCount,
    EmployeeFilter.inactive => inactiveCount,
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<TextEditingValue>(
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
        ],
      ),
    );
  }
}
