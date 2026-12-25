import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

/// Horizontal 0–10y tenure progress bar with a clear marker at the 5-year point.
class TenureTimeline extends StatelessWidget {
  const TenureTimeline({
    super.key,
    required this.progress,
    required this.isHighlighted,
    required this.isActive,
  });

  final double progress;
  final bool isHighlighted;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final fillColor = isHighlighted
        ? LedgerColors.veteranAccent
        : (isActive ? LedgerColors.ink : LedgerColors.inactiveFill);
    final trackColor =
        isHighlighted ? LedgerColors.veteranTrack : LedgerColors.neutralTrack;
    final markerColor = isHighlighted
        ? LedgerColors.veteranDarkInk
        : LedgerColors.neutralMarker;

    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final clampedProgress = progress.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 14,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: disableAnimations ? clampedProgress : 0.0,
              end: clampedProgress,
            ),
            duration: disableAnimations
                ? Duration.zero
                : const Duration(milliseconds: 550),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final markerX = width * 0.5;
                  final fillWidth = (width * value).clamp(0.0, width);

                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerLeft,
                    children: [
                      // Background track
                      Container(
                        height: 6,
                        width: width,
                        decoration: BoxDecoration(
                          color: trackColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      // Animated fill
                      Container(
                        height: 6,
                        width: fillWidth,
                        decoration: BoxDecoration(
                          color: fillColor,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      // 5-year threshold tick marker
                      Positioned(
                        left: markerX - 1,
                        child: Container(
                          width: 2,
                          height: 14,
                          decoration: BoxDecoration(
                            color: markerColor,
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '0y',
              style: TextStyle(
                fontFamily: LedgerFonts.body,
                fontSize: 10.5,
                color: LedgerColors.secondaryInk,
              ),
            ),
            Text(
              '5y',
              style: TextStyle(
                fontFamily: LedgerFonts.heading,
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: LedgerColors.secondaryInk,
              ),
            ),
            Text(
              '10y+',
              style: TextStyle(
                fontFamily: LedgerFonts.body,
                fontSize: 10.5,
                color: LedgerColors.secondaryInk,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
