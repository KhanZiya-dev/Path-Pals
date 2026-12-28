import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Exact jungle sky, leaves, hill, optional sun, winding path, and confetti
/// backdrop ported from `Path Pals screens-project.zip`.
class JungleBackground extends StatelessWidget {
  const JungleBackground({
    super.key,
    required this.child,
    this.showSun = false,
    this.showLeaves = true,
    this.showHill = true,
    this.hillTopFraction = 0.76,
    this.showHomePath = false,
    this.showWinConfetti = false,
    this.backgroundColor = AppColors.skyBackground,
  });

  final Widget child;
  final bool showSun;
  final bool showLeaves;
  final bool showHill;
  final double hillTopFraction;
  final bool showHomePath;
  final bool showWinConfetti;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _JungleBackdropPainter(
                showSun: showSun,
                showLeaves: showLeaves,
                showHill: showHill,
                hillTopFraction: hillTopFraction,
                showHomePath: showHomePath,
                showWinConfetti: showWinConfetti,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _JungleBackdropPainter extends CustomPainter {
  const _JungleBackdropPainter({
    required this.showSun,
    required this.showLeaves,
    required this.showHill,
    required this.hillTopFraction,
    required this.showHomePath,
    required this.showWinConfetti,
  });

  final bool showSun;
  final bool showLeaves;
  final bool showHill;
  final double hillTopFraction;
  final bool showHomePath;
  final bool showWinConfetti;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 390.0;
    final sy = size.height / 844.0;

    if (showSun) {
      canvas.drawCircle(
        Offset(322 * sx, 78 * sy),
        38 * math.min(sx, sy),
        Paint()..color = AppColors.primary,
      );
    }

    if (showHill) {
      final topY = size.height * hillTopFraction;
      final hill = Path()
        ..moveTo(0, topY)
        ..cubicTo(
          size.width * 0.23,
          topY - 46 * sy,
          size.width * 0.44,
          topY + 34 * sy,
          size.width * 0.67,
          topY - 10 * sy,
        )
        ..cubicTo(
          size.width * 0.85,
          topY - 46 * sy,
          size.width * 0.94,
          topY - 40 * sy,
          size.width,
          topY - 24 * sy,
        )
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close();
      canvas.drawPath(hill, Paint()..color = AppColors.secondary);
    }

    if (showHomePath) {
      final sandPaint = Paint()
        ..color = AppColors.sandPath
        ..style = PaintingStyle.stroke
        ..strokeWidth = 46 * sx
        ..strokeCap = StrokeCap.round;
      final trail = Path()
        ..moveTo(80 * sx, 500 * sy)
        ..cubicTo(
          330 * sx,
          530 * sy,
          40 * sx,
          610 * sy,
          220 * sx,
          645 * sy,
        )
        ..cubicTo(
          310 * sx,
          665 * sy,
          300 * sx,
          700 * sy,
          318 * sx,
          700 * sy,
        );
      canvas.drawPath(trail, sandPaint);

      final grassPaint = Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * sx
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final g1 = Path()
        ..moveTo(20 * sx, 690 * sy)
        ..lineTo(28 * sx, 668 * sy)
        ..lineTo(34 * sx, 688 * sy)
        ..lineTo(44 * sx, 670 * sy)
        ..lineTo(48 * sx, 692 * sy);
      final g2 = Path()
        ..moveTo(330 * sx, 500 * sy)
        ..lineTo(338 * sx, 478 * sy)
        ..lineTo(344 * sx, 498 * sy)
        ..lineTo(354 * sx, 480 * sy)
        ..lineTo(358 * sx, 502 * sy);
      canvas.drawPath(g1, grassPaint);
      canvas.drawPath(g2, grassPaint);
    }

    if (showLeaves) {
      _drawLeaf(
        canvas,
        Offset(-20 * sx, 40 * sy),
        35 * math.pi / 180,
        1.3 * sx,
        AppColors.forestDark,
      );
      _drawLeaf(
        canvas,
        Offset(-20 * sx, 120 * sy),
        -5 * math.pi / 180,
        1.0 * sx,
        AppColors.secondary,
      );
      _drawLeaf(
        canvas,
        Offset(410 * sx, 190 * sy),
        160 * math.pi / 180,
        1.2 * sx,
        AppColors.forestDark,
      );
      _drawLeaf(
        canvas,
        Offset(410 * sx, 250 * sy),
        200 * math.pi / 180,
        1.0 * sx,
        AppColors.secondary,
      );
    }

    if (showWinConfetti) {
      const pieces = <(double, double, double, Color)>[
        (40, 90, 30, AppColors.danger),
        (110, 50, -20, AppColors.surface),
        (200, 100, 45, AppColors.waterDeep),
        (300, 60, 15, AppColors.primary),
        (345, 170, -40, AppColors.danger),
        (30, 230, -35, AppColors.primary),
        (355, 330, 30, AppColors.surface),
        (25, 420, 20, AppColors.waterDeep),
      ];
      final outline = Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final (x, y, deg, color) in pieces) {
        canvas.save();
        canvas.translate(x * sx, y * sy);
        canvas.rotate(deg * math.pi / 180);
        final rect = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: 12 * sx, height: 22 * sx),
          const Radius.circular(3),
        );
        canvas.drawRRect(rect, Paint()..color = color);
        canvas.drawRRect(rect, outline);
        canvas.restore();
      }
    }
  }

  void _drawLeaf(
    Canvas canvas,
    Offset origin,
    double radians,
    double scale,
    Color fill,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(radians);
    canvas.scale(scale, scale);

    final leaf = Path()
      ..moveTo(0, 0)
      ..cubicTo(30, -34, 90, -30, 124, 0)
      ..cubicTo(90, 30, 30, 34, 0, 0)
      ..close();
    canvas.drawPath(leaf, Paint()..color = fill);
    canvas.drawPath(
      leaf,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawLine(
      const Offset(6, 0),
      const Offset(100, 0),
      Paint()
        ..color = AppColors.outline
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _JungleBackdropPainter oldDelegate) =>
      oldDelegate.showSun != showSun ||
      oldDelegate.showLeaves != showLeaves ||
      oldDelegate.showHill != showHill ||
      oldDelegate.hillTopFraction != hillTopFraction ||
      oldDelegate.showHomePath != showHomePath ||
      oldDelegate.showWinConfetti != showWinConfetti;
}
