import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

/// Sleek horizontal 0–10y tenure progress bar with a vertical marker at 5 years.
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
        : LedgerColors.slateAccent;
    final trackColor =
        isHighlighted ? LedgerColors.veteranTrack : LedgerColors.neutralTrack;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final clampedProgress = progress.clamp(0.0, 1.0);

    return SizedBox(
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
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 6,
                    width: width,
                    decoration: BoxDecoration(
                      color: trackColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Container(
                    height: 6,
                    width: fillWidth,
                    decoration: BoxDecoration(
                      color: fillColor,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  Positioned(
                    left: markerX - 1,
                    child: Semantics(
                      label: '5-year milestone marker',
                      child: Container(
                        width: 2,
                        height: 14,
                        decoration: BoxDecoration(
                          color: LedgerColors.neutralMarker,
                          borderRadius: BorderRadius.circular(1),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
