import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';
import 'tenure_ring_avatar.dart';
import 'tenure_timeline.dart';

class EmployeeCard extends StatelessWidget {
  const EmployeeCard({
    super.key,
    required this.employee,
    required this.index,
    required this.onTap,
  });

  final Employee employee;
  final int index;
  final VoidCallback onTap;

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

    final tenureColor =
        highlighted ? LedgerColors.veteranAccent : LedgerColors.ink;

    final cardContent = DecoratedBox(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: [
          BoxShadow(
            color: highlighted
                ? const Color(0x141B7F4B)
                : const Color(0x0B14213D),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    TenureRingAvatar(
                      initials: employee.initials,
                      progress: employee.tenureRingProgress,
                      isHighlighted: highlighted,
                      size: 54,
                      strokeWidth: 4.5,
                      fontSize: 15,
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
                            style: const TextStyle(
                              fontFamily: LedgerFonts.body,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              height: 1.2,
                              color: LedgerColors.ink,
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
                    const SizedBox(width: 10),
                    Text(
                      employee.tenureLabel,
                      style: TextStyle(
                        fontFamily: LedgerFonts.heading,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: tenureColor,
                      ),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 12),
                    TenureTimeline(
                      progress: employee.timelineProgress,
                      isHighlighted: highlighted,
                      isActive: active,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            employee.tenureCaption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: LedgerFonts.body,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: LedgerColors.secondaryInk,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        if (highlighted)
                          Container(
                            key: Key('veteran_badge_${employee.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: LedgerColors.veteranAccent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Colors.white,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Veteran',
                                  style: TextStyle(
                                    fontFamily: LedgerFonts.body,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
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
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: active
                                    ? LedgerColors.ink
                                    : LedgerColors.secondaryInk,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return _CardEntrance(index: index, child: cardContent);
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
