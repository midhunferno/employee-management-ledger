import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';

/// Flat full-bleed ledger row matching the "five-year line" design.
///
/// Row background fills green ONLY when the backend returns `is_highlighted == true`.
class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.index,
    required this.cutoffDate,
    required this.onTap,
    this.showBottomBorder = true,
  });

  final Employee employee;
  final int index;
  final String cutoffDate;
  final VoidCallback onTap;
  final bool showBottomBorder;

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isHighlighted;
    final active = employee.isActive;

    final rowBg = highlighted ? LedgerColors.veteranFill : LedgerColors.surface;
    final dividerColor = highlighted
        ? LedgerColors.veteranDivider
        : LedgerColors.hairline;

    final avatarBg = highlighted
        ? const Color(0x26FFFFFF)
        : LedgerColors.subtleSurface;
    final avatarBorder = highlighted
        ? LedgerColors.surface
        : (active ? LedgerColors.ink : LedgerColors.border);
    final avatarFg = highlighted
        ? LedgerColors.surface
        : (active ? LedgerColors.ink : LedgerColors.inactiveInk);
    final nameColor = highlighted
        ? LedgerColors.surface
        : (active ? LedgerColors.ink : LedgerColors.inactiveInk);
    final subtitleColor = highlighted
        ? LedgerColors.veteranSubtitle
        : LedgerColors.secondaryInk;
    final tenureColor = highlighted
        ? LedgerColors.surface
        : (active ? LedgerColors.ink : LedgerColors.inactiveInk);

    final row = Material(
      color: rowBg,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            border: showBottomBorder
                ? Border(
                    bottom: BorderSide(color: dividerColor, width: 1),
                  )
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                key: Key('employee_avatar_${employee.id}'),
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: avatarBg,
                  border: Border.all(
                    color: avatarBorder,
                    width: highlighted || active ? 1.5 : 1.0,
                  ),
                ),
                child: Text(
                  employee.initials,
                  style: TextStyle(
                    fontFamily: LedgerFonts.display,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: avatarFg,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      employee.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: LedgerFonts.display,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                        height: 1.18,
                        letterSpacing: -0.2,
                        color: nameColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      employee.ledgerSubtitle(cutoffDate: cutoffDate),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: LedgerFonts.mono,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                        color: subtitleColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    employee.tenureLabel,
                    style: TextStyle(
                      fontFamily: LedgerFonts.mono,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: tenureColor,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    key: Key('employee_status_${employee.id}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2.5,
                    ),
                    decoration: BoxDecoration(
                      color: highlighted
                          ? LedgerColors.surface
                          : (active
                              ? LedgerColors.ink
                              : LedgerColors.subtleSurface),
                      border: active
                          ? null
                          : Border.all(color: LedgerColors.border),
                    ),
                    child: Text(
                      employee.statusLabel,
                      style: TextStyle(
                        fontFamily: LedgerFonts.mono,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                        color: highlighted
                            ? LedgerColors.veteranFill
                            : (active
                                ? LedgerColors.surface
                                : LedgerColors.secondaryInk),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return _RowEntrance(index: index, child: row);
  }
}

class _RowEntrance extends StatefulWidget {
  const _RowEntrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_RowEntrance> createState() => _RowEntranceState();
}

class _RowEntranceState extends State<_RowEntrance> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index.clamp(0, 8)) * 30;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (delayMs == 0) {
        if (mounted) {
          setState(() => _visible = true);
        }
        return;
      }
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) {
          setState(() => _visible = true);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: widget.child,
    );
  }
}
