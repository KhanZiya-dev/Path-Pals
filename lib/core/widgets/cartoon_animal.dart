import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/animal_type.dart';
import '../theme/app_colors.dart';
import 'svg_assets.dart';

enum AnimalMood { idle, walk, happy, fail }

/// Character SVG (`characters/<name>_<mood>.svg`) with live pre-aligned
/// accessory SVGs (`accessories/<name>/<item>.svg`) stacked directly on top
/// at the exact same size — no positioning offsets needed (`README.txt`).
class CartoonAnimal extends StatelessWidget {
  const CartoonAnimal({
    super.key,
    required this.animal,
    required this.size,
    this.mood = AnimalMood.idle,
    this.equippedItems = const [],
  });

  final AnimalType animal;
  final double size;
  final AnimalMood mood;
  final List<String> equippedItems;

  @override
  Widget build(BuildContext context) {
    final base = SvgPicture.asset(
      SvgAssets.characterPath(animal, mood),
      width: size,
      height: size,
      semanticsLabel: SvgAssets.characterFolder(animal),
    );

    if (equippedItems.isEmpty) {
      return SizedBox(width: size, height: size, child: base);
    }

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          base,
          for (final item in equippedItems)
            SvgPicture.asset(
              SvgAssets.accessoryPath(animal, item),
              width: size,
              height: size,
            ),
        ],
      ),
    );
  }
}

/// Full-body sitting Momo (body + curly tail beneath `momo_<mood>.svg` + outfit)
/// matching `Main.dc.html`, `Win.dc.html`, and `Settings.dc.html`.
class CartoonMonkeyFullBody extends StatelessWidget {
  const CartoonMonkeyFullBody({
    super.key,
    required this.height,
    this.mood = AnimalMood.idle,
    this.equippedItems = const [],
  });

  final double height;
  final AnimalMood mood;
  final List<String> equippedItems;

  @override
  Widget build(BuildContext context) {
    final scale = height / 283.0;
    final width = 150.0 * scale;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 10 * scale,
            top: 88 * scale,
            width: 130 * scale,
            height: 195 * scale,
            child: CustomPaint(painter: _MonkeyBodyPainter()),
          ),
          Positioned(
            left: 0,
            top: 0,
            child: CartoonAnimal(
              animal: AnimalType.monkey,
              size: 150 * scale,
              mood: mood,
              equippedItems: equippedItems,
            ),
          ),
        ],
      ),
    );
  }
}

/// Standalone preview widget for one dress-up accessory in `ShopScreen`,
/// rendered directly from `assets/images/accessories/<who>/<item>.svg`.
class AccessoryPreview extends StatelessWidget {
  const AccessoryPreview({
    super.key,
    required this.itemName,
    required this.size,
    this.animal = AnimalType.monkey,
  });

  final String itemName;
  final double size;
  final AnimalType animal;

  @override
  Widget build(BuildContext context) {
    // Accessories share the full character canvas (`0 -24 100 124`), so crop
    // tightly to the item area for crisp shop card previews without extra SVGs.
    final (alignment, zoom) = switch (itemName) {
      'Glasses' => (const Alignment(0, -0.05), 2.1),
      'Bow tie' => (const Alignment(0, 0.85), 2.1),
      'Flower' => (const Alignment(0.65, -0.45), 2.2),
      'Party hat' => (const Alignment(0, -0.78), 1.9),
      'Crown' => (const Alignment(0, -0.75), 1.9),
      'Cap' => (const Alignment(0.15, -0.72), 1.9),
      _ => (Alignment.center, 1.5),
    };

    return SizedBox(
      width: size,
      height: size * 0.78,
      child: ClipRect(
        child: Transform.scale(
          scale: zoom,
          alignment: alignment,
          child: SvgPicture.asset(
            SvgAssets.accessoryPath(animal, itemName),
            fit: BoxFit.contain,
            semanticsLabel: itemName,
          ),
        ),
      ),
    );
  }
}

class _MonkeyBodyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 100.0;
    final sy = size.height / 150.0;
    canvas.save();
    canvas.scale(sx, sy);

    final tail = Path()
      ..moveTo(70, 125)
      ..cubicTo(105, 130, 100, 80, 84, 96);
    canvas.drawPath(
      tail,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      tail,
      Paint()
        ..color = AppColors.woodDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round,
    );

    final stroke = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final torso = Path()
      ..moveTo(28, 140)
      ..cubicTo(18, 100, 30, 76, 50, 76)
      ..cubicTo(70, 76, 82, 100, 72, 140)
      ..close();
    canvas.drawPath(torso, Paint()..color = AppColors.woodDark);
    canvas.drawPath(torso, stroke);

    final belly = Path()
      ..moveTo(38, 136)
      ..cubicTo(32, 108, 40, 94, 50, 94)
      ..cubicTo(60, 94, 68, 108, 62, 136)
      ..close();
    canvas.drawPath(belly, Paint()..color = AppColors.trailSand);
    canvas.drawPath(belly, stroke);

    final feet = Paint()
      ..color = AppColors.outline
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(26, 142), const Offset(44, 142), feet);
    canvas.drawLine(const Offset(56, 142), const Offset(74, 142), feet);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
