import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';

/// World backdrop palettes matching Assets List 7 (Jungle, Pond, Garden).
enum WorldBackgroundTheme { home, jungle, pond, garden }

/// Gradient sky backdrop with drifting clouds and world-specific cartoon scenery.
class CartoonSkyBackground extends StatefulWidget {
  const CartoonSkyBackground({
    super.key,
    required this.child,
    this.showHills = true,
    this.worldTheme = WorldBackgroundTheme.home,
  });

  final Widget child;
  final bool showHills;
  final WorldBackgroundTheme worldTheme;

  @override
  State<CartoonSkyBackground> createState() => _CartoonSkyBackgroundState();
}

class _CartoonSkyBackgroundState extends State<CartoonSkyBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _cloudController;

  @override
  void initState() {
    super.initState();
    _cloudController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() {
    _cloudController.dispose();
    super.dispose();
  }

  List<Color> _gradientColors() => switch (widget.worldTheme) {
        WorldBackgroundTheme.home => const [
            AppColors.skyBackground,
            Color(0xFFBDE6FF),
          ],
        WorldBackgroundTheme.jungle => const [
            AppColors.skyBackground,
            Color(0xFFC5F0D2),
          ],
        WorldBackgroundTheme.pond => const [
            Color(0xFF7FD5FF),
            Color(0xFFB3EEFF),
          ],
        WorldBackgroundTheme.garden => const [
            Color(0xFF8FD3FE),
            Color(0xFFFFF4C7),
          ],
      };

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: _gradientColors(),
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _cloudController,
              builder: (context, _) {
                return CustomPaint(
                  painter: _SkyBackdropPainter(
                    progress: _cloudController.value,
                    showHills: widget.showHills,
                    worldTheme: widget.worldTheme,
                  ),
                );
              },
            ),
          ),
        ),
        Positioned.fill(child: widget.child),
      ],
    );
  }
}

class _SkyBackdropPainter extends CustomPainter {
  const _SkyBackdropPainter({
    required this.progress,
    required this.showHills,
    required this.worldTheme,
  });

  final double progress;
  final bool showHills;
  final WorldBackgroundTheme worldTheme;

  @override
  void paint(Canvas canvas, Size size) {
    _drawCloud(
      canvas,
      size,
      baseX: -0.2 + progress * 1.4,
      y: size.height * 0.14,
      scale: 1.0,
    );
    _drawCloud(
      canvas,
      size,
      baseX: ((0.45 + progress) % 1.4) - 0.2,
      y: size.height * 0.26,
      scale: 0.78,
    );
    _drawCloud(
      canvas,
      size,
      baseX: ((0.85 + progress * 0.7) % 1.4) - 0.2,
      y: size.height * 0.08,
      scale: 0.65,
    );

    if (showHills) {
      _drawWorldBottomScenery(canvas, size);
    }
  }

  void _drawCloud(
    Canvas canvas,
    Size size, {
    required double baseX,
    required double y,
    required double scale,
  }) {
    final centerX = baseX * size.width;
    final fillPaint = Paint()
      ..color = AppColors.surface.withValues(alpha: 0.90)
      ..style = PaintingStyle.fill;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(centerX, y + 8 * scale),
            width: 88 * scale,
            height: 30 * scale,
          ),
          Radius.circular(15 * scale),
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(centerX - 18 * scale, y - 2 * scale),
          radius: 18 * scale,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(centerX + 4 * scale, y - 10 * scale),
          radius: 24 * scale,
        ),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(centerX + 24 * scale, y + 1 * scale),
          radius: 16 * scale,
        ),
      );

    canvas.drawPath(path, fillPaint);
  }

  void _drawWorldBottomScenery(Canvas canvas, Size size) {
    final hillTop = size.height * 0.82;
    final hillColor = switch (worldTheme) {
      WorldBackgroundTheme.home || WorldBackgroundTheme.jungle => AppColors.secondary,
      WorldBackgroundTheme.pond => AppColors.waterTile,
      WorldBackgroundTheme.garden => const Color(0xFF66BB6A),
    };

    final hillPath = Path()
      ..moveTo(0, hillTop + 18)
      ..quadraticBezierTo(
        size.width * 0.26,
        hillTop - 28,
        size.width * 0.56,
        hillTop + 8,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        hillTop + 36,
        size.width,
        hillTop - 10,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(hillPath, Paint()..color = hillColor);

    final strokePath = Path()
      ..moveTo(0, hillTop + 18)
      ..quadraticBezierTo(
        size.width * 0.26,
        hillTop - 28,
        size.width * 0.56,
        hillTop + 8,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        hillTop + 36,
        size.width,
        hillTop - 10,
      );

    final outlinePaint = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.outlineWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(strokePath, outlinePaint);

    // Scenery accents: lily pads for pond, flowers for garden, grass tufts otherwise
    if (worldTheme == WorldBackgroundTheme.pond) {
      for (final xFactor in [0.20, 0.78]) {
        final padCenter = Offset(size.width * xFactor, size.height * 0.91);
        canvas.drawOval(
          Rect.fromCenter(center: padCenter, width: 44, height: 22),
          Paint()..color = AppColors.secondary,
        );
        canvas.drawOval(
          Rect.fromCenter(center: padCenter, width: 44, height: 22),
          outlinePaint..strokeWidth = 2.0,
        );
      }
      return;
    }

    if (worldTheme == WorldBackgroundTheme.garden) {
      for (final xFactor in [0.18, 0.76]) {
        final flower = Offset(size.width * xFactor, size.height * 0.90);
        canvas.drawCircle(flower, 9, Paint()..color = AppColors.primary);
        canvas.drawCircle(flower, 4, Paint()..color = AppColors.accent);
      }
      return;
    }

    final tuftX = size.width * 0.16;
    final tuftY = math.min(size.height - 20, hillTop + 44);
    canvas.drawLine(
      Offset(tuftX, tuftY),
      Offset(tuftX - 5, tuftY - 10),
      outlinePaint..strokeWidth = 2.5,
    );
    canvas.drawLine(
      Offset(tuftX, tuftY),
      Offset(tuftX + 6, tuftY - 11),
      outlinePaint..strokeWidth = 2.5,
    );
  }

  @override
  bool shouldRepaint(covariant _SkyBackdropPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.showHills != showHills ||
        oldDelegate.worldTheme != worldTheme;
  }
}
