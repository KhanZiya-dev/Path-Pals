import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Flat tilted wooden signboard with subtle plank grain lines and corner pegs
/// (thick `#14213D` outline, hard bottom shadow, zero gradients).
class WoodBanner extends StatelessWidget {
  const WoodBanner({
    super.key,
    required this.title,
    this.fontSize = 40,
    this.angle = -0.04,
    this.padding = const EdgeInsets.symmetric(
      horizontal: 24,
      vertical: 10,
    ),
  });

  final String title;
  final double fontSize;
  final double angle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.woodSign,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(30),
            bottomRight: Radius.circular(26),
            bottomLeft: Radius.circular(32),
          ),
          border: Border.all(color: AppColors.outline, width: 4),
          boxShadow: const [
            BoxShadow(
              color: AppColors.buttonShadow,
              offset: Offset(0, 8),
              blurRadius: 0,
            ),
          ],
        ),
        child: CustomPaint(
          painter: _WoodPlankDetailPainter(),
          child: Padding(
            padding: padding,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: fontSize,
                height: 0.96,
                color: AppColors.surface,
                shadows: const [
                  Shadow(
                    color: AppColors.outline,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WoodPlankDetailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grain = Paint()
      ..color = AppColors.woodDark.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(16, size.height * 0.24),
      Offset(size.width * 0.40, size.height * 0.24),
      grain,
    );
    canvas.drawLine(
      Offset(size.width * 0.56, size.height * 0.78),
      Offset(size.width - 16, size.height * 0.78),
      grain,
    );

    // Flat wooden board nail dots
    final nailFill = Paint()..color = AppColors.outline;
    const r = 3.2;
    canvas.drawCircle(Offset(14, size.height * 0.5), r, nailFill);
    canvas.drawCircle(Offset(size.width - 14, size.height * 0.5), r, nailFill);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
