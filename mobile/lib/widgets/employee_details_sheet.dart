import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';
import 'tenure_ring_avatar.dart';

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

    final tenureBoxBg = highlighted
        ? LedgerColors.veteranSurface
        : (active ? LedgerColors.cardSurface : LedgerColors.inactiveSurface);
    final tenureBoxBorder = highlighted
        ? LedgerColors.veteranAccent
        : (active ? LedgerColors.cardBorder : LedgerColors.inactiveBorder);
    final tenureColor = highlighted
        ? LedgerColors.veteranAccent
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
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFC6C0B4),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Center(
              child: TenureRingAvatar(
                initials: employee.initials,
                progress: employee.tenureRingProgress,
                isHighlighted: highlighted,
                size: 88,
                strokeWidth: 5.5,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              employee.name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: LedgerFonts.heading,
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: LedgerColors.ink,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${employee.designation} · ${employee.department}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: LedgerFonts.body,
                fontSize: 13.5,
                color: LedgerColors.secondaryInk,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: highlighted
                  ? Container(
                      key: Key('sheet_veteran_badge_${employee.id}'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: LedgerColors.veteranAccent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star_rounded, size: 15, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            '5+ Year Veteran',
                            style: TextStyle(
                              fontFamily: LedgerFonts.body,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? LedgerColors.activePillBg
                            : LedgerColors.inactivePillBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        employee.statusLabel,
                        style: TextStyle(
                          fontFamily: LedgerFonts.body,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: active
                              ? LedgerColors.ink
                              : LedgerColors.secondaryInk,
                        ),
                      ),
                    ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              decoration: BoxDecoration(
                color: tenureBoxBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: tenureBoxBorder,
                  width: highlighted ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                children: [
                  Text(
                    employee.tenureLabel,
                    style: TextStyle(
                      fontFamily: LedgerFonts.heading,
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                      color: tenureColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'with the organisation',
                    style: TextStyle(
                      fontFamily: LedgerFonts.body,
                      fontSize: 13.5,
                      color: LedgerColors.ink,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: LedgerColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: LedgerColors.cardBorder),
              ),
              child: Column(
                children: [
                  _DetailRow(label: 'Email', value: employee.email),
                  const Divider(height: 1, thickness: 1, color: LedgerColors.divider),
                  _DetailRow(label: 'Joined', value: employee.formattedJoiningDate),
                  const Divider(height: 1, thickness: 1, color: LedgerColors.divider),
                  _DetailRow(label: 'Status', value: employee.statusLabel),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      key: Key('sheet_edit_employee_${employee.id}'),
                      onPressed: onEdit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: LedgerColors.headerNavy,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.body,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Edit'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      key: Key('sheet_delete_employee_${employee.id}'),
                      onPressed: onDelete,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: LedgerColors.destructiveSoftBg,
                        foregroundColor: LedgerColors.destructive,
                        side: const BorderSide(
                          color: LedgerColors.destructive,
                          width: 1.4,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        textStyle: const TextStyle(
                          fontFamily: LedgerFonts.body,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      child: const Text('Delete'),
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: LedgerFonts.body,
              fontSize: 13.5,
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
                fontFamily: LedgerFonts.body,
                fontSize: 13.5,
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
