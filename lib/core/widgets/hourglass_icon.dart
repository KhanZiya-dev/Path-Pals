import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Small flat outlined hourglass shown on unclaimed key levels (`5, 10, ..., 60`)
/// with no countdown digits (PRD 3.9).
class HourglassIcon extends StatelessWidget {
  const HourglassIcon({
    super.key,
    this.size = 28,
    this.active = true,
  });

  final double size;

  /// When `true`, sand is mango (`#FFB000`); when time has passed, muted grey.
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: active ? 'Key timer active' : 'Key time passed',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _HourglassPainter(
            sandColor: active ? AppColors.primary : AppColors.lockedSurface,
          ),
        ),
      ),
    );
  }
}

class _HourglassPainter extends CustomPainter {
  const _HourglassPainter({required this.sandColor});

  final Color sandColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final strokeW = (s * 0.09).clamp(1.8, 2.8);
    final outline = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Glass body
    final glass = Path()
      ..moveTo(s * 0.24, s * 0.16)
      ..lineTo(s * 0.76, s * 0.16)
      ..lineTo(s * 0.56, s * 0.50)
      ..lineTo(s * 0.76, s * 0.84)
      ..lineTo(s * 0.24, s * 0.84)
      ..lineTo(s * 0.44, s * 0.50)
      ..close();
    canvas.drawPath(glass, Paint()..color = AppColors.surface);

    // Sand fill (top & bottom bulbs, flat solid color)
    final topSand = Path()
      ..moveTo(s * 0.34, s * 0.30)
      ..lineTo(s * 0.66, s * 0.30)
      ..lineTo(s * 0.50, s * 0.48)
      ..close();
    final bottomSand = Path()
      ..moveTo(s * 0.50, s * 0.60)
      ..lineTo(s * 0.70, s * 0.82)
      ..lineTo(s * 0.30, s * 0.82)
      ..close();
    final sandPaint = Paint()..color = sandColor;
    canvas.drawPath(topSand, sandPaint);
    canvas.drawPath(bottomSand, sandPaint);

    canvas.drawPath(glass, outline);

    // Wooden end caps
    final capPaint = Paint()..color = AppColors.woodSign;
    final topCap = RRect.fromRectAndRadius(
      Rect.fromLTRB(s * 0.16, s * 0.08, s * 0.84, s * 0.18),
      Radius.circular(s * 0.04),
    );
    final bottomCap = RRect.fromRectAndRadius(
      Rect.fromLTRB(s * 0.16, s * 0.82, s * 0.84, s * 0.92),
      Radius.circular(s * 0.04),
    );
    canvas.drawRRect(topCap, capPaint);
    canvas.drawRRect(topCap, outline);
    canvas.drawRRect(bottomCap, capPaint);
    canvas.drawRRect(bottomCap, outline);
  }

  @override
  bool shouldRepaint(covariant _HourglassPainter oldDelegate) =>
      oldDelegate.sandColor != sandColor;
}
