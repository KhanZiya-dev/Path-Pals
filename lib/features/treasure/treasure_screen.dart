import 'dart:async';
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

/// Treasure chest reward screen with full unlock, lid-open, coin-burst,
/// and flying-coin-counter animation.
class TreasureScreen extends ConsumerStatefulWidget {
  const TreasureScreen({super.key});

  @override
  ConsumerState<TreasureScreen> createState() => _TreasureScreenState();
}

class _TreasureScreenState extends ConsumerState<TreasureScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int _timelineMs = 3850;

  late final AnimationController _chestController;
  late final AnimationController _idleController;
  late final AudioService _audio;

  final GlobalKey _chestKey = GlobalKey();
  final GlobalKey _coinChipKey = GlobalKey();
  final List<Timer> _soundTimers = <Timer>[];

  bool _isOpening = false;
  bool _isDone = false;
  bool _reduceMotionApplied = false;
  int _oldCoins = 0;
  int _displayedCoins = 0;
  bool _noKeyTapped = false;
  Offset? _coinTargetOffset;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audio = ref.read(audioServiceProvider);
    _chestController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _timelineMs),
    )..addListener(_onTimelineTick);
    _chestController.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _isOpening = false;
          _isDone = true;
          _displayedCoins = _oldCoins + AppStrings.treasureRewardCoins;
        });
      }
    });
    _idleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (disableAnimations) {
      _idleController.stop();
      _idleController.value = 0;
      _reduceMotionApplied = true;
    } else if (!_isOpening && !_isDone && !_idleController.isAnimating) {
      _reduceMotionApplied = false;
      _idleController.repeat();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _cancelSoundTimers();
      unawaited(_audio.stopRewardSfx());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelSoundTimers();
    unawaited(_audio.stopRewardSfx());
    _chestController.dispose();
    _idleController.dispose();
    super.dispose();
  }

  void _cancelSoundTimers() {
    for (final timer in _soundTimers) {
      timer.cancel();
    }
    _soundTimers.clear();
  }

  void _scheduleSounds() {
    _cancelSoundTimers();
    _audio.playKeyUnlock();
    _soundTimers.addAll([
      Timer(const Duration(milliseconds: 1700), () {
        if (mounted) _audio.playChestShake();
      }),
      Timer(const Duration(milliseconds: 2200), () {
        if (mounted) _audio.playLidOpen();
      }),
      Timer(const Duration(milliseconds: 2450), () {
        if (mounted) _audio.playCoins();
      }),
      Timer(const Duration(milliseconds: 3200), () {
        if (mounted) _audio.playCoins();
      }),
    ]);
  }

  void _onTimelineTick() {
    final t = _chestController.value * TreasureChestArt.totalDurationSeconds;
    if (t >= 3.15) {
      final p = ((t - 3.15) / 0.60).clamp(0.0, 1.0);
      final counted =
          _oldCoins + (AppStrings.treasureRewardCoins * p).round();
      if (counted != _displayedCoins) {
        setState(() => _displayedCoins = counted);
      }
    }
  }

  void _measureCoinTarget() {
    final chestBox =
        _chestKey.currentContext?.findRenderObject() as RenderBox?;
    final chipBox =
        _coinChipKey.currentContext?.findRenderObject() as RenderBox?;
    if (chestBox == null || chipBox == null) return;
    final chipCenterGlobal =
        chipBox.localToGlobal(chipBox.size.center(Offset.zero));
    _coinTargetOffset = chestBox.globalToLocal(chipCenterGlobal);
  }

  Future<void> _onOpenChest() async {
    // Guard against double taps.
    if (_isOpening || _isDone) return;

    final progress = ref.read(progressProvider);
    if (progress.keys < AppStrings.treasureKeyCost) {
      setState(() => _noKeyTapped = true);
      return;
    }

    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final oldCoins = progress.coins;

    // Lock UI synchronously before awaiting storage write.
    setState(() {
      _isOpening = true;
      _noKeyTapped = false;
      _oldCoins = oldCoins;
      _displayedCoins = oldCoins;
    });

    // Spend 1 key and save +150 coins BEFORE the animation starts.
    final opened =
        await ref.read(progressProvider.notifier).openTreasureChest();
    if (!mounted) return;
    if (!opened) {
      setState(() {
        _isOpening = false;
        _noKeyTapped = true;
      });
      return;
    }

    _idleController.stop();
    _measureCoinTarget();

    if (disableAnimations || _reduceMotionApplied) {
      _cancelSoundTimers();
      _chestController.value = 1.0;
      setState(() {
        _isOpening = false;
        _isDone = true;
        _displayedCoins = oldCoins + AppStrings.treasureRewardCoins;
      });
      return;
    }

    _scheduleSounds();
    await _chestController.forward(from: 0.0);
  }

  void _resetForAnother() {
    _audio.playTileTap();
    _cancelSoundTimers();
    unawaited(_audio.stopRewardSfx());
    _chestController.reset();
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    setState(() {
      _isOpening = false;
      _isDone = false;
      _noKeyTapped = false;
      _displayedCoins = ref.read(progressProvider).coins;
    });
    if (!disableAnimations) {
      _idleController.repeat();
    }
  }

  void _exitScreen() {
    _cancelSoundTimers();
    unawaited(_audio.stopRewardSfx());
    _audio.playTileTap();
    if (context.canPop()) {
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final hasKey = progress.keys >= AppStrings.treasureKeyCost;
    final shownCoins = (_isOpening || _isDone) ? _displayedCoins : progress.coins;
    final textTheme = Theme.of(context).textTheme;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _cancelSoundTimers();
          unawaited(_audio.stopRewardSfx());
          _audio.playTileTap();
        }
      },
      child: Scaffold(
        body: JungleBackground(
          showLeaves: true,
          showHill: true,
          hillTopFraction: 0.66,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final compact = constraints.maxHeight < 700;
                final chestWidth = compact ? 132.0 : 162.0;
                final keyTailSpace = compact ? 56.0 : 68.0;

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
                                  onPressed: _exitScreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSizes.spaceXs),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      KeyChip(keysCount: progress.keys),
                                      const SizedBox(width: 6),
                                      CoinChip(
                                        key: _coinChipKey,
                                        coins: shownCoins,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.spaceXs),
                        WoodBanner(
                          title: AppStrings.treasureTitle,
                          fontSize: compact ? 32 : 40,
                          angle: -0.035,
                          padding: EdgeInsets.symmetric(
                            horizontal: compact ? 22 : 30,
                            vertical: compact ? 6 : 10,
                          ),
                        ),
                        const SizedBox(height: AppSizes.spaceXs),
                        Padding(
                          padding: EdgeInsets.only(bottom: keyTailSpace),
                          child: AnimatedBuilder(
                            animation: Listenable.merge([
                              _chestController,
                              _idleController,
                            ]),
                            builder: (_, _) => GestureDetector(
                              key: _chestKey,
                              onTap: (_isOpening || _isDone)
                                  ? null
                                  : _onOpenChest,
                              child: TreasureChestArt(
                                width: chestWidth,
                                isOpeningOrOpen: _isOpening || _isDone,
                                elapsedSeconds: _chestController.value *
                                    TreasureChestArt.totalDurationSeconds,
                                idlePhase: _idleController.value,
                                coinTargetOffset: _coinTargetOffset,
                                rewardCoins: AppStrings.treasureRewardCoins,
                              ),
                            ),
                          ),
                        ),
                        if (!_isDone) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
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
                                const CoinIcon(size: 32),
                                const SizedBox(width: 8),
                                Text(
                                  '+${AppStrings.treasureRewardCoins}',
                                  style: textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _isOpening
                                ? 'Opening...'
                                : (hasKey && !_noKeyTapped
                                    ? 'Use ${AppStrings.treasureKeyCost} ${AppStrings.treasureKeyCost == 1 ? 'key' : 'keys'} to open!'
                                    : 'You need a key'),
                            textAlign: TextAlign.center,
                            style: textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.surface,
                            ),
                          ),
                          const SizedBox(height: AppSizes.spaceXs),
                          SizedBox(
                            width: 220,
                            child: CartoonButton(
                              label: AppStrings.collectLabel,
                              backgroundColor: (hasKey && !_isOpening)
                                  ? AppColors.primary
                                  : AppColors.lockedSurface,
                              foregroundColor: AppColors.outline,
                              minHeight: compact ? 56 : 64,
                              expandWidth: true,
                              textStyle: textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                              onPressed: (hasKey && !_isOpening)
                                  ? _onOpenChest
                                  : null,
                            ),
                          ),
                        ] else ...[
                          const SizedBox(height: AppSizes.spaceXs),
                          if (hasKey) ...[
                            SizedBox(
                              width: 230,
                              child: CartoonButton(
                                label: 'Open another',
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.outline,
                                minHeight: compact ? 56 : 64,
                                expandWidth: true,
                                textStyle: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.outline,
                                ),
                                onPressed: _resetForAnother,
                              ),
                            ),
                            const SizedBox(height: AppSizes.spaceXs),
                          ],
                          SizedBox(
                            width: 190,
                            child: CartoonButton(
                              label: 'Done',
                              backgroundColor:
                                  hasKey ? AppColors.surface : AppColors.primary,
                              foregroundColor: AppColors.outline,
                              minHeight: compact ? 52 : 60,
                              expandWidth: true,
                              textStyle: textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                              onPressed: _exitScreen,
                            ),
                          ),
                        ],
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
