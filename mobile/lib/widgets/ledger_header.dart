import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

class LedgerHeader extends StatelessWidget {
  const LedgerHeader({
    super.key,
    required this.totalCount,
    required this.veteranCount,
    required this.onAddEmployee,
    this.onLogout,
  });

  final int totalCount;
  final int veteranCount;
  final VoidCallback onAddEmployee;
  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'TENURE LEDGER',
                  style: TextStyle(
                    fontFamily: LedgerFonts.mono,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 1.0,
                    color: LedgerColors.ink,
                  ),
                ),
              ),
              if (onLogout != null) ...[
                TextButton(
                  key: const Key('logout_button'),
                  onPressed: onLogout,
                  style: TextButton.styleFrom(
                    foregroundColor: LedgerColors.secondaryInk,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    minimumSize: const Size(0, 42),
                    textStyle: const TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  child: const Text('LOG OUT'),
                ),
                const SizedBox(width: 6),
              ],
              Material(
                color: LedgerColors.surface,
                shape: const RoundedRectangleBorder(
                  side: BorderSide(color: LedgerColors.ink, width: 1.5),
                ),
                child: InkWell(
                  key: const Key('add_employee_button'),
                  onTap: onAddEmployee,
                  child: const SizedBox(
                    width: 42,
                    height: 42,
                    child: Icon(
                      Icons.add,
                      size: 22,
                      color: LedgerColors.ink,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Semantics(
            label: '$veteranCount of $totalCount have crossed the five-year line.',
            child: LayoutBuilder(
              builder: (context, constraints) {
                final fontSize = constraints.maxWidth < 360 ? 29.0 : 34.0;
                return RichText(
                  key: const Key('kpi_veterans'),
                  text: TextSpan(
                    style: TextStyle(
                      fontFamily: LedgerFonts.display,
                      fontSize: fontSize,
                      fontWeight: FontWeight.w800,
                      height: 1.06,
                      letterSpacing: -0.9,
                      color: LedgerColors.ink,
                    ),
                    children: [
                      TextSpan(
                        text: '$veteranCount of $totalCount',
                        style: const TextStyle(color: LedgerColors.veteranFill),
                      ),
                      const TextSpan(text: ' have crossed the five-year line.'),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
