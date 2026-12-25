import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

class LedgerHeader extends StatelessWidget {
  const LedgerHeader({
    super.key,
    required this.totalCount,
    required this.activeCount,
    required this.veteranCount,
  });

  final int totalCount;
  final int activeCount;
  final int veteranCount;

  @override
  Widget build(BuildContext context) {
    final ratio = totalCount == 0 ? 0.0 : (veteranCount / totalCount).clamp(0.0, 1.0);
    final percentage = totalCount == 0 ? 0 : ((veteranCount / totalCount) * 100).round();

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: LedgerColors.headerNavy,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth >= 700 ? 28.0 : 20.0;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    20,
                    horizontalPadding,
                    22,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tenure Ledger',
                        style: TextStyle(
                          fontFamily: LedgerFonts.heading,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.end,
                                  spacing: 8,
                                  children: [
                                    Text(
                                      '$veteranCount',
                                      key: const Key('kpi_veterans'),
                                      style: const TextStyle(
                                        fontFamily: LedgerFonts.heading,
                                        fontSize: 48,
                                        fontWeight: FontWeight.w700,
                                        height: 1.0,
                                        color: Colors.white,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 6),
                                      child: Text(
                                        'of $totalCount',
                                        style: const TextStyle(
                                          fontFamily: LedgerFonts.heading,
                                          fontSize: 22,
                                          fontWeight: FontWeight.w600,
                                          height: 1.0,
                                          color: LedgerColors.headerMutedText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  '5+ year veterans',
                                  style: TextStyle(
                                    fontFamily: LedgerFonts.body,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFFE7EDF6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          _PercentageRing(
                            ratio: ratio,
                            percentage: percentage,
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Divider(
                        height: 1,
                        thickness: 1,
                        color: LedgerColors.headerDivider,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 22,
                        runSpacing: 6,
                        children: [
                          _InlineStat(
                            key: const Key('kpi_total'),
                            value: totalCount,
                            label: 'total',
                          ),
                          _InlineStat(
                            key: const Key('kpi_active'),
                            value: activeCount,
                            label: 'active',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _InlineStat extends StatelessWidget {
  const _InlineStat({
    super.key,
    required this.value,
    required this.label,
  });

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$value',
          style: const TextStyle(
            fontFamily: LedgerFonts.heading,
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontFamily: LedgerFonts.body,
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: LedgerColors.headerMutedText,
          ),
        ),
      ],
    );
  }
}

class _PercentageRing extends StatelessWidget {
  const _PercentageRing({
    required this.ratio,
    required this.percentage,
  });

  final double ratio;
  final int percentage;

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.disableAnimationsOf(context);

    return SizedBox(
      width: 92,
      height: 92,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(
          begin: disableAnimations ? ratio : 0.0,
          end: ratio,
        ),
        duration: disableAnimations
            ? Duration.zero
            : const Duration(milliseconds: 650),
        curve: Curves.easeOutCubic,
        builder: (context, animatedRatio, _) {
          return CustomPaint(
            painter: _HeaderRingPainter(progress: animatedRatio),
            child: Center(
              child: Text(
                '$percentage%',
                key: const Key('kpi_veteran_percent'),
                style: const TextStyle(
                  fontFamily: LedgerFonts.heading,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderRingPainter extends CustomPainter {
  const _HeaderRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 11.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = LedgerColors.headerRingTrack
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) {
      return;
    }

    final arcPaint = Paint()
      ..color = LedgerColors.headerRingAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = progress >= 1.0 ? StrokeCap.butt : StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _HeaderRingPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
