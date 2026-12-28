import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_animal.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/wood_banner.dart';
import '../../../data/models/animal_type.dart';
import '../../../game/engine/path_finder.dart';

enum TryAgainAction { retry, showHint }

/// Full-screen Splash fail screen matching `Fail.dc.html` in `Path Pals screens-project.zip`.
class TryAgainDialog extends StatelessWidget {
  const TryAgainDialog({
    super.key,
    required this.animal,
    required this.failReason,
    required this.message,
    this.equippedItems = const [],
  });

  final AnimalType animal;
  final FailReason failReason;
  final String message;
  final List<String> equippedItems;

  static Future<TryAgainAction?> show(
    BuildContext context, {
    required AnimalType animal,
    required FailReason failReason,
    required String message,
    List<String> equippedItems = const [],
  }) {
    return showGeneralDialog<TryAgainAction>(
      context: context,
      barrierDismissible: true,
      barrierLabel: AppStrings.splashTitle,
      pageBuilder: (_, _, _) => TryAgainDialog(
        animal: animal,
        failReason: failReason,
        message: message,
        equippedItems: equippedItems,
      ),
    );
  }

  String _title() => switch (failReason) {
        FailReason.lion => 'Roar! Oops!',
        _ => AppStrings.splashTitle,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      type: MaterialType.transparency,
      child: JungleBackground(
        showLeaves: true,
        showHill: true,
        hillTopFraction: 0.83,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSizes.spaceMd,
                  vertical: AppSizes.spaceSm,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - 24),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      const SizedBox(height: AppSizes.spaceSm),
                      WoodBanner(
                        title: _title(),
                        fontSize: 48,
                        angle: -0.035,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 38,
                          vertical: 10,
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      // Animal standing inside the blue splash puddle with overlapping front wave!
                      SizedBox(
                        width: 310,
                        height: 250,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _SplashBackPainter(),
                              ),
                            ),
                            Positioned(
                              top: 52,
                              child: CartoonAnimal(
                                animal: animal,
                                size: 150,
                                mood: AnimalMood.fail,
                                equippedItems: equippedItems,
                              ),
                            ),
                            Positioned.fill(
                              child: IgnorePointer(
                                child: CustomPaint(
                                  painter: _SplashFrontWavePainter(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      Text(
                        message.isEmpty ? AppStrings.splashSubtitle : message,
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.outline,
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      SizedBox(
                        width: 240,
                        child: CartoonButton(
                          label: AppStrings.tryAgain,
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.outline,
                          minHeight: 68,
                          expandWidth: true,
                          textStyle: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.outline,
                          ),
                          onPressed: () =>
                              Navigator.of(context).pop(TryAgainAction.retry),
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      SizedBox(
                        width: 196,
                        child: CartoonButton(
                          label: AppStrings.showHintButton,
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.outline,
                          minHeight: 56,
                          expandWidth: true,
                          onPressed: () => Navigator.of(context)
                              .pop(TryAgainAction.showHint),
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SplashBackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 310.0;
    final sy = size.height / 250.0;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.translate(-40, -270);

    final fill = Paint()..color = AppColors.waterDeep;
    final stroke = Paint()
      ..color = AppColors.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeJoin = StrokeJoin.round;

    // 4 splash droplets
    for (final (x, y) in const [
      (70.0, 330.0),
      (120.0, 286.0),
      (262.0, 280.0),
      (312.0, 336.0),
    ]) {
      final drop = Path()
        ..moveTo(x, y)
        ..quadraticBezierTo(x + 14, y + 22, x, y + 30)
        ..quadraticBezierTo(x - 14, y + 22, x, y)
        ..close();
      canvas.drawPath(drop, fill);
      canvas.drawPath(drop, stroke);
    }

    // Main water puddle oval
    const oval = Rect.fromLTWH(45, 420, 300, 120);
    canvas.drawOval(oval, fill);
    canvas.drawOval(
      oval,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SplashFrontWavePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 310.0;
    final sy = size.height / 250.0;
    canvas.save();
    canvas.scale(sx, sy);
    canvas.translate(-40, -270);

    final wave = Path()
      ..moveTo(70, 478)
      ..quadraticBezierTo(100, 456, 132, 478)
      ..quadraticBezierTo(164, 500, 194, 478)
      ..quadraticBezierTo(226, 456, 256, 478)
      ..quadraticBezierTo(288, 500, 318, 478)
      ..cubicTo(318, 540, 76, 544, 70, 478)
      ..close();
    canvas.drawPath(wave, Paint()..color = AppColors.waterDeep);

    final foam = Path()
      ..moveTo(70, 478)
      ..quadraticBezierTo(100, 456, 132, 478)
      ..quadraticBezierTo(164, 500, 194, 478)
      ..quadraticBezierTo(226, 456, 256, 478)
      ..quadraticBezierTo(288, 500, 318, 478);
    canvas.drawPath(
      foam,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
