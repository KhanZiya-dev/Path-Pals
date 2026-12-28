import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/coin_chip.dart';
import '../../../core/widgets/jungle_background.dart';
import '../../../core/widgets/key_chip.dart';
import '../../../core/widgets/treasure_chest_art.dart';
import '../../../core/widgets/wood_banner.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/services/audio_service.dart';

/// Treasure chest reward screen matching `Chest.dc.html` from `Path Pals screens-project.zip`.
class TreasureScreen extends ConsumerWidget {
  const TreasureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final canOpen = progress.keys >= AppStrings.treasureKeyCost;
    final needed = (AppStrings.treasureKeyCost - progress.keys).clamp(0, 99);

    return Scaffold(
      body: JungleBackground(
        showLeaves: true,
        showHill: true,
        hillTopFraction: 0.66,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.spaceMd),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - 48),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          KeyChip(keysCount: progress.keys),
                          CartoonButton(
                            label: AppStrings.backTooltip,
                            backgroundColor: AppColors.surface,
                            minHeight: 46,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            onPressed: () {
                              audio.playTileTap();
                              context.pop();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      WoodBanner(
                        title: AppStrings.treasureTitle,
                        fontSize: constraints.maxHeight < 700 ? 36 : 44,
                        angle: -0.035,
                        padding: EdgeInsets.symmetric(
                          horizontal: constraints.maxHeight < 700 ? 24 : 30,
                          vertical: constraints.maxHeight < 700 ? 8 : 10,
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      TreasureChestArt(
                        size: constraints.maxHeight < 700 ? 196 : 280,
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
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
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CoinIcon(size: 38),
                            const SizedBox(width: 10),
                            Text(
                              '+${AppStrings.treasureRewardCoins}',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        canOpen
                            ? 'Use ${AppStrings.treasureKeyCost} keys to open!'
                            : 'Collect $needed more ${needed == 1 ? 'key' : 'keys'}!',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.surface,
                            ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      SizedBox(
                        width: 220,
                        child: CartoonButton(
                          label: AppStrings.collectLabel,
                          backgroundColor: canOpen
                              ? AppColors.primary
                              : AppColors.lockedSurface,
                          foregroundColor: AppColors.outline,
                          minHeight: 68,
                          expandWidth: true,
                          textStyle: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                          onPressed: canOpen
                              ? () async {
                                  final opened = await ref
                                      .read(progressProvider.notifier)
                                      .openTreasureChest();
                                  if (!context.mounted) return;
                                  if (opened) {
                                    audio.playSuccess();
                                    context.pop();
                                  }
                                }
                              : null,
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
    );
  }
}
