import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_durations.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptic_utils.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../core/widgets/jungle_background.dart';
import '../../core/widgets/key_chip.dart';
import '../../data/models/animal_type.dart';
import '../../data/models/level_data.dart';
import '../../data/models/tile_data.dart';
import '../../data/repositories/level_repository.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';
import '../../game/engine/game_controller.dart';
import '../../game/engine/path_finder.dart';
import '../../game/widgets/cartoon_props.dart';
import '../../game/widgets/grid_widget.dart';
import 'widgets/try_again_dialog.dart';
import 'widgets/win_dialog.dart';

/// Loads [LevelData] from [LevelRepository] and displays the playable puzzle.
class GameScreen extends ConsumerWidget {
  const GameScreen({
    super.key,
    required this.levelId,
  });

  final int levelId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final levelAsync = ref.watch(levelByIdProvider(levelId));

    return levelAsync.when(
      data: (level) => _PlayableGameView(
        key: ValueKey('level_view_${level.id}'),
        level: level,
      ),
      loading: () => const Scaffold(
        body: JungleBackground(
          showHill: false,
          showLeaves: false,
          child: Center(child: _FlatLoadingDots()),
        ),
      ),
      error: (error, _) => Scaffold(
        body: JungleBackground(
          showHill: false,
          showLeaves: false,
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.spaceMd),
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
                        'Level $levelId unavailable',
                        style: Theme.of(context).textTheme.headlineMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSizes.spaceMd),
                      CartoonButton(
                        label: AppStrings.backTooltip,
                        backgroundColor: AppColors.primary,
                        onPressed: () => context.pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayableGameView extends ConsumerStatefulWidget {
  const _PlayableGameView({
    super.key,
    required this.level,
  });

  final LevelData level;

  @override
  ConsumerState<_PlayableGameView> createState() => _PlayableGameViewState();
}

class _PlayableGameViewState extends ConsumerState<_PlayableGameView>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final GameController _controller;
  late final AnimationController _walkStepController;
  late final AnimationController _failController;
  late final AnimationController _hintPulseController;

  // Scoped UI notifiers so tapping a tile never rebuilds the whole screen.
  final ValueNotifier<bool> _hasTappedOnce = ValueNotifier<bool>(false);
  final ValueNotifier<bool> _isInteractive = ValueNotifier<bool>(true);
  final ValueNotifier<int> _starCount = ValueNotifier<int>(0);
  final ValueNotifier<String?> _failBanner = ValueNotifier<String?>(null);

  Timer? _saveDebounceTimer;
  late final GridPos? _tutorialTilePos;
  late final GridPos? _lockBubbleTilePos;

  late GridPos _walkerFrom;
  late GridPos _walkerTo;
  final Set<GridPos> _collectedStars = <GridPos>{};

  WalkOutcome? _failOutcome;
  FailReason _failReason = FailReason.none;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = GameController(widget.level);
    _tutorialTilePos = _computeTutorialTilePos(widget.level);
    _lockBubbleTilePos = _computeLockBubblePos(widget.level);
    _initWalkerAtStart(widget.level);

    _walkStepController = AnimationController(
      vsync: this,
      duration: _stepDurationFor(widget.level.animal),
    );
    _failController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _hintPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    unawaited(_restoreMidLevelProgress());
  }

  @override
  void dispose() {
    _cancelPendingSave();
    WidgetsBinding.instance.removeObserver(this);
    _hasTappedOnce.dispose();
    _isInteractive.dispose();
    _starCount.dispose();
    _failBanner.dispose();
    _walkStepController.dispose();
    _failController.dispose();
    _hintPulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_flushMidLevelSave());
    }
  }

  GridPos? _computeTutorialTilePos(LevelData level) {
    if (level.id != 1) return null;
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final pos = GridPos(r, c);
        if (level.tileAt(pos).isRotatable) return pos;
      }
    }
    return null;
  }

  GridPos? _computeLockBubblePos(LevelData level) {
    if (level.id != 3) return null;
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final pos = GridPos(r, c);
        if (level.tileAt(pos).locked) return pos;
      }
    }
    return null;
  }

  void _cancelPendingSave() {
    _saveDebounceTimer?.cancel();
    _saveDebounceTimer = null;
  }

  void _scheduleMidLevelSave() {
    _cancelPendingSave();
    _saveDebounceTimer = Timer(const Duration(milliseconds: 500), () {
      _saveDebounceTimer = null;
      unawaited(_persistMidLevelProgressNow());
    });
  }

  Future<void> _flushMidLevelSave() async {
    _cancelPendingSave();
    await _persistMidLevelProgressNow();
  }

  Future<void> _restoreMidLevelProgress() async {
    final saved =
        await ref.read(progressRepositoryProvider).loadLevelInProgress();
    if (!mounted || saved == null || saved.levelId != widget.level.id) return;
    if (_hasTappedOnce.value || _controller.state.isWalking) return;

    final resumed = widget.level.withRotations(saved.rotations);
    if (resumed == widget.level) return;
    _controller.loadLevel(widget.level, resumedState: resumed);
    _hasTappedOnce.value = true;
    _initWalkerAtStart(resumed);
  }

  Future<void> _persistMidLevelProgressNow() async {
    final state = _controller.state;
    if (state.isCompleted) return;
    if (state.currentLevel == state.initialLevel) {
      await ref.read(progressRepositoryProvider).clearLevelInProgress();
      return;
    }
    await ref.read(progressRepositoryProvider).saveLevelInProgress(
          LevelInProgress(
            levelId: state.currentLevel.id,
            rotations: state.currentLevel.rotationsMatrix,
          ),
        );
  }

  Duration _stepDurationFor(AnimalType animal) =>
      animal == AnimalType.tortoise
          ? AppDurations.tortoiseWalk
          : AppDurations.animalWalk;

  void _syncInteractive() {
    final s = _controller.state;
    _isInteractive.value = !s.isWalking && !s.isCompleted;
  }

  void _initWalkerAtStart(LevelData level) {
    final start = level.findFirst(TileType.start) ?? const GridPos(0, 0);
    _walkerFrom = start;
    _walkerTo = start;
    _collectedStars.clear();
    _starCount.value = 0;
    _failOutcome = null;
    _failReason = FailReason.none;
    _failBanner.value = null;
  }

  void _replayLevel() {
    _cancelPendingSave();
    _walkStepController.stop();
    _failController.stop();
    _hintPulseController.stop();
    _hintPulseController.value = 0;
    _controller.loadLevel(widget.level);
    unawaited(ref.read(progressRepositoryProvider).clearLevelInProgress());
    setState(() {
      _hasTappedOnce.value = false;
      _initWalkerAtStart(widget.level);
      _syncInteractive();
    });
  }

  Color _bgForAnimal(AnimalType animal) => switch (animal) {
        AnimalType.monkey => AppColors.skyBackground,
        AnimalType.fish => const Color(0xFFCDE9F9),
        AnimalType.tortoise => const Color(0xFFD5F0DC),
      };

  /// Hot path: rebuilds ONLY the tapped tile (no full-screen `setState`,
  /// no solver call, debounced save).
  void _onTileTap(GridPos pos) {
    final audio = ref.read(audioServiceProvider);
    unawaited(audio.startOrResumeMusic());

    final rotated = _controller.tapTile(pos);
    if (!rotated) return;

    audio.playTileTap();
    _hasTappedOnce.value = true;
    _failBanner.value = null;
    _scheduleMidLevelSave();
  }

  void _onUndoTap() {
    if (_controller.state.isWalking || !_controller.state.canUndo) return;
    ref.read(audioServiceProvider).playTileTap();
    final undone = _controller.undoLastRotation();
    if (!undone) return;
    _failBanner.value = null;
    _scheduleMidLevelSave();
  }

  void _onResetTap() {
    if (_controller.state.isWalking) return;
    ref.read(audioServiceProvider).playTileTap();
    _cancelPendingSave();
    _controller.resetGrid();
    unawaited(ref.read(progressRepositoryProvider).clearLevelInProgress());
    _failBanner.value = null;
  }

  void _onHintTap() {
    if (_controller.state.isWalking || _controller.state.isCompleted) return;
    ref.read(audioServiceProvider).playTileTap();
    final suggestion = _controller.requestHint();
    if (suggestion != null) {
      _hasTappedOnce.value = true;
    }
  }

  void _onShowSolutionTap() {
    if (_controller.state.isWalking || _controller.state.isCompleted) return;
    ref.read(audioServiceProvider).playStarCollect();
    final applied = _controller.applySolution();
    if (!applied) return;
    _hasTappedOnce.value = true;
    _failBanner.value = null;
    _scheduleMidLevelSave();
  }

  void _onStopTap() {
    ref.read(audioServiceProvider).playTileTap();
    _walkStepController.stop();
    _controller.stopWalk();
    setState(() {
      _initWalkerAtStart(_controller.state.currentLevel);
      _walkStepController.value = 0;
      _syncInteractive();
    });
  }

  Future<void> _onGoTap() async {
    if (_controller.state.isWalking) return;

    final audio = ref.read(audioServiceProvider);
    unawaited(audio.startOrResumeMusic());
    audio.playTileTap();

    final result = _controller.startWalk();
    final level = _controller.state.currentLevel;
    _walkStepController.duration = _stepDurationFor(level.animal);

    setState(() {
      _initWalkerAtStart(level);
      _syncInteractive();
    });

    final path = result.path;
    if (path.isNotEmpty && level.tileAt(path.first).hasStar) {
      setState(() {
        _collectedStars.add(path.first);
        _starCount.value = _collectedStars.length.clamp(0, 3);
      });
      HapticUtils.mediumPop();
      audio.playStarCollect();
    }

    for (var i = 0; i < path.length - 1; i++) {
      if (!mounted || !_controller.state.isWalking) return;
      setState(() {
        _walkerFrom = path[i];
        _walkerTo = path[i + 1];
      });
      audio.playWalkStep();
      await _walkStepController.forward(from: 0);
      if (!mounted || !_controller.state.isWalking) return;

      final reached = path[i + 1];
      if (level.tileAt(reached).hasStar) {
        setState(() {
          _collectedStars.add(reached);
          _starCount.value = _collectedStars.length.clamp(0, 3);
        });
        HapticUtils.mediumPop();
        audio.playStarCollect();
      }
    }

    if (!mounted || !_controller.state.isWalking) return;
    _controller.finishWalk();
    _syncInteractive();
    _updateHintPulse();

    if (result.isSuccess) {
      // Cancel pending debounced save so stale in-progress state cannot overwrite completion.
      _cancelPendingSave();
      audio.playSuccess();
      await ref.read(progressProvider.notifier).completeLevel(
            levelId: level.id,
            starsEarned: result.starsEarned,
            coinsEarned: result.coinsEarned,
          );
      if (!mounted) return;
      await _showWinDialog(result);
    } else {
      audio.playFail(isSplash: result.failReason == FailReason.wrongTerrain);
      final bannerText =
          result.failReason == FailReason.lion || path.length > 2
              ? AppStrings.almostThere
              : AppStrings.tryAgain;
      setState(() {
        _failOutcome = result.outcome;
        _failReason = result.failReason;
        _failBanner.value = bannerText;
      });
      await _failController.forward(from: 0);
      if (!mounted) return;
      final equipped = ref.read(progressProvider).outfitFor(level.animal);
      final action = await TryAgainDialog.show(
        context,
        animal: level.animal,
        failReason: result.failReason,
        message: bannerText,
        equippedItems: equipped,
      );
      if (!mounted) return;
      setState(() {
        _initWalkerAtStart(_controller.state.currentLevel);
        _walkStepController.value = 0;
        _failController.value = 0;
      });
      if (action == TryAgainAction.showHint) {
        _onHintTap();
      }
    }
  }

  void _updateHintPulse() {
    if (_controller.state.shouldPulseHint) {
      if (!_hintPulseController.isAnimating) {
        _hintPulseController.repeat(reverse: true);
      }
    } else {
      _hintPulseController.stop();
      _hintPulseController.value = 0;
    }
  }

  Future<void> _showWinDialog(WalkResult result) async {
    final animal = _controller.state.currentLevel.animal;
    final equipped = ref.read(progressProvider).outfitFor(animal);
    final action = await WinDialog.show(
      context,
      animal: animal,
      starsEarned: result.starsEarned,
      coinsEarned: result.coinsEarned,
      keysEarned: 1,
      bonusCoins: result.bonusCoins,
      equippedItems: equipped,
      hasNextLevel: widget.level.id < AppStrings.totalLevels,
    );
    if (!mounted) return;

    switch (action) {
      case WinDialogAction.replay:
        _replayLevel();
      case WinDialogAction.nextLevel:
        context.pushReplacement('/game/${widget.level.id + 1}');
      case WinDialogAction.backToLevels:
      case null:
        context.pop();
    }
  }

  String _basePrompt(LevelData level, bool hasTapped) {
    if (level.id == 7 && !hasTapped) {
      return 'Water only!';
    }
    return switch (level.animal) {
      AnimalType.monkey => 'Grab the stars on the way to my banana!',
      AnimalType.fish => 'Swim the river to my seaweed!',
      AnimalType.tortoise => 'Make a path to my lettuce!',
    };
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final level = widget.level;
    final equipped = progress.outfitFor(level.animal);

    return Scaffold(
      body: JungleBackground(
        backgroundColor: _bgForAnimal(level.animal),
        showLeaves: false,
        showHill: false,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.spaceSm),
            child: Column(
              children: [
                _GameTopBar(
                  levelId: level.id,
                  hintPulseController: _hintPulseController,
                  shouldPulseListenable: _controller.shouldPulseHintNotifier,
                  isWalkingListenable: _controller.isWalkingNotifier,
                  onBackTap: () {
                    ref.read(audioServiceProvider).playTileTap();
                    unawaited(_flushMidLevelSave());
                    context.pop();
                  },
                  onHintTap: _onHintTap,
                ),
                const SizedBox(height: AppSizes.spaceXs),
                Row(
                  children: [
                    const Spacer(),
                    ValueListenableBuilder<int>(
                      valueListenable: _starCount,
                      builder: (_, count, _) =>
                          _StarProgressRow(collectedCount: count),
                    ),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: KeyChip(keysCount: progress.keys),
                        ),
                      ),
                    ),
                  ],
                ),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _controller.canShowSolutionNotifier,
                    _controller.isWalkingNotifier,
                  ]),
                  builder: (_, _) {
                    if (!_controller.canShowSolutionNotifier.value) {
                      return const SizedBox.shrink();
                    }
                    final walking = _controller.isWalkingNotifier.value;
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: CartoonButton(
                        label: AppStrings.showSolutionLabel,
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.outline,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.spaceSm,
                          vertical: 6,
                        ),
                        minHeight: 38,
                        onPressed: walking ? null : _onShowSolutionTap,
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSizes.spaceXs),
                Expanded(
                  child: AnimatedBuilder(
                    animation: Listenable.merge(
                      [_walkStepController, _failController],
                    ),
                    builder: (_, _) => GridWidget(
                      controller: _controller,
                      level: level,
                      onTileTap: _onTileTap,
                      walkerFrom: _walkerFrom,
                      walkerTo: _walkerTo,
                      walkerProgress: _walkStepController.value,
                      collectedStars: _collectedStars,
                      isInteractiveListenable: _isInteractive,
                      hintedPosListenable: _controller.hintedPosNotifier,
                      hasTappedOnceListenable: _hasTappedOnce,
                      tutorialTilePos: _tutorialTilePos,
                      lockBubbleTilePos: _lockBubbleTilePos,
                      failOutcome: _failOutcome,
                      failReason: _failReason,
                      failAnimProgress: _failController.value,
                      equippedItems: equipped,
                    ),
                  ),
                ),
                const SizedBox(height: AppSizes.spaceXs),
                ListenableBuilder(
                  listenable: Listenable.merge([_failBanner, _hasTappedOnce]),
                  builder: (_, _) {
                    final banner = _failBanner.value;
                    final hasTapped = _hasTappedOnce.value;
                    return _AnimalSpeechStrip(
                      animal: level.animal,
                      equippedItems: equipped,
                      message: banner ?? _basePrompt(level, hasTapped),
                      mood: banner != null ? AnimalMood.fail : AnimalMood.idle,
                      isWaterBubble:
                          level.id == 7 && !hasTapped && banner == null,
                      isAlertBubble: banner != null,
                    );
                  },
                ),
                const SizedBox(height: AppSizes.spaceXs),
                ListenableBuilder(
                  listenable: Listenable.merge([
                    _controller.isWalkingNotifier,
                    _controller.canUndoNotifier,
                    _controller.isCompletedNotifier,
                  ]),
                  builder: (_, _) {
                    final walking = _controller.isWalkingNotifier.value;
                    final canUndo = _controller.canUndoNotifier.value &&
                        !walking &&
                        !_controller.isCompletedNotifier.value;
                    return _GameBottomBar(
                      isWalking: walking,
                      canUndo: canUndo,
                      onResetTap: _onResetTap,
                      onUndoTap: _onUndoTap,
                      onGoTap: _onGoTap,
                      onStopTap: _onStopTap,
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GameTopBar extends StatelessWidget {
  const _GameTopBar({
    required this.levelId,
    required this.hintPulseController,
    required this.shouldPulseListenable,
    required this.isWalkingListenable,
    required this.onBackTap,
    required this.onHintTap,
  });

  final int levelId;
  final AnimationController hintPulseController;
  final ValueNotifier<bool> shouldPulseListenable;
  final ValueNotifier<bool> isWalkingListenable;
  final VoidCallback onBackTap;
  final VoidCallback onHintTap;

  @override
  Widget build(BuildContext context) {
    final btnTextStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.outline,
        );

    return Row(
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              textStyle: btnTextStyle,
              onPressed: onBackTap,
            ),
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'Level $levelId',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.outline,
                    ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        ListenableBuilder(
          listenable: Listenable.merge([
            shouldPulseListenable,
            isWalkingListenable,
            hintPulseController,
          ]),
          builder: (_, _) {
            final shouldPulse = shouldPulseListenable.value;
            final walking = isWalkingListenable.value;
            final pulseScale =
                shouldPulse ? 1.0 + hintPulseController.value * 0.08 : 1.0;
            return Tooltip(
              message: AppStrings.hintTooltip,
              child: Transform.scale(
                scale: pulseScale,
                child: SizedBox(
                  width: 84,
                  child: CartoonButton(
                    label: AppStrings.hintTooltip,
                    backgroundColor:
                        shouldPulse ? AppColors.primary : AppColors.surface,
                    foregroundColor: AppColors.outline,
                    minHeight: 48,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    textStyle: btnTextStyle,
                    onPressed: walking ? null : onHintTap,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _StarProgressRow extends StatelessWidget {
  const _StarProgressRow({required this.collectedCount});

  final int collectedCount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final filled = index < collectedCount;
        return AnimatedScale(
          scale: filled ? 1.15 : 1.0,
          duration: AppDurations.starCollect,
          curve: Curves.elasticOut,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: StarSvgIcon(size: 34, filled: filled),
          ),
        );
      }),
    );
  }
}

class _AnimalSpeechStrip extends StatelessWidget {
  const _AnimalSpeechStrip({
    required this.animal,
    required this.equippedItems,
    required this.message,
    required this.mood,
    this.isWaterBubble = false,
    this.isAlertBubble = false,
  });

  final AnimalType animal;
  final List<String> equippedItems;
  final String message;
  final AnimalMood mood;
  final bool isWaterBubble;
  final bool isAlertBubble;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = isAlertBubble
        ? AppColors.primary
        : (isWaterBubble ? AppColors.waterTile : AppColors.surface);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CartoonAnimal(
          animal: animal,
          size: 64,
          mood: mood,
          equippedItems: equippedItems,
        ),
        const SizedBox(width: AppSizes.spaceXs),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.spaceSm,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
              ),
              border: Border.all(
                color: AppColors.outline,
                width: AppSizes.outlineWidth,
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.buttonShadow,
                  offset: Offset(0, 3),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.outline,
                  ),
            ),
          ),
        ),
      ],
    );
  }
}

class _GameBottomBar extends StatelessWidget {
  const _GameBottomBar({
    required this.isWalking,
    required this.canUndo,
    required this.onResetTap,
    required this.onUndoTap,
    required this.onGoTap,
    required this.onStopTap,
  });

  final bool isWalking;
  final bool canUndo;
  final VoidCallback onResetTap;
  final VoidCallback onUndoTap;
  final VoidCallback onGoTap;
  final VoidCallback onStopTap;

  @override
  Widget build(BuildContext context) {
    final compactStyle = Theme.of(context).textTheme.titleMedium?.copyWith(
          color: AppColors.outline,
        );

    return Row(
      children: [
        Expanded(
          flex: 3,
          child: CartoonButton(
            label: 'Reset',
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.outline,
            minHeight: 62,
            expandWidth: true,
            textStyle: compactStyle,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            onPressed: isWalking ? null : onResetTap,
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        Expanded(
          flex: 3,
          child: Tooltip(
            message: AppStrings.undoTooltip,
            child: Opacity(
              opacity: canUndo ? 1.0 : 0.55,
              child: CartoonButton(
                label: AppStrings.undoTooltip,
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.outline,
                minHeight: 62,
                expandWidth: true,
                textStyle: compactStyle,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                onPressed: canUndo ? onUndoTap : null,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.spaceXs),
        Expanded(
          flex: 4,
          child: isWalking
              ? CartoonButton(
                  label: 'STOP',
                  backgroundColor: AppColors.outline,
                  foregroundColor: AppColors.surface,
                  minHeight: 62,
                  expandWidth: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceXs,
                    vertical: 8,
                  ),
                  onPressed: onStopTap,
                )
              : CartoonButton(
                  label: AppStrings.goButton,
                  backgroundColor: AppColors.danger,
                  foregroundColor: AppColors.surface,
                  minHeight: 62,
                  expandWidth: true,
                  textStyle:
                      Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: AppColors.surface,
                          ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSizes.spaceXs,
                    vertical: 8,
                  ),
                  onPressed: onGoTap,
                ),
        ),
      ],
    );
  }
}

/// Flat outlined loading indicator replacing Material `CircularProgressIndicator`.
class _FlatLoadingDots extends StatelessWidget {
  const _FlatLoadingDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final color in const [
          AppColors.primary,
          AppColors.secondary,
          AppColors.danger,
        ]) ...[
          Container(
            width: 18,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.outline, width: 3),
            ),
          ),
        ],
      ],
    );
  }
}
