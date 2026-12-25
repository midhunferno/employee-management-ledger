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
    required this.onClearFilters,
  });

  final TextEditingController searchController;
  final EmployeeFilter activeFilter;
  final int totalCount;
  final int veteranCount;
  final int activeCount;
  final int inactiveCount;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<EmployeeFilter> onFilterChanged;
  final VoidCallback onClearFilters;

  int _countFor(EmployeeFilter filter) => switch (filter) {
    EmployeeFilter.all => totalCount,
    EmployeeFilter.veterans => veteranCount,
    EmployeeFilter.active => activeCount,
    EmployeeFilter.inactive => inactiveCount,
  };

  void _openFilterSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: LedgerColors.background,
      barrierColor: const Color(0x99101D35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      constraints: const BoxConstraints(maxWidth: 460),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFC6C0B4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Filter employees',
                  style: TextStyle(
                    fontFamily: LedgerFonts.heading,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: LedgerColors.ink,
                  ),
                ),
                const SizedBox(height: 12),
                for (final filter in EmployeeFilter.values)
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    title: Text(
                      filter.label,
                      style: TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 14.5,
                        fontWeight: filter == activeFilter
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: LedgerColors.ink,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${_countFor(filter)}',
                          style: const TextStyle(
                            fontFamily: LedgerFonts.heading,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: LedgerColors.secondaryInk,
                          ),
                        ),
                        if (filter == activeFilter) ...[
                          const SizedBox(width: 8),
                          const Icon(Icons.check_rounded, size: 18, color: LedgerColors.ink),
                        ],
                      ],
                    ),
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onFilterChanged(filter);
                    },
                  ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    onClearFilters();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LedgerColors.ink,
                    side: const BorderSide(color: LedgerColors.cardBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Reset search & filters'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final searchRow = Row(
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
                  fontFamily: LedgerFonts.body,
                  fontSize: 14.5,
                  color: LedgerColors.ink,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by name',
                  filled: true,
                  fillColor: LedgerColors.cardSurface,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 13,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: LedgerColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                      color: LedgerColors.ink,
                      width: 1.4,
                    ),
                  ),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          key: const Key('clear_search_button'),
                          tooltip: 'Clear search',
                          icon: const Icon(
                            Icons.close,
                            size: 18,
                            color: LedgerColors.secondaryInk,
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
          color: LedgerColors.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: LedgerColors.cardBorder),
          ),
          child: InkWell(
            key: const Key('open_filter_sheet_button'),
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openFilterSheet(context),
            child: const SizedBox(
              width: 48,
              height: 48,
              child: Icon(
                Icons.filter_list_rounded,
                size: 22,
                color: LedgerColors.ink,
              ),
            ),
          ),
        ),
      ],
    );

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: EmployeeFilter.values.map((filter) {
        final selected = filter == activeFilter;
        final count = _countFor(filter);

        return Material(
          key: Key('filter_chip_${filter.name}'),
          color: selected ? LedgerColors.headerNavy : LedgerColors.cardSurface,
          shape: StadiumBorder(
            side: BorderSide(
              color: selected ? LedgerColors.headerNavy : LedgerColors.cardBorder,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => onFilterChanged(filter),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                '${filter.label} $count',
                style: TextStyle(
                  fontFamily: LedgerFonts.body,
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : LedgerColors.ink,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 820) {
          return Row(
            children: [
              SizedBox(width: 340, child: searchRow),
              const SizedBox(width: 16),
              Expanded(child: Align(alignment: Alignment.centerRight, child: chips)),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            searchRow,
            const SizedBox(height: 12),
            chips,
          ],
        );
      },
    );
  }
}
