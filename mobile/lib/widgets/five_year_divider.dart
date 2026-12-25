import 'package:flutter/material.dart';

import '../models/employee.dart';
import '../theme/ledger_theme.dart';

/// Full-width black divider band marking today minus 5 years.
class FiveYearDivider extends StatelessWidget {
  const FiveYearDivider({super.key, required this.cutoffDate});

  final String cutoffDate;

  @override
  Widget build(BuildContext context) {
    final formattedCutoff = Employee.formatIsoDateLabel(
      cutoffDate,
      uppercase: true,
    );

    return Container(
      key: const Key('five_year_divider'),
      width: double.infinity,
      color: LedgerColors.ink,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        children: [
          const CustomPaint(
            size: Size(7, 6),
            painter: _UpTrianglePainter(color: LedgerColors.surface),
          ),
          const SizedBox(width: 7),
          const Expanded(
            child: Text(
              'MORE THAN 5 YEARS',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: LedgerFonts.mono,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.6,
                color: LedgerColors.surface,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formattedCutoff,
            style: const TextStyle(
              fontFamily: LedgerFonts.mono,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: LedgerColors.surface,
            ),
          ),
        ],
      ),
    );
  }
}

class _UpTrianglePainter extends CustomPainter {
  const _UpTrianglePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _UpTrianglePainter oldDelegate) =>
      oldDelegate.color != color;
}
