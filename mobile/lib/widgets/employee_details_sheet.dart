import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';

/// Modal bottom sheet displaying an employee's full details and Edit/Delete actions.
class EmployeeDetailsSheet extends StatelessWidget {
  const EmployeeDetailsSheet({
    super.key,
    required this.employee,
    required this.onEdit,
    required this.onDelete,
  });

  final Employee employee;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isHighlighted;
    final active = employee.isActive;

    final badgeBg = highlighted ? LedgerColors.veteranFill : LedgerColors.subtleSurface;
    final badgeFg = highlighted
        ? LedgerColors.surface
        : (active ? LedgerColors.ink : LedgerColors.secondaryInk);
    final tenureBoxBg =
        highlighted ? LedgerColors.veteranTint : LedgerColors.subtleSurface;
    final tenureBoxBorder =
        highlighted ? LedgerColors.veteranFill : LedgerColors.border;
    final tenureColor = highlighted
        ? LedgerColors.veteranFill
        : (active ? LedgerColors.ink : LedgerColors.inactiveInk);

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
            const SizedBox(height: 22),
            Center(
              child: Container(
                width: 72,
                height: 72,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: highlighted ? LedgerColors.veteranFill : LedgerColors.subtleSurface,
                  border: Border.all(
                    color: highlighted ? LedgerColors.veteranFill : LedgerColors.ink,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  employee.initials,
                  style: TextStyle(
                    fontFamily: LedgerFonts.display,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: highlighted ? LedgerColors.surface : LedgerColors.ink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              employee.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: LedgerFonts.display,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: LedgerColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${employee.designation} · ${employee.department}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 12.5,
                color: LedgerColors.secondaryInk,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Container(
                key: highlighted ? Key('sheet_veteran_badge_${employee.id}') : null,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                color: badgeBg,
                child: Text(
                  highlighted ? '5+ Year Veteran' : employee.statusLabel,
                  style: TextStyle(
                    fontFamily: LedgerFonts.mono,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: badgeFg,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: tenureBoxBg,
                border: Border.all(
                  color: tenureBoxBorder,
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    employee.tenureLabel,
                    style: TextStyle(
                      fontFamily: LedgerFonts.display,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      color: tenureColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'with the organisation',
                    style: TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 12,
                      color: LedgerColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: LedgerColors.surface,
                border: Border.all(color: LedgerColors.hairline),
              ),
              child: Column(
                children: [
                  _DetailRow(label: 'Email', value: employee.email),
                  const Divider(height: 1, thickness: 1, color: LedgerColors.hairline),
                  _DetailRow(label: 'Joined', value: employee.formattedJoiningDate),
                  const Divider(height: 1, thickness: 1, color: LedgerColors.hairline),
                  _DetailRow(label: 'Status', value: employee.statusLabel),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      key: Key('sheet_edit_employee_${employee.id}'),
                      onPressed: onEdit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.ink,
                        foregroundColor: LedgerColors.surface,
                        elevation: 0,
                        shape: const RoundedRectangleBorder(),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('EDIT'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      key: Key('sheet_delete_employee_${employee.id}'),
                      onPressed: onDelete,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: LedgerColors.destructiveSoftBg,
                        foregroundColor: LedgerColors.destructive,
                        side: const BorderSide(
                          color: LedgerColors.destructive,
                          width: 1.5,
                        ),
                        shape: const RoundedRectangleBorder(),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.mono,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      child: const Text('DELETE'),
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

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: LedgerFonts.mono,
              fontSize: 12,
              color: LedgerColors.secondaryInk,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: LedgerColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
