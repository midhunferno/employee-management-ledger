import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

class LedgerHeader extends StatelessWidget {
  const LedgerHeader({
    super.key,
    required this.totalCount,
    required this.activeCount,
    required this.veteranCount,
    required this.onAddEmployee,
  });

  final int totalCount;
  final int activeCount;
  final int veteranCount;
  final VoidCallback onAddEmployee;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 520;

        final titleBlock = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tenure Ledger',
              style: TextStyle(
                fontFamily: LedgerFonts.heading,
                fontSize: isCompact ? 28 : 34,
                fontWeight: FontWeight.w700,
                height: 1.1,
                letterSpacing: -0.8,
                color: LedgerColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Employee roster & 5-year service milestones',
              style: TextStyle(
                fontFamily: LedgerFonts.body,
                fontSize: 14,
                height: 1.35,
                color: LedgerColors.secondaryInk,
              ),
            ),
          ],
        );

        final addButton = ElevatedButton.icon(
          key: const Key('add_employee_button'),
          onPressed: onAddEmployee,
          icon: const Icon(Icons.add, size: 18),
          label: const Text(
            'Add Employee',
            style: TextStyle(
              fontFamily: LedgerFonts.body,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: LedgerColors.ink,
            foregroundColor: LedgerColors.background,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isCompact) ...[
              titleBlock,
              const SizedBox(height: 14),
              SizedBox(width: double.infinity, child: addButton),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: titleBlock),
                  const SizedBox(width: 16),
                  addButton,
                ],
              ),
            const SizedBox(height: 20),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _StatTile(
                      key: const Key('kpi_total'),
                      label: 'Total',
                      value: totalCount,
                      isCompact: isCompact,
                    ),
                  ),
                  SizedBox(width: isCompact ? 8 : 14),
                  Expanded(
                    child: _StatTile(
                      key: const Key('kpi_active'),
                      label: 'Active',
                      value: activeCount,
                      isCompact: isCompact,
                    ),
                  ),
                  SizedBox(width: isCompact ? 8 : 14),
                  Expanded(
                    child: _StatTile(
                      key: const Key('kpi_veterans'),
                      label: '5+ Year Veterans',
                      value: veteranCount,
                      isCompact: isCompact,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.isCompact,
  });

  final String label;
  final int value;
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 12 : 20,
        vertical: isCompact ? 12 : 16,
      ),
      decoration: BoxDecoration(
        color: LedgerColors.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: LedgerColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A14213D),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontFamily: LedgerFonts.heading,
              fontSize: isCompact ? 26 : 34,
              fontWeight: FontWeight.w700,
              height: 1.05,
              color: LedgerColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: LedgerFonts.body,
              fontSize: isCompact ? 11.5 : 13,
              fontWeight: FontWeight.w500,
              height: 1.25,
              color: LedgerColors.secondaryInk,
            ),
          ),
        ],
      ),
    );
  }
}
