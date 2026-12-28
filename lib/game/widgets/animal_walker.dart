import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../data/models/animal_type.dart';
import '../../data/models/tile_data.dart';
import '../engine/path_finder.dart';

/// Animated SVG animal sprite overlay hopping tile-to-tile or doing a funny fail fall.
/// Uses flat vector markers instead of emojis.
class AnimalWalker extends StatelessWidget {
  const AnimalWalker({
    super.key,
    required this.animal,
    required this.tileSize,
    required this.tileGap,
    required this.fromPos,
    required this.toPos,
    required this.stepProgress,
    required this.failOutcome,
    required this.failReason,
    required this.failAnimProgress,
    this.equippedItems = const [],
  });

  final AnimalType animal;
  final double tileSize;
  final double tileGap;
  final GridPos fromPos;
  final GridPos toPos;
  final double stepProgress;
  final WalkOutcome? failOutcome;
  final FailReason failReason;
  final double failAnimProgress;
  final List<String> equippedItems;

  Offset _tileCenter(GridPos pos) {
    final stride = tileSize + tileGap;
    return Offset(
      pos.col * stride + tileSize / 2,
      pos.row * stride + tileSize / 2,
    );
  }

  @override
  Widget build(BuildContext context) {
    final startCenter = _tileCenter(fromPos);
    final endCenter = _tileCenter(toPos);
    final currentCenter = Offset.lerp(startCenter, endCenter, stepProgress)!;

    final isMoving = fromPos != toPos && stepProgress > 0 && stepProgress < 1;
    final hopOffsetY =
        isMoving ? -math.sin(stepProgress * math.pi) * (tileSize * 0.32) : 0.0;

    final hasFailed = failOutcome != null;
    final failWobbleAngle =
        hasFailed ? math.sin(failAnimProgress * 3 * math.pi) * 0.35 : 0.0;
    final failDropY = hasFailed
        ? math.sin(failAnimProgress * math.pi) * (tileSize * 0.14)
        : 0.0;

    final mood = hasFailed
        ? AnimalMood.fail
        : (isMoving ? AnimalMood.walk : AnimalMood.idle);

    final spriteSize = tileSize * 0.72;
    final left = currentCenter.dx - spriteSize / 2;
    final top = currentCenter.dy - spriteSize / 2 + hopOffsetY + failDropY;

    return Positioned(
      left: left,
      top: top,
      width: spriteSize,
      height: spriteSize,
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: failWobbleAngle,
                child: CartoonAnimal(
                  animal: animal,
                  size: spriteSize,
                  mood: mood,
                  equippedItems: equippedItems,
                ),
              ),
              if (hasFailed)
                Positioned(
                  top: -spriteSize * 0.34,
                  child: _FlatFailMarker(
                    size: spriteSize * 0.42,
                    isSplash: failReason == FailReason.wrongTerrain,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlatFailMarker extends StatelessWidget {
  const _FlatFailMarker({
    required this.size,
    required this.isSplash,
  });

  final double size;
  final bool isSplash;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FlatFailMarkerPainter(isSplash: isSplash)),
    );
  }
}

class _FlatFailMarkerPainter extends CustomPainter {
  const _FlatFailMarkerPainter({required this.isSplash});

  final bool isSplash;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final outline = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = (s * 0.1).clamp(1.8, 3.0)
      ..strokeJoin = StrokeJoin.round;

    if (isSplash) {
      final drop = Path()
        ..moveTo(s * 0.5, s * 0.1)
        ..quadraticBezierTo(s * 0.92, s * 0.65, s * 0.5, s * 0.92)
        ..quadraticBezierTo(s * 0.08, s * 0.65, s * 0.5, s * 0.1)
        ..close();
      canvas.drawPath(drop, Paint()..color = AppColors.waterDeep);
      canvas.drawPath(drop, outline);
      return;
    }

    // Flat 5-point dizzy burst (no emoji)
    final c = Offset(s / 2, s / 2);
    final burst = Path();
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? s * 0.46 : s * 0.22;
      final a = (i * math.pi / 5) - math.pi / 2;
      final p = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        burst.moveTo(p.dx, p.dy);
      } else {
        burst.lineTo(p.dx, p.dy);
      }
    }
    burst.close();
    canvas.drawPath(burst, Paint()..color = AppColors.primary);
    canvas.drawPath(burst, outline);
  }

  @override
  bool shouldRepaint(covariant _FlatFailMarkerPainter oldDelegate) =>
      oldDelegate.isSplash != isSplash;
}
