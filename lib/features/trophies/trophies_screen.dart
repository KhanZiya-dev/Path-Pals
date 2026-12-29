import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/test_mode.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../core/widgets/jungle_background.dart';
import '../../core/widgets/trophy_icon.dart';
import '../../core/widgets/wood_banner.dart';
import '../../data/models/world_info.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';

/// 6-slot Trophies screen matching PRD 3.7 with flat outlined styling and
/// staggered one-by-one slot pop-in animation.
class TrophiesScreen extends ConsumerStatefulWidget {
  const TrophiesScreen({super.key});

  @override
  ConsumerState<TrophiesScreen> createState() => _TrophiesScreenState();
}

class _TrophiesScreenState extends ConsumerState<TrophiesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _popController;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _popController.value = 1.0;
    } else {
      _popController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final testUnlock = !kReleaseMode && ref.watch(testUnlockProvider);
    final overall = progress.overallTitle;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) audio.playTileTap();
      },
      child: Scaffold(
        body: JungleBackground(
          showHill: true,
          hillTopFraction: 0.72,
          showLeaves: false,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.spaceSm),
              child: Column(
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
                            onPressed: () {
                              audio.playTileTap();
                              context.pop();
                            },
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                const SizedBox(height: AppSizes.spaceXs),
                const WoodBanner(
                  title: AppStrings.trophiesTitle,
                  fontSize: 34,
                  angle: -0.02,
                  padding: EdgeInsets.symmetric(horizontal: 28, vertical: 8),
                ),
                if (overall != null) ...[
                  const SizedBox(height: AppSizes.spaceXs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: TrophyIcon.fillFor(overall),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.outline, width: 3),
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
                        TrophyIcon(size: 22, tier: overall),
                        const SizedBox(width: 6),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              overall.title,
                              maxLines: 1,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: AppSizes.spaceSm),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final cardWidth = (constraints.maxWidth - 12) / 2;
                      final cardHeight = cardWidth < 170 ? 184.0 : 188.0;
                      return SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AnimatedBuilder(
                          animation: _popController,
                          builder: (context, _) {
                            return Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                for (var i = 0; i < WorldInfo.allWorlds.length; i++)
                                  Builder(
                                    builder: (context) {
                                      final world = WorldInfo.allWorlds[i];
                                      final start = i * 0.11;
                                      final end = math.min(1.0, start + 0.42);
                                      final slotT = Interval(
                                        start,
                                        end,
                                        curve: Curves.easeOutBack,
                                      ).transform(_popController.value);
                                      final opacity = ((_popController.value - start) / 0.25)
                                          .clamp(0.0, 1.0);
                                      return Opacity(
                                        opacity: opacity,
                                        child: Transform.scale(
                                          scale: slotT.clamp(0.0, 1.12),
                                          child: SizedBox(
                                            width: cardWidth,
                                            height: cardHeight,
                                            child: _TrophySlotCard(
                                              world: world,
                                              tier: progress.trophyForMaster(
                                                world.masterLevelId,
                                              ),
                                              canPlay: testUnlock ||
                                                  progress.isLevelPlayable(
                                                    world.masterLevelId,
                                                  ),
                                              onTap: () {
                                                audio.playTileTap();
                                                if (testUnlock ||
                                                    progress.isLevelPlayable(
                                                      world.masterLevelId,
                                                    )) {
                                                  context.push(
                                                    '/game/${world.masterLevelId}',
                                                  );
                                                  return;
                                                }
                                                final needed = progress
                                                    .starsNeededForWorld(world);
                                                if (needed > 0) {
                                                  _showNeedStarsDialog(
                                                    context,
                                                    needed,
                                                  );
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    );
  }

  Future<void> _showNeedStarsDialog(BuildContext context, int needed) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline, width: 3),
            boxShadow: const [
              BoxShadow(
                color: AppColors.buttonShadow,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Need $needed more stars',
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                      color: AppColors.outline,
                    ),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              CartoonButton(
                label: AppStrings.goBackLabel,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.outline,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrophySlotCard extends StatelessWidget {
  const _TrophySlotCard({
    required this.world,
    required this.tier,
    required this.canPlay,
    required this.onTap,
  });

  final WorldInfo world;
  final TrophyTier? tier;
  final bool canPlay;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CartoonPressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: tier != null ? AppColors.surface : const Color(0xFFE7EFF2),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.outline, width: 3),
          boxShadow: const [
            BoxShadow(
              color: AppColors.buttonShadow,
              offset: Offset(0, 5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TrophyIcon(size: 48, tier: tier),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                world.masterTitle,
                maxLines: 1,
                textAlign: TextAlign.center,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.outline,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Level ${world.masterLevelId}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.outline,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: tier != null
                    ? TrophyIcon.fillFor(tier)
                    : (canPlay ? AppColors.primary : AppColors.lockedSurface),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.outline, width: 2),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  tier?.title ?? (canPlay ? AppStrings.playButton : 'Locked'),
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.outline,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
