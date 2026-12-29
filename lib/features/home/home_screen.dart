import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../core/widgets/cartoon_icon_button.dart';
import '../../core/widgets/coin_chip.dart';
import '../../core/widgets/jungle_background.dart';
import '../../core/widgets/key_chip.dart';
import '../../core/widgets/trophy_icon.dart';
import '../../core/widgets/wood_banner.dart';
import '../../data/models/animal_type.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';
import '../../game/widgets/cartoon_props.dart';

/// Home screen matching `Main.dc.html` from `Path Pals screens-project.zip`.
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bobController;

  @override
  void initState() {
    super.initState();
    _bobController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();
  }

  @override
  void dispose() {
    _bobController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);

    return Scaffold(
      body: JungleBackground(
        showSun: true,
        showLeaves: true,
        showHill: true,
        hillTopFraction: 0.47,
        showHomePath: true,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.spaceSm),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: math.max(0, constraints.maxHeight - AppSizes.spaceLg),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Top bar: Coins + Blue Key | subtle Friends + Settings icons
                      Row(
                        children: [
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CoinChip(coins: progress.coins),
                                  const SizedBox(width: 6),
                                  KeyChip(
                                    keysCount: progress.keys,
                                    onTap: () {
                                      audio.playTileTap();
                                      context.push(AppRoutes.treasure);
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          CartoonIconButton(
                            icon: Icons.emoji_events_rounded,
                            tooltip: AppStrings.trophiesTitle,
                            onPressed: () {
                              audio.playTileTap();
                              context.push(AppRoutes.trophies);
                            },
                          ),
                          const SizedBox(width: 6),
                          CartoonIconButton(
                            icon: Icons.groups_rounded,
                            tooltip: AppStrings.friendsTitle,
                            onPressed: () {
                              audio.playTileTap();
                              context.push(AppRoutes.friends);
                            },
                          ),
                          const SizedBox(width: 6),
                          CartoonIconButton(
                            icon: Icons.settings_rounded,
                            tooltip: AppStrings.settingsTooltip,
                            onPressed: () {
                              audio.playTileTap();
                              unawaited(audio.startOrResumeMusic());
                              context.push(AppRoutes.settings);
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSizes.spaceXs),
                      Builder(
                        builder: (context) {
                          final compact = constraints.maxHeight < 700;
                          return WoodBanner(
                            title: 'Path\nPals',
                            fontSize: compact ? 44 : 58,
                            angle: -0.07,
                            padding: EdgeInsets.symmetric(
                              horizontal: compact ? 30 : 38,
                              vertical: compact ? 10 : 14,
                            ),
                          );
                        },
                      ),
                      if (progress.overallTitle != null) ...[
                        const SizedBox(height: 4),
                        CartoonPressable(
                          onTap: () {
                            audio.playTileTap();
                            context.push(AppRoutes.trophies);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: TrophyIcon.fillFor(progress.overallTitle),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: AppColors.outline,
                                width: 2.5,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: AppColors.buttonShadow,
                                  offset: Offset(0, 3),
                                  blurRadius: 0,
                                ),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TrophyIcon(
                                  size: 20,
                                  tier: progress.overallTitle,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      progress.overallTitle!.title,
                                      maxLines: 1,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                            color: AppColors.outline,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: AppSizes.spaceXs),
                      // Full-body Momo on left of winding sand path facing Banana on bottom-right
                      SizedBox(
                        height: constraints.maxHeight < 700
                            ? 190
                            : math.min(265, constraints.maxHeight * 0.42),
                        width: double.infinity,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned(
                              left: 16,
                              top: 0,
                              child: AnimatedBuilder(
                                animation: _bobController,
                                builder: (context, child) {
                                  final dy =
                                      math.sin(_bobController.value * 2 * math.pi) * 5;
                                  return Transform.translate(
                                    offset: Offset(0, dy),
                                    child: child,
                                  );
                                },
                                child: CartoonMonkeyFullBody(
                                  height: constraints.maxHeight < 700
                                      ? 176
                                      : math.min(238, constraints.maxHeight * 0.37),
                                  mood: AnimalMood.idle,
                                  equippedItems:
                                      progress.outfitFor(AnimalType.monkey),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 16,
                              bottom: 4,
                              child: CartoonGoalFood(
                                animal: AnimalType.monkey,
                                size: constraints.maxHeight < 700 ? 72 : 88,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSizes.spaceSm),
                      // Bottom bar: Big amber Play + white Shop
                      Row(
                        children: [
                          Expanded(
                            child: CartoonButton(
                              label: AppStrings.playButton,
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.outline,
                              minHeight: 68,
                              expandWidth: true,
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .headlineLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                              onPressed: () {
                                audio.playTileTap();
                                unawaited(audio.startOrResumeMusic());
                                context.push(AppRoutes.levels);
                              },
                            ),
                          ),
                          const SizedBox(width: AppSizes.spaceMd),
                          SizedBox(
                            width: 96,
                            child: CartoonButton(
                              label: AppStrings.shopButton,
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.outline,
                              minHeight: 60,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                              onPressed: () {
                                audio.playTileTap();
                                context.push(AppRoutes.shop);
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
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
