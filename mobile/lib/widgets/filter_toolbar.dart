import 'package:flutter/material.dart';

import '../controllers/employee_controller.dart';
import '../theme/ledger_theme.dart';

class FilterToolbar extends StatelessWidget {
  const FilterToolbar({
    super.key,
    required this.searchController,
    required this.activeFilter,
    required this.onSearchChanged,
    required this.onFilterChanged,
  });

  final TextEditingController searchController;
  final EmployeeFilter activeFilter;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<EmployeeFilter> onFilterChanged;

  @override
  Widget build(BuildContext context) {
    final searchField = ValueListenableBuilder<TextEditingValue>(
      valueListenable: searchController,
      builder: (context, value, _) {
        return TextField(
          key: const Key('search_field'),
          controller: searchController,
          onChanged: onSearchChanged,
          textInputAction: TextInputAction.search,
          style: const TextStyle(
            fontFamily: LedgerFonts.body,
            fontSize: 14,
            color: LedgerColors.ink,
          ),
          decoration: InputDecoration(
            hintText: 'Search by name...',
            prefixIcon: const Icon(
              Icons.search,
              size: 20,
              color: LedgerColors.secondaryInk,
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
    );

    final chips = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: EmployeeFilter.values.map((filter) {
        final selected = filter == activeFilter;
        return ChoiceChip(
          key: Key('filter_chip_${filter.name}'),
          label: Text(
            filter.label,
            style: TextStyle(
              fontFamily: LedgerFonts.body,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? LedgerColors.background : LedgerColors.ink,
            ),
          ),
          selected: selected,
          showCheckmark: false,
          backgroundColor: LedgerColors.cardSurface,
          selectedColor: LedgerColors.ink,
          side: BorderSide(
            color: selected ? LedgerColors.ink : LedgerColors.cardBorder,
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          onSelected: (_) => onFilterChanged(filter),
        );
      }).toList(),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 760) {
          return Row(
            children: [
              SizedBox(width: 320, child: searchField),
              const SizedBox(width: 16),
              Expanded(child: Align(alignment: Alignment.centerRight, child: chips)),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            searchField,
            const SizedBox(height: 12),
            chips,
          ],
        );
      },
    );
  }
}
