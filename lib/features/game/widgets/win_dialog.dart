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
import '../../../core/widgets/trophy_icon.dart';
import '../../../data/models/animal_type.dart';
import '../../../data/models/world_info.dart';
import '../../../game/widgets/cartoon_props.dart';

enum WinDialogAction { replay, nextLevel, backToLevels }

/// Full-screen Win celebration with Master trophy drop/bounce on first win
/// or trophy upgrade (static trophy on other Master replays).
class WinDialog extends StatefulWidget {
  const WinDialog({
    super.key,
    required this.animal,
    required this.starsEarned,
    required this.coinsEarned,
    required this.hasNextLevel,
    this.keysEarned = 0,
    this.bonusCoins = 0,
    this.equippedItems = const [],
    this.masterTitle,
    this.trophyEarned,
    this.animateTrophy = false,
    this.onPlayTrophySound,
    this.onStopSounds,
    this.noNewStars = false,
  });

  final AnimalType animal;
  final int starsEarned;
  final int coinsEarned;
  final bool hasNextLevel;
  final int keysEarned;
  final int bonusCoins;
  final List<String> equippedItems;
  final String? masterTitle;
  final TrophyTier? trophyEarned;

  /// True only on first Master win or trophy tier upgrade.
  final bool animateTrophy;
  final VoidCallback? onPlayTrophySound;
  final VoidCallback? onStopSounds;
  final bool noNewStars;

  static Future<WinDialogAction?> show(
    BuildContext context, {
    required AnimalType animal,
    required int starsEarned,
    required int coinsEarned,
    required bool hasNextLevel,
    int keysEarned = 0,
    int bonusCoins = 0,
    List<String> equippedItems = const [],
    String? masterTitle,
    TrophyTier? trophyEarned,
    bool animateTrophy = false,
    VoidCallback? onPlayTrophySound,
    VoidCallback? onStopSounds,
    bool noNewStars = false,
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
        masterTitle: masterTitle,
        trophyEarned: trophyEarned,
        animateTrophy: animateTrophy,
        onPlayTrophySound: onPlayTrophySound,
        onStopSounds: onStopSounds,
        noNewStars: noNewStars,
      ),
    );
  }

  @override
  State<WinDialog> createState() => _WinDialogState();
}

class _WinDialogState extends State<WinDialog>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final ConfettiController _confettiController;
  late final AnimationController _revealController;
  late final AnimationController _trophyController;
  late final AnimationController _postTrophyController;
  bool _started = false;

  bool get _playsTrophySequence =>
      widget.trophyEarned != null && widget.animateTrophy;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HapticUtils.mediumPop();
    _confettiController = ConfettiController(
      duration: AppDurations.winCelebration,
    );
    _revealController = AnimationController(
      vsync: this,
      duration: AppDurations.winCelebration,
    );
    _trophyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          _confettiController.play();
          _postTrophyController.forward(from: 0);
        }
      });
    _postTrophyController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    if (reduceMotion) {
      _revealController.value = 1.0;
      _trophyController.value = 1.0;
      _postTrophyController.value = 1.0;
      return;
    }

    _revealController.forward();
    if (_playsTrophySequence) {
      widget.onPlayTrophySound?.call();
      _trophyController.forward(from: 0);
    } else {
      _trophyController.value = 1.0;
      _postTrophyController.value = 1.0;
      _confettiController.play();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      widget.onStopSounds?.call();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.onStopSounds?.call();
    _confettiController.dispose();
    _revealController.dispose();
    _trophyController.dispose();
    _postTrophyController.dispose();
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
                          if (widget.trophyEarned != null) ...[
                            AnimatedBuilder(
                              animation: _trophyController,
                              builder: (_, child) {
                                final dy = _playsTrophySequence
                                    ? -200.0 *
                                        (1.0 -
                                            Curves.bounceOut.transform(
                                              _trophyController.value,
                                            ))
                                    : 0.0;
                                return Transform.translate(
                                  key: const ValueKey('win_trophy_drop'),
                                  offset: Offset(0, dy),
                                  child: child,
                                );
                              },
                              child: TrophyIcon(
                                size: 78,
                                tier: widget.trophyEarned,
                              ),
                            ),
                            const SizedBox(height: 6),
                            AnimatedBuilder(
                              animation: _postTrophyController,
                              builder: (_, child) {
                                final scale = _playsTrophySequence
                                    ? Curves.easeOutBack.transform(
                                        _postTrophyController.value,
                                      )
                                    : 1.0;
                                return Transform.scale(
                                  scale: scale.clamp(0.0, 1.15),
                                  child: Opacity(
                                    opacity: _playsTrophySequence
                                        ? _postTrophyController.value
                                        : 1.0,
                                    child: child,
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSizes.spaceSm,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: TrophyIcon.fillFor(widget.trophyEarned),
                                  borderRadius: BorderRadius.circular(
                                    AppSizes.radiusPill,
                                  ),
                                  border: Border.all(
                                    color: AppColors.outline,
                                    width: 2.5,
                                  ),
                                ),
                                child: Text(
                                  widget.trophyEarned!.title,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                          ],
                          if (widget.noNewStars) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSizes.spaceSm,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(
                                  AppSizes.radiusPill,
                                ),
                                border: Border.all(
                                  color: AppColors.outline,
                                  width: 2.5,
                                ),
                              ),
                              child: Text(
                                'No new stars this time',
                                style: textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.outline,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                          ],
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
                                  suffix:
                                      widget.keysEarned == 1 ? ' key' : ' keys',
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
                                widget.masterTitle != null
                                    ? '+${widget.bonusCoins} ${widget.masterTitle} Bonus!'
                                    : AppStrings.milestoneBonusLabel,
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
                                        height: widget.trophyEarned != null
                                            ? 156
                                            : 210,
                                        mood: AnimalMood.happy,
                                        equippedItems: widget.equippedItems,
                                      )
                                    : CartoonAnimal(
                                        animal: widget.animal,
                                        size: widget.trophyEarned != null
                                            ? 116
                                            : 148,
                                        mood: AnimalMood.happy,
                                        equippedItems: widget.equippedItems,
                                      ),
                              ),
                              const SizedBox(width: AppSizes.spaceXs),
                              CartoonGoalFood(
                                animal: widget.animal,
                                size: widget.trophyEarned != null ? 64 : 80,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.spaceSm),
                          AnimatedBuilder(
                            animation: _postTrophyController,
                            builder: (_, child) {
                              final scale = _playsTrophySequence
                                  ? Curves.easeOutBack.transform(
                                      _postTrophyController.value,
                                    )
                                  : 1.0;
                              return Transform.scale(
                                scale: scale.clamp(0.0, 1.15),
                                child: Opacity(
                                  opacity: _playsTrophySequence
                                      ? _postTrophyController.value
                                      : 1.0,
                                  child: child,
                                ),
                              );
                            },
                            child: Column(
                              children: [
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
                                    textStyle:
                                        textTheme.headlineMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.outline,
                                    ),
                                    onPressed: () {
                                      widget.onStopSounds?.call();
                                      Navigator.of(context).pop(
                                        widget.hasNextLevel
                                            ? WinDialogAction.nextLevel
                                            : WinDialogAction.backToLevels,
                                      );
                                    },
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
                                    onPressed: () {
                                      widget.onStopSounds?.call();
                                      Navigator.of(context).pop(
                                        WinDialogAction.replay,
                                      );
                                    },
                                  ),
                                ),
                              ],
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
