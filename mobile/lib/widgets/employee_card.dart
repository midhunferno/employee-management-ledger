import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';
import 'tenure_timeline.dart';

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.index,
    required this.onEdit,
    required this.onDelete,
    this.isDeleting = false,
  });

  final Employee employee;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isDeleting;

  @override
  Widget build(BuildContext context) {
    final highlighted = employee.isHighlighted;
    final active = employee.isActive;

    // Green is applied EXCLUSIVELY when backend marks `isHighlighted == true`.
    final cardColor = highlighted
        ? LedgerColors.veteranSurface
        : (active ? LedgerColors.cardSurface : LedgerColors.inactiveSurface);
    final borderColor = highlighted
        ? LedgerColors.veteranAccent
        : (active ? LedgerColors.cardBorder : LedgerColors.inactiveBorder);
    final borderWidth = highlighted ? 1.5 : 1.0;

    final avatarBg = highlighted
        ? LedgerColors.veteranAccent
        : (active ? LedgerColors.ink : LedgerColors.inactiveAvatarBg);
    final avatarFg = highlighted
        ? Colors.white
        : (active ? LedgerColors.background : LedgerColors.secondaryInk);

    final primaryText = highlighted
        ? LedgerColors.ink
        : (active ? LedgerColors.ink : LedgerColors.inactiveInk);
    final tenureTextColor =
        highlighted ? LedgerColors.veteranDarkInk : primaryText;
    final dividerColor =
        highlighted ? LedgerColors.veteranDivider : LedgerColors.divider;

    final cardContent = Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: highlighted
                ? const Color(0x141B7F4B)
                : const Color(0x0914213D),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: avatarBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      employee.initials,
                      style: TextStyle(
                        fontFamily: LedgerFonts.heading,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: avatarFg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: LedgerFonts.body,
                            fontWeight: FontWeight.w600,
                            fontSize: 15.5,
                            height: 1.25,
                            color: primaryText,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${employee.designation} · ${employee.department}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: LedgerFonts.body,
                            fontSize: 12.5,
                            height: 1.3,
                            color: LedgerColors.secondaryInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusLabel(
                    label: employee.statusLabel,
                    isActive: active,
                  ),
                ],
              ),
              if (highlighted) ...[
                const SizedBox(height: 12),
                Container(
                  key: Key('veteran_badge_${employee.id}'),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: LedgerColors.veteranAccent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.workspace_premium_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                      SizedBox(width: 5),
                      Text(
                        '5+ Year Veteran',
                        style: TextStyle(
                          fontFamily: LedgerFonts.body,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                employee.email,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: LedgerFonts.body,
                  fontSize: 12,
                  color: LedgerColors.secondaryInk,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Divider(height: 1, thickness: 1, color: dividerColor),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      'Joined ${employee.formattedJoiningDate}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: LedgerColors.secondaryInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    employee.tenureLabel,
                    style: TextStyle(
                      fontFamily: LedgerFonts.heading,
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: tenureTextColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TenureTimeline(
                progress: employee.timelineProgress,
                isHighlighted: highlighted,
                isActive: active,
              ),
              const SizedBox(height: 8),
              Divider(height: 1, thickness: 1, color: dividerColor),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    key: Key('edit_employee_${employee.id}'),
                    onPressed: isDeleting ? null : onEdit,
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: const Text('Edit'),
                    style: TextButton.styleFrom(
                      foregroundColor: LedgerColors.ink,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  TextButton.icon(
                    key: Key('delete_employee_${employee.id}'),
                    onPressed: isDeleting ? null : onDelete,
                    icon: isDeleting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: LedgerColors.secondaryInk,
                            ),
                          )
                        : const Icon(Icons.delete_outline, size: 16),
                    label: const Text('Delete'),
                    style: TextButton.styleFrom(
                      foregroundColor: LedgerColors.secondaryInk,
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontFamily: LedgerFonts.body,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    return _CardEntrance(index: index, child: cardContent);
  }
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({
    required this.label,
    required this.isActive,
  });

  final String label;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isActive ? LedgerColors.activePillBg : LedgerColors.inactivePillBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: LedgerFonts.body,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isActive ? LedgerColors.ink : LedgerColors.secondaryInk,
        ),
      ),
    );
  }
}

class _CardEntrance extends StatefulWidget {
  const _CardEntrance({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_CardEntrance> createState() => _CardEntranceState();
}

class _CardEntranceState extends State<_CardEntrance> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index.clamp(0, 8)) * 35;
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
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}
