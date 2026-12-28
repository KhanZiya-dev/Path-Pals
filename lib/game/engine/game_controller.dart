import 'package:flutter/foundation.dart';

import '../../data/models/level_data.dart';
import '../../data/models/tile_data.dart';
import 'path_finder.dart';

/// Immutable per-tile render state pairing logical [TileData] with cumulative
/// [turns] so each tile animates independently without rebuilding the grid.
@immutable
class TileViewState {
  const TileViewState({
    required this.tile,
    required this.turns,
  });

  final TileData tile;
  final double turns;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileViewState && tile == other.tile && turns == other.turns;

  @override
  int get hashCode => Object.hash(tile, turns);
}

/// Immutable gameplay state for an active level session (PRD v1.1).
@immutable
class GameSessionState {
  const GameSessionState({
    required this.initialLevel,
    required this.currentLevel,
    this.lastWalk,
    this.isWalking = false,
    this.failedAttempts = 0,
    this.hintsUsed = 0,
    this.canUndo = false,
    this.hintedTile,
  });

  factory GameSessionState.forLevel(LevelData level) => GameSessionState(
        initialLevel: level,
        currentLevel: level,
      );

  final LevelData initialLevel;
  final LevelData currentLevel;
  final WalkResult? lastWalk;
  final bool isWalking;
  final int failedAttempts;
  final int hintsUsed;
  final bool canUndo;
  final HintSuggestion? hintedTile;

  /// UX 6.5: Hint button pulses after 2 failed attempts on a level.
  bool get shouldPulseHint => failedAttempts >= 2 && !isCompleted;

  /// F11 & UX 6.5: After 3 hints, offer "Show solution".
  bool get canShowSolution => hintsUsed >= 3 && !isCompleted;

  bool get isCompleted => lastWalk?.isSuccess ?? false;

  GameSessionState copyWith({
    LevelData? initialLevel,
    LevelData? currentLevel,
    WalkResult? lastWalk,
    bool clearLastWalk = false,
    bool? isWalking,
    int? failedAttempts,
    int? hintsUsed,
    bool? canUndo,
    HintSuggestion? hintedTile,
    bool clearHint = false,
  }) {
    return GameSessionState(
      initialLevel: initialLevel ?? this.initialLevel,
      currentLevel: currentLevel ?? this.currentLevel,
      lastWalk: clearLastWalk ? null : (lastWalk ?? this.lastWalk),
      isWalking: isWalking ?? this.isWalking,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      canUndo: canUndo ?? this.canUndo,
      hintedTile: clearHint ? null : (hintedTile ?? this.hintedTile),
    );
  }
}

/// Pure controller managing tile taps, undo (F15), walk evaluation, resets,
/// hints, and show-solution (F11), with per-tile [ValueNotifier]s so tapping
/// a tile only rebuilds that single tile.
class GameController extends ChangeNotifier {
  GameController(LevelData level)
      : _state = GameSessionState.forLevel(level),
        canUndoNotifier = ValueNotifier<bool>(false),
        hintedPosNotifier = ValueNotifier<GridPos?>(null),
        isWalkingNotifier = ValueNotifier<bool>(false),
        isCompletedNotifier = ValueNotifier<bool>(false),
        shouldPulseHintNotifier = ValueNotifier<bool>(false),
        canShowSolutionNotifier = ValueNotifier<bool>(false) {
    _rebuildTileNotifiers(level);
  }

  GameSessionState _state;
  GameSessionState get state => _state;

  final List<LevelData> _undoStack = <LevelData>[];
  final Map<GridPos, ValueNotifier<TileViewState>> _tileNotifiers =
      <GridPos, ValueNotifier<TileViewState>>{};

  /// Scoped UI notifiers so `GameScreen` avoids full-screen rebuilds on tile taps.
  final ValueNotifier<bool> canUndoNotifier;
  final ValueNotifier<GridPos?> hintedPosNotifier;
  final ValueNotifier<bool> isWalkingNotifier;
  final ValueNotifier<bool> isCompletedNotifier;
  final ValueNotifier<bool> shouldPulseHintNotifier;
  final ValueNotifier<bool> canShowSolutionNotifier;

  ValueNotifier<TileViewState> tileNotifierAt(GridPos pos) =>
      _tileNotifiers[pos]!;

  /// Returns shortest rotational turn delta (`-0.25`, `0`, `+0.25`, or `+0.5`),
  /// never spinning 270° the long way around.
  static double shortestTurnDelta(int fromRotation, int toRotation) {
    final diff = ((toRotation - fromRotation) % 4 + 4) % 4;
    return switch (diff) {
      0 => 0.0,
      1 => 0.25,
      2 => 0.5,
      3 => -0.25,
      _ => 0.0,
    };
  }

  void _rebuildTileNotifiers(LevelData level) {
    final nextPositions = <GridPos>{};
    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final pos = GridPos(r, c);
        nextPositions.add(pos);
        final tile = level.tileAt(pos);
        final existing = _tileNotifiers[pos];
        final nextState = TileViewState(
          tile: tile,
          turns: tile.rotation * 0.25,
        );
        if (existing != null) {
          existing.value = nextState;
        } else {
          _tileNotifiers[pos] = ValueNotifier<TileViewState>(nextState);
        }
      }
    }
    final staleKeys =
        _tileNotifiers.keys.where((k) => !nextPositions.contains(k)).toList();
    for (final key in staleKeys) {
      _tileNotifiers.remove(key)?.dispose();
    }
  }

  void _syncScopedNotifiers() {
    canUndoNotifier.value = _state.canUndo;
    hintedPosNotifier.value = _state.hintedTile?.position;
    isWalkingNotifier.value = _state.isWalking;
    isCompletedNotifier.value = _state.isCompleted;
    shouldPulseHintNotifier.value = _state.shouldPulseHint;
    canShowSolutionNotifier.value = _state.canShowSolution;
  }

  void _syncTilesShortest(LevelData previous, LevelData next) {
    for (var r = 0; r < next.rows; r++) {
      for (var c = 0; c < next.cols; c++) {
        final pos = GridPos(r, c);
        final oldTile = previous.tileAt(pos);
        final newTile = next.tileAt(pos);
        if (oldTile == newTile) continue;
        final notifier = _tileNotifiers[pos];
        if (notifier == null) continue;
        final delta = shortestTurnDelta(oldTile.rotation, newTile.rotation);
        notifier.value = TileViewState(
          tile: newTile,
          turns: notifier.value.turns + delta,
        );
      }
    }
  }

  void loadLevel(LevelData level, {LevelData? resumedState}) {
    _undoStack.clear();
    final active = resumedState ?? level;
    _state = GameSessionState(
      initialLevel: level,
      currentLevel: active,
      canUndo: false,
    );
    _rebuildTileNotifiers(active);
    _syncScopedNotifiers();
    notifyListeners();
  }

  /// Rotates the tapped tile +90° forward (always `+0.25` turns, never back).
  /// Updates only that tile's [ValueNotifier].
  bool tapTile(GridPos pos) {
    if (_state.isWalking || _state.isCompleted) return false;
    if (!_state.currentLevel.inBounds(pos)) return false;

    final tile = _state.currentLevel.tileAt(pos);
    if (!tile.isRotatable) {
      return false;
    }

    final previous = _state.currentLevel;
    final nextLevel = previous.rotateTileAt(pos);
    final nextTile = nextLevel.tileAt(pos);

    _undoStack.add(previous);
    _state = _state.copyWith(
      currentLevel: nextLevel,
      clearLastWalk: true,
      clearHint: true,
      canUndo: true,
    );

    final notifier = _tileNotifiers[pos];
    if (notifier != null) {
      notifier.value = TileViewState(
        tile: nextTile,
        turns: notifier.value.turns + 0.25,
      );
    }
    _syncScopedNotifiers();
    notifyListeners();
    return true;
  }

  /// Undoes the last tile rotation (F15). Single-tile tap undo rotates -90°
  /// backward (`-0.25` turns); multi-tile undo (e.g. after Show solution) takes
  /// the shortest path for each changed tile.
  bool undoLastRotation() {
    if (_state.isWalking || _state.isCompleted || _undoStack.isEmpty) {
      return false;
    }
    final current = _state.currentLevel;
    final previous = _undoStack.removeLast();

    final changed = <GridPos>[];
    for (var r = 0; r < previous.rows; r++) {
      for (var c = 0; c < previous.cols; c++) {
        final pos = GridPos(r, c);
        if (current.tileAt(pos) != previous.tileAt(pos)) {
          changed.add(pos);
        }
      }
    }

    _state = _state.copyWith(
      currentLevel: previous,
      clearLastWalk: true,
      clearHint: true,
      canUndo: _undoStack.isNotEmpty,
    );

    for (final pos in changed) {
      final oldTile = current.tileAt(pos);
      final newTile = previous.tileAt(pos);
      final notifier = _tileNotifiers[pos];
      if (notifier == null) continue;
      final isSingleBackwardStep = changed.length == 1 &&
          ((oldTile.rotation - newTile.rotation) % 4 + 4) % 4 == 1;
      final delta = isSingleBackwardStep
          ? -0.25
          : shortestTurnDelta(oldTile.rotation, newTile.rotation);
      notifier.value = TileViewState(
        tile: newTile,
        turns: notifier.value.turns + delta,
      );
    }

    _syncScopedNotifiers();
    notifyListeners();
    return true;
  }

  /// Evaluates the current grid when the player taps "Go!" and sets walking state.
  WalkResult startWalk() {
    final result = PathFinder.walk(_state.currentLevel);
    _state = _state.copyWith(
      lastWalk: result,
      isWalking: true,
      clearHint: true,
    );
    _syncScopedNotifiers();
    notifyListeners();
    return result;
  }

  /// Cancels an active walk animation (UX 6.3 Stop button) without penalty.
  void stopWalk() {
    if (!_state.isWalking) return;
    _state = _state.copyWith(
      isWalking: false,
      clearLastWalk: true,
    );
    _syncScopedNotifiers();
    notifyListeners();
  }

  /// Finishes the walk animation and updates failed attempt count if unsuccessful.
  void finishWalk() {
    if (!_state.isWalking) return;
    final succeeded = _state.lastWalk?.isSuccess ?? false;
    _state = _state.copyWith(
      isWalking: false,
      failedAttempts:
          succeeded ? _state.failedAttempts : _state.failedAttempts + 1,
    );
    _syncScopedNotifiers();
    notifyListeners();
  }

  /// Restores the level grid back to its initial tile rotations using the
  /// shortest angular path (never spinning 270°).
  void resetGrid() {
    if (_state.isWalking) return;
    final previous = _state.currentLevel;
    final target = _state.initialLevel;
    _undoStack.clear();
    _state = _state.copyWith(
      currentLevel: target,
      clearLastWalk: true,
      clearHint: true,
      canUndo: false,
    );
    _syncTilesShortest(previous, target);
    _syncScopedNotifiers();
    notifyListeners();
  }

  /// Computes and highlights one tile rotation moving toward the solution (F11).
  HintSuggestion? requestHint() {
    if (_state.isWalking || _state.isCompleted) return null;
    final suggestion = PathFinder.findHint(_state.currentLevel);
    if (suggestion == null) return null;
    _state = _state.copyWith(
      hintedTile: suggestion,
      hintsUsed: _state.hintsUsed + 1,
    );
    _syncScopedNotifiers();
    notifyListeners();
    return suggestion;
  }

  /// Applies the level's stored 3-star solution rotations (F11 after 3 hints)
  /// taking the shortest angular path per tile.
  bool applySolution() {
    if (_state.isWalking || _state.isCompleted) return false;
    final level = _state.currentLevel;
    LevelData? solved;
    if (level.solution != null) {
      final candidate = level.applySolution();
      if (PathFinder.walk(candidate).isSuccess) {
        solved = candidate;
      }
    }
    solved ??= PathFinder.solveLevel(level).bestSolution;
    if (solved == null) return false;

    _undoStack.add(level);
    _state = _state.copyWith(
      currentLevel: solved,
      clearLastWalk: true,
      clearHint: true,
      canUndo: true,
    );
    _syncTilesShortest(level, solved);
    _syncScopedNotifiers();
    notifyListeners();
    return true;
  }

  @override
  void dispose() {
    for (final notifier in _tileNotifiers.values) {
      notifier.dispose();
    }
    _tileNotifiers.clear();
    canUndoNotifier.dispose();
    hintedPosNotifier.dispose();
    isWalkingNotifier.dispose();
    isCompletedNotifier.dispose();
    shouldPulseHintNotifier.dispose();
    canShowSolutionNotifier.dispose();
    super.dispose();
  }
}
