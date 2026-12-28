import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/svg_assets.dart';
import '../../data/models/animal_type.dart';

/// Bundled SVG lion (`characters/leo_<mood>.svg`).
class CartoonLion extends StatelessWidget {
  const CartoonLion({
    super.key,
    required this.size,
    this.mood = AnimalMood.idle,
  });

  final double size;
  final AnimalMood mood;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      SvgAssets.lionPath(mood),
      width: size,
      height: size,
      semanticsLabel: 'Lion',
    );
  }
}

/// Bundled SVG food target per animal (`banana.svg`, `seaweed.svg`, `lettuce.svg`).
class CartoonGoalFood extends StatelessWidget {
  const CartoonGoalFood({
    super.key,
    required this.animal,
    required this.size,
  });

  final AnimalType animal;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      SvgAssets.foodPath(animal),
      width: size,
      height: size,
      semanticsLabel: '${animal.name} food',
    );
  }
}

/// Bundled SVG seaweed icon (`items/seaweed.svg`).
class SeaweedIcon extends StatelessWidget {
  const SeaweedIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        SvgAssets.seaweed,
        width: size,
        height: size,
        semanticsLabel: 'Seaweed',
      );
}

/// Bundled SVG lettuce/clover leaf icon (`items/lettuce.svg`).
class CloverLeafIcon extends StatelessWidget {
  const CloverLeafIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        SvgAssets.lettuce,
        width: size,
        height: size,
        semanticsLabel: 'Lettuce',
      );
}

/// Bundled SVG padlock icon (`items/lock.svg`).
class LockSvgIcon extends StatelessWidget {
  const LockSvgIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        SvgAssets.lock,
        width: size,
        height: size * 1.13,
        semanticsLabel: 'Locked',
      );
}

/// Bundled SVG star icon (`items/star_full.svg` / `items/star_empty.svg`).
class StarSvgIcon extends StatelessWidget {
  const StarSvgIcon({
    super.key,
    required this.size,
    required this.filled,
  });

  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
        filled ? SvgAssets.starFull : SvgAssets.starEmpty,
        width: size,
        height: size,
      );
}

/// Outlined `Zz` vector icon from `Friends.dc.html` for Leo the sleeping lion.
class ZzzIcon extends StatelessWidget {
  const ZzzIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _ZzzPainter()),
      );
}

class _ZzzPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 40.0;
    canvas.save();
    canvas.scale(s, s);
    final zz = Path()
      ..moveTo(6, 12)
      ..lineTo(20, 12)
      ..lineTo(10, 24)
      ..lineTo(24, 24)
      ..moveTo(24, 4)
      ..lineTo(34, 4)
      ..lineTo(26, 13)
      ..lineTo(36, 13);
    canvas.drawPath(
      zz,
      Paint()
        ..color = AppColors.lockedSurface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      zz,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Simple flat start home badge kept for compatibility with existing prop tests.
class CartoonStartHome extends StatelessWidget {
  const CartoonStartHome({
    super.key,
    required this.animal,
    required this.size,
  });

  final AnimalType animal;
  final double size;

  @override
  Widget build(BuildContext context) => CartoonAnimal(
        animal: animal,
        size: size,
        mood: AnimalMood.idle,
      );
}
