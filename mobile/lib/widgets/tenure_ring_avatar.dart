import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/ledger_theme.dart';

/// Circular initials avatar framed by a tenure milestone ring.
///
/// Green ring is used exclusively when [isHighlighted] is `true`.
class TenureRingAvatar extends StatelessWidget {
  const TenureRingAvatar({
    super.key,
    required this.initials,
    required this.progress,
    required this.isHighlighted,
    this.size = 54,
    this.strokeWidth = 4.5,
    this.fontSize = 15,
  });

  final String initials;
  final double progress;
  final bool isHighlighted;
  final double size;
  final double strokeWidth;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final ringColor =
        isHighlighted ? LedgerColors.veteranAccent : LedgerColors.slateAccent;
    final trackColor =
        isHighlighted ? LedgerColors.veteranTrack : LedgerColors.ringTrackNeutral;

    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingAvatarPainter(
          progress: progress.clamp(0.0, 1.0),
          ringColor: ringColor,
          trackColor: trackColor,
          strokeWidth: strokeWidth,
        ),
        child: Padding(
          padding: EdgeInsets.all(strokeWidth + 2),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initials,
                style: TextStyle(
                  fontFamily: LedgerFonts.heading,
                  fontWeight: FontWeight.w700,
                  fontSize: fontSize,
                  color: LedgerColors.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingAvatarPainter extends CustomPainter {
  const _RingAvatarPainter({
    required this.progress,
    required this.ringColor,
    required this.trackColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color ringColor;
  final Color trackColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) {
      return;
    }

    final arcPaint = Paint()
      ..color = ringColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = progress >= 1.0 ? StrokeCap.butt : StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(rect, -math.pi / 2, sweepAngle, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _RingAvatarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.ringColor != ringColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
