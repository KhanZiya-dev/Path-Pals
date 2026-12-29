import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_animal.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/coin_chip.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/trophy_icon.dart';
import '../../../core/widgets/wood_banner.dart';
import '../../../data/models/world_info.dart';

/// Flat full-screen intro shown before entering a Master Level (`10, 20, ..., 60`).
class MasterIntroScreen extends StatelessWidget {
  const MasterIntroScreen({
    super.key,
    required this.world,
    required this.currentTrophy,
    required this.rewardClaimed,
    required this.equippedItems,
    required this.onPlay,
    required this.onBack,
  });

  final WorldInfo world;
  final TrophyTier? currentTrophy;
  final bool rewardClaimed;
  final List<String> equippedItems;
  final VoidCallback onPlay;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        onBack();
      },
      child: Scaffold(
        body: JungleBackground(
          showHill: true,
          hillTopFraction: 0.65,
          showLeaves: true,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 680;
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSizes.spaceSm),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, constraints.maxHeight - 16),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Tooltip(
                              message: AppStrings.backTooltip,
                              child: SizedBox(
                                width: 84,
                                child: CartoonButton(
                                  label: AppStrings.backTooltip,
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.outline,
                                  minHeight: 48,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  textStyle: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                                  onPressed: onBack,
                                ),
                              ),
                            ),
                            const Spacer(),
                          ],
                        ),
                      const SizedBox(height: AppSizes.spaceXs),
                      WoodBanner(
                        title: world.masterTitle,
                        fontSize: compact ? 30 : 38,
                        angle: -0.03,
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 22 : 30,
                          vertical: compact ? 8 : 12,
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      TrophyIcon(
                        size: compact ? 88 : 112,
                        tier: currentTrophy ?? TrophyTier.gold,
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      CartoonAnimal(
                        animal: world.animal,
                        size: compact ? 84 : 104,
                        mood: AnimalMood.happy,
                        equippedItems: equippedItems,
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.spaceMd,
                          vertical: AppSizes.spaceSm,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.outline,
                            width: 3,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: AppColors.buttonShadow,
                              offset: Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Level ${world.masterLevelId}',
                              style: textTheme.headlineSmall?.copyWith(
                                color: AppColors.outline,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              currentTrophy != null
                                  ? 'Best trophy: ${currentTrophy!.title}'
                                  : '1 star Bronze, 2 stars Silver, 3 stars Gold!',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.outline,
                              ),
                            ),
                            if (!rewardClaimed) ...[
                              const SizedBox(height: 8),
                              const CoinChip(
                                coins: AppStrings.masterBonusCoins,
                                prefix: '+',
                                suffix: ' coins',
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      SizedBox(
                        width: 240,
                        child: CartoonButton(
                          label: AppStrings.playButton,
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.outline,
                          minHeight: 64,
                          expandWidth: true,
                          textStyle: textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.outline,
                          ),
                          onPressed: onPlay,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    ),
    );
  }
}
