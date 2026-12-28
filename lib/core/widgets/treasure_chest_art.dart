import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'coin_chip.dart';
import 'key_chip.dart';

/// Exact open wooden treasure chest bursting with 8 coins + blue key
/// from `Chest.dc.html` in `Path Pals screens-project.zip`.
class TreasureChestArt extends StatelessWidget {
  const TreasureChestArt({
    super.key,
    required this.size,
  });

  final double size;

  @override
  Widget build(BuildContext context) {
    final w = size;
    final h = size * 1.05;
    final sx = w / 340.0;
    final sy = h / 370.0;

    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Chest base SVG (coordinates translated from Chest.dc.html origin -25, -210)
          Positioned.fill(
            child: CustomPaint(painter: _OpenChestPainter()),
          ),
          // 8 bursting coins matching Chest.dc.html positions
          _coin(45, 30, 40, sx, sy),
          _coin(157, 0, 36, sx, sy),
          _coin(275, 22, 48, sx, sy),
          _coin(85, 168, 56, sx, sy),
          _coin(135, 152, 66, sx, sy),
          _coin(193, 170, 54, sx, sy),
          _coin(19, 325, 44, sx, sy),
          _coin(279, 338, 52, sx, sy),
          // Sky-blue key emblem on front
          Positioned(
            left: 147 * sx,
            top: 256 * sy,
            child: KeyIcon(size: 56 * sx),
          ),
        ],
      ),
    );
  }

  Widget _coin(double x, double y, double d, double sx, double sy) => Positioned(
        left: x * sx,
        top: y * sy,
        child: CoinIcon(size: d * sx),
      );
}

class _OpenChestPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 340.0;
    final sy = size.height / 370.0;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.translate(-25, -210);

    final stroke = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Open lid
    final lid = Path()
      ..moveTo(82, 370)
      ..quadraticBezierTo(90, 270, 195, 266)
      ..quadraticBezierTo(300, 270, 308, 370)
      ..lineTo(288, 400)
      ..lineTo(102, 400)
      ..close();
    canvas.drawPath(lid, Paint()..color = AppColors.woodDark);
    canvas.drawPath(lid, stroke);

    // Chest box body
    final body = Path()
      ..moveTo(90, 410)
      ..lineTo(300, 410)
      ..lineTo(300, 560)
      ..quadraticBezierTo(195, 580, 90, 560)
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.woodSign);
    canvas.drawPath(body, stroke);

    // Wood slat lines
    final slats = Path()
      ..moveTo(90, 450)
      ..lineTo(300, 450)
      ..moveTo(130, 410)
      ..lineTo(130, 568)
      ..moveTo(260, 410)
      ..lineTo(260, 568);
    canvas.drawPath(slats, stroke);

    // Dark open rim cavity
    const rim = Rect.fromLTWH(90, 382, 210, 56);
    canvas.drawOval(rim, Paint()..color = AppColors.outline);
    canvas.drawOval(rim, stroke);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
