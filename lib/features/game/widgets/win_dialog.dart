import 'dart:math' as math;

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_durations.dart';
import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/haptic_utils.dart';
import '../../../core/widgets/cartoon_animal.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/coin_chip.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/key_chip.dart';
import '../../../data/models/animal_type.dart';
import '../../../game/widgets/cartoon_props.dart';

enum WinDialogAction { replay, nextLevel, backToLevels }

/// Full-screen Win celebration matching `Win.dc.html` in `Path Pals screens-project.zip`.
class WinDialog extends StatefulWidget {
  const WinDialog({
    super.key,
    required this.animal,
    required this.starsEarned,
    required this.coinsEarned,
    required this.hasNextLevel,
    this.keysEarned = 1,
    this.bonusCoins = 0,
    this.equippedItems = const [],
  });

  final AnimalType animal;
  final int starsEarned;
  final int coinsEarned;
  final bool hasNextLevel;
  final int keysEarned;
  final int bonusCoins;
  final List<String> equippedItems;

  static Future<WinDialogAction?> show(
    BuildContext context, {
    required AnimalType animal,
    required int starsEarned,
    required int coinsEarned,
    required bool hasNextLevel,
    int keysEarned = 1,
    int bonusCoins = 0,
    List<String> equippedItems = const [],
  }) {
    return showGeneralDialog<WinDialogAction>(
      context: context,
      barrierDismissible: false,
      barrierLabel: AppStrings.winTitle,
      pageBuilder: (_, _, _) => WinDialog(
        animal: animal,
        starsEarned: starsEarned,
        coinsEarned: coinsEarned,
        hasNextLevel: hasNextLevel,
        keysEarned: keysEarned,
        bonusCoins: bonusCoins,
        equippedItems: equippedItems,
      ),
    );
  }

  @override
  State<WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<WinDialog>
    with SingleTickerProviderStateMixin {
  late final ConfettiController _confettiController;
  late final AnimationController _revealController;

  @override
  void initState() {
    super.initState();
    HapticUtils.mediumPop();
    _confettiController = ConfettiController(
      duration: AppDurations.winCelebration,
    )..play();
    _revealController = AnimationController(
      vsync: this,
      duration: AppDurations.winCelebration,
    )..forward();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    _revealController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          JungleBackground(
            showLeaves: false,
            showHill: true,
            hillTopFraction: 0.62,
            showWinConfetti: true,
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
                          const SizedBox(height: 12),
                          Transform.rotate(
                            angle: -0.05,
                            child: Text(
                              AppStrings.winTitle,
                              textAlign: TextAlign.center,
                              style: textTheme.displayMedium?.copyWith(
                                fontSize: 48,
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceXs),
                          AnimatedBuilder(
                            animation: _revealController,
                            builder: (context, _) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(3, (index) {
                                  final earned = index < widget.starsEarned;
                                  final startAt = index * 0.25;
                                  final localT =
                                      ((_revealController.value - startAt) / 0.3)
                                          .clamp(0.0, 1.0);
                                  final scale = earned
                                      ? Curves.elasticOut.transform(localT)
                                      : 1.0;
                                  final visible = earned ? localT > 0.05 : true;
                                  final angle = index == 0
                                      ? -0.24
                                      : (index == 2 ? 0.24 : 0.0);
                                  final starSize = index == 1 ? 82.0 : 66.0;

                                  return Transform.rotate(
                                    angle: angle,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Transform.scale(
                                        scale: visible ? scale : 0.0,
                                        child: StarSvgIcon(
                                          size: starSize,
                                          filled: earned,
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              );
                            },
                          ),
                          const SizedBox(height: AppSizes.spaceXs),
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: AppSizes.spaceSm,
                            runSpacing: AppSizes.spaceXs,
                            children: [
                              CoinChip(
                                coins: widget.coinsEarned,
                                prefix: '+',
                                suffix: ' coins',
                              ),
                              if (widget.keysEarned > 0)
                                KeyChip(
                                  keysCount: widget.keysEarned,
                                  prefix: '+',
                                  suffix: ' key',
                                ),
                            ],
                          ),
                          if (widget.bonusCoins > 0) ...[
                            const SizedBox(height: AppSizes.spaceXs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceSm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusPill,
                                ),
                                border: Border.all(
                                  color: AppColors.outline,
                                  width: 2.5,
                                ),
                              ),
                              child: Text(
                                AppStrings.milestoneBonusLabel,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.outline,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSizes.spaceSm),
                          // Dancing full-body Momo (or happy Finny/Tilo) + food
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _revealController,
                                builder: (context, child) {
                                  final dance = math.sin(
                                        _revealController.value * 4 * math.pi,
                                      ) *
                                      0.12;
                                  final bounce = -math
                                          .sin(
                                            _revealController.value *
                                                4 *
                                                math.pi,
                                          )
                                          .abs() *
                                      10;
                                  return Transform.translate(
                                    offset: Offset(0, bounce),
                                    child: Transform.rotate(
                                      angle: dance,
                                      child: child,
                                    ),
                                  );
                                },
                                child: widget.animal == AnimalType.monkey
                                    ? CartoonMonkeyFullBody(
                                        height: 210,
                                        mood: AnimalMood.happy,
                                        equippedItems: widget.equippedItems,
                                      )
                                    : CartoonAnimal(
                                        animal: widget.animal,
                                        size: 148,
                                        mood: AnimalMood.happy,
                                        equippedItems: widget.equippedItems,
                                      ),
                              ),
                              const SizedBox(width: AppSizes.spaceXs),
                              CartoonGoalFood(
                                animal: widget.animal,
                                size: 80,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.spaceSm),
                          SizedBox(
                            width: 240,
                            child: CartoonButton(
                              label: widget.hasNextLevel
                                  ? AppStrings.nextLevelLabel
                                  : AppStrings.levelsTitle,
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.outline,
                              minHeight: 68,
                              expandWidth: true,
                              textStyle: textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                              onPressed: () => Navigator.of(context).pop(
                                widget.hasNextLevel
                                    ? WinDialogAction.nextLevel
                                    : WinDialogAction.backToLevels,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceXs),
                          SizedBox(
                            width: 180,
                            child: CartoonButton(
                              label: AppStrings.playAgainLabel,
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.outline,
                              minHeight: 54,
                              expandWidth: true,
                              onPressed: () => Navigator.of(context).pop(
                                WinDialogAction.replay,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          IgnorePointer(
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: widget.bonusCoins > 0 ? 48 : 26,
              colors: const [
                AppColors.primary,
                AppColors.danger,
                AppColors.waterDeep,
                AppColors.surface,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
