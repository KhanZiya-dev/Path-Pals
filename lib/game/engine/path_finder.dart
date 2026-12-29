import 'dart:collection';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../data/models/animal_type.dart';
import '../../data/models/level_data.dart';
import '../../data/models/tile_data.dart';

/// Outcome of walking a level's grid from Start (TRD 4.6).
enum WalkOutcome {
  success,
  broken,
  blocked,
  hazard,
}

/// Specific cause when a walk does not reach Goal.
enum FailReason {
  none,
  outOfBounds,
  emptyTile,
  missingConnection,
  rock,
  wrongTerrain,
  lion,
}

/// Result returned by [PathFinder.walk] to drive animations and scoring.
@immutable
class WalkResult {
  WalkResult({
    required List<GridPos> path,
    required List<GridPos> collectedStarPositions,
    required this.outcome,
    this.failReason = FailReason.none,
    this.failAt,
    this.starsEarned = 0,
    this.coinsEarned = 0,
    this.bonusCoins = 0,
  })  : path = List.unmodifiable(path),
        collectedStarPositions = List.unmodifiable(collectedStarPositions);

  final List<GridPos> path;
  final List<GridPos> collectedStarPositions;
  final WalkOutcome outcome;
  final FailReason failReason;
  final GridPos? failAt;
  final int starsEarned;
  final int coinsEarned;
  final int bonusCoins;

  bool get isSuccess => outcome == WalkOutcome.success;
}

/// A single-tile rotation hint computed from the current board (PRD F11).
@immutable
class HintSuggestion {
  const HintSuggestion({
    required this.position,
    required this.targetRotation,
    required this.rotationsNeeded,
  });

  final GridPos position;
  final int targetRotation;
  final int rotationsNeeded;
}

/// Result of exact path-based level solving (TRD 4.7).
@immutable
class SolveResult {
  const SolveResult({
    required this.solvable,
    required this.maxStarsAchievable,
    this.minStarsAchievable = 0,
    this.minEditsToFinish = 0,
    this.minEditsFor3Stars = 0,
    this.bestSolution,
    this.shortcutSolution,
  });

  final bool solvable;
  final int maxStarsAchievable;
  final int minStarsAchievable;
  final int minEditsToFinish;
  final int minEditsFor3Stars;
  final LevelData? bestSolution;
  final LevelData? shortcutSolution;
}

/// Pure Dart game engine: bitmask path walker, scoring, path-based solver, and hints.
abstract final class PathFinder {
  /// Evaluates the current [level] from Start and returns the ordered walk path
  /// plus outcome (`success`, `broken`, `blocked`, `hazard`) and star rewards.
  static WalkResult walk(LevelData level) {
    final startPos = level.findFirst(TileType.start);
    final goalPos = level.findFirst(TileType.goal);
    if (startPos == null || goalPos == null) {
      return WalkResult(
        path: const [],
        collectedStarPositions: const [],
        outcome: WalkOutcome.broken,
        failReason: FailReason.missingConnection,
      );
    }

    final pathToGoal = _followSingleRoute(level, startPos, goalPos);
    if (pathToGoal != null) {
      final starPositions = _collectStarPositions(level, pathToGoal);
      final stars = computeStars(
        completed: true,
        collectedOnPath: starPositions.length,
      );
      final bonus = milestoneBonusCoins(level.id);
      final coins = computeCoins(stars) + bonus;
      return WalkResult(
        path: pathToGoal,
        collectedStarPositions: starPositions,
        outcome: WalkOutcome.success,
        failReason: FailReason.none,
        starsEarned: stars,
        coinsEarned: coins,
        bonusCoins: bonus,
      );
    }

    return _findFailureWalk(level, startPos);
  }

  /// Star rules: stars earned equal ONLY the stars actually collected on the
  /// walked route (`0..3`), never inflated to a minimum of 1.
  static int computeStars({
    required bool completed,
    required int collectedOnPath,
  }) {
    if (!completed) return 0;
    return collectedOnPath.clamp(0, 3);
  }

  /// Coin rules (PRD 3.10):
  /// - 20 coins per new star on a level.
  /// - +40 bonus coins on achieving 3 stars on a level for the first time.
  /// - 0 coins for replays with no new stars.
  static int computeNewStarCoins({
    required int previousBestStars,
    required int starsEarned,
  }) {
    final prev = previousBestStars.clamp(0, 3);
    final earned = starsEarned.clamp(0, 3);
    if (earned <= prev) return 0;
    final newStars = earned - prev;
    final threeStarBonus = (prev < 3 && earned == 3) ? 40 : 0;
    return newStars * 20 + threeStarBonus;
  }

  /// First-time star coins for a fresh level (`0` previous best stars).
  static int computeCoins(int stars) => computeNewStarCoins(
        previousBestStars: 0,
        starsEarned: stars,
      );

  /// Deprecated old v1.1 +20 milestone bonus (Master Levels now grant 500 once
  /// via `ProgressNotifier.completeLevel`).
  static int milestoneBonusCoins(int levelId) => 0;

  /// Solves [level] by enumerating compatible simple paths from Start to Goal
  /// (TRD 4.7), returning both the 3-star solution and the <3-star shortcut.
  static SolveResult solveLevel(
    LevelData level, {
    int maxSolverSteps = 120000,
  }) {
    final startPos = level.findFirst(TileType.start);
    final goalPos = level.findFirst(TileType.goal);
    if (startPos == null || goalPos == null) {
      return const SolveResult(solvable: false, maxStarsAchievable: 0);
    }

    final bestSolution = _solveWithDFS(
      level: level,
      startPos: startPos,
      goalPos: goalPos,
      mode: _SolverMode.maxStars,
      maxSolverSteps: maxSolverSteps,
    );

    if (bestSolution == null) {
      return const SolveResult(solvable: false, maxStarsAchievable: 0);
    }

    final shortcutSolution = _solveWithDFS(
      level: level,
      startPos: startPos,
      goalPos: goalPos,
      mode: _SolverMode.minStars,
      maxSolverSteps: maxSolverSteps,
    );

    return SolveResult(
      solvable: true,
      maxStarsAchievable: bestSolution.starsEarned,
      minStarsAchievable:
          shortcutSolution?.starsEarned ?? bestSolution.starsEarned,
      minEditsToFinish:
          shortcutSolution?.editedTiles ?? bestSolution.editedTiles,
      minEditsFor3Stars: bestSolution.editedTiles,
      bestSolution: bestSolution.level,
      shortcutSolution: shortcutSolution?.level,
    );
  }

  /// Returns one tile rotation hint per PRD 3.8:
  /// - Returns `null` if the board is already solved (no-op hints are never used/charged).
  /// - When both `easySolution` and `starSolution` are stored, picks a tile on
  ///   `starSolution` if more current rotatable tiles on the star route match it,
  ///   otherwise picks a tile on `easySolution`.
  static HintSuggestion? findHint(LevelData level) {
    final startPos = level.findFirst(TileType.start);
    final goalPos = level.findFirst(TileType.goal);
    if (startPos == null || goalPos == null) return null;

    if (walk(level).isSuccess) return null;

    if (level.easySolution != null && level.starSolution != null) {
      final starSolved = level.applyStarSolution();
      final easySolved = level.applyEasySolution();
      final starWalk = walk(starSolved);
      final easyWalk = walk(easySolved);

      int countMatchesOnRoute(List<GridPos> route, LevelData targetLevel) {
        var matches = 0;
        for (final pos in route) {
          final current = level.tileAt(pos);
          if (!current.isRotatable) continue;
          if (current.openings == targetLevel.tileAt(pos).openings) {
            matches++;
          }
        }
        return matches;
      }

      HintSuggestion? firstMismatchOnRoute(
        List<GridPos> route,
        LevelData targetLevel,
      ) {
        for (final pos in route) {
          final current = level.tileAt(pos);
          final target = targetLevel.tileAt(pos);
          if (current.isRotatable && current.openings != target.openings) {
            final delta = (target.rotation - current.rotation + 4) % 4;
            return HintSuggestion(
              position: pos,
              targetRotation: target.rotation,
              rotationsNeeded: delta == 0 ? 1 : delta,
            );
          }
        }
        return null;
      }

      final starMatches =
          starWalk.isSuccess ? countMatchesOnRoute(starWalk.path, starSolved) : -1;
      final easyMatches =
          easyWalk.isSuccess ? countMatchesOnRoute(easyWalk.path, easySolved) : -1;

      final preferStar = starMatches > easyMatches;
      final primary = preferStar
          ? (starWalk.isSuccess
              ? firstMismatchOnRoute(starWalk.path, starSolved)
              : null)
          : (easyWalk.isSuccess
              ? firstMismatchOnRoute(easyWalk.path, easySolved)
              : null);
      if (primary != null) return primary;

      final secondary = preferStar
          ? (easyWalk.isSuccess
              ? firstMismatchOnRoute(easyWalk.path, easySolved)
              : null)
          : (starWalk.isSuccess
              ? firstMismatchOnRoute(starWalk.path, starSolved)
              : null);
      if (secondary != null) return secondary;
    }

    if (level.solution != null) {
      final solved = level.applySolution();
      final solvedWalk = walk(solved);
      if (solvedWalk.isSuccess) {
        for (final pos in solvedWalk.path) {
          final current = level.tileAt(pos);
          final target = solved.tileAt(pos);
          if (current.isRotatable && current.openings != target.openings) {
            final delta = (target.rotation - current.rotation + 4) % 4;
            return HintSuggestion(
              position: pos,
              targetRotation: target.rotation,
              rotationsNeeded: delta == 0 ? 1 : delta,
            );
          }
        }
      }
      for (var r = 0; r < level.rows; r++) {
        for (var c = 0; c < level.cols; c++) {
          final pos = GridPos(r, c);
          final current = level.tileAt(pos);
          final target = solved.tileAt(pos);
          if (current.isRotatable && current.openings != target.openings) {
            final delta = (target.rotation - current.rotation + 4) % 4;
            return HintSuggestion(
              position: pos,
              targetRotation: target.rotation,
              rotationsNeeded: delta == 0 ? 1 : delta,
            );
          }
        }
      }
    }

    final nearest = _solveWithDFS(
      level: level,
      startPos: startPos,
      goalPos: goalPos,
      mode: _SolverMode.fewestEdits,
      maxSolverSteps: 60000,
    );
    if (nearest == null) return null;

    for (var r = 0; r < level.rows; r++) {
      for (var c = 0; c < level.cols; c++) {
        final pos = GridPos(r, c);
        final current = level.tileAt(pos);
        final target = nearest.level.tileAt(pos);
        if (current.isRotatable && current.openings != target.openings) {
          final delta = (target.rotation - current.rotation + 4) % 4;
          return HintSuggestion(
            position: pos,
            targetRotation: target.rotation,
            rotationsNeeded: delta == 0 ? 1 : delta,
          );
        }
      }
    }
    return null;
  }

  static bool canAnimalEnter(AnimalType animal, TileData tile) {
    return switch (tile.type) {
      TileType.start || TileType.goal => true,
      TileType.empty || TileType.rock || TileType.lion => false,
      TileType.straight ||
      TileType.corner ||
      TileType.water =>
        tile.isWater ? animal.canWalkWater : animal.canWalkLand,
    };
  }

  /// Counts how many tiles have different opening bitmasks between [a] and [b].
  static int countDifferingOpenings(LevelData a, LevelData b) {
    var count = 0;
    for (var r = 0; r < a.rows; r++) {
      for (var c = 0; c < a.cols; c++) {
        if (a.grid[r][c].openings != b.grid[r][c].openings) {
          count++;
        }
      }
    }
    return count;
  }

  /// O(path) deterministic walker for straight+corner-only v2.0 levels where
  /// at most one connected route can leave Start at a time (spec 3.2 & 4.6).
  static List<GridPos>? _followSingleRoute(
    LevelData level,
    GridPos startPos,
    GridPos goalPos,
  ) {
    final path = <GridPos>[startPos];
    final visited = <GridPos>{startPos};
    var curr = startPos;
    int? cameFromDir;

    while (true) {
      final currTile = level.tileAt(curr);
      int? nextDir;
      for (final dir in DirectionMask.cardinalDirections) {
        if ((currTile.openings & dir) == 0 || dir == cameFromDir) continue;
        if (nextDir != null) return null; // Unexpected branching
        nextDir = dir;
      }
      if (nextDir == null) return null;

      final next = curr.move(nextDir);
      if (!level.inBounds(next) || visited.contains(next)) return null;
      final nextTile = level.tileAt(next);
      if (!canAnimalEnter(level.animal, nextTile)) return null;
      final opposite = DirectionMask.opposite(nextDir);
      if ((nextTile.openings & opposite) == 0) return null;

      visited.add(next);
      path.add(next);
      if (next == goalPos) return path;
      curr = next;
      cameFromDir = opposite;
    }
  }

  static WalkResult _findFailureWalk(LevelData level, GridPos startPos) {
    final queue = Queue<GridPos>()..add(startPos);
    final parents = <GridPos, GridPos?>{startPos: null};

    final hazards = <WalkResult>[];
    final blocks = <WalkResult>[];
    final breaks = <WalkResult>[];

    while (queue.isNotEmpty) {
      final curr = queue.removeFirst();
      final currTile = level.tileAt(curr);
      final currPath = _reconstructPath(parents, curr);

      for (final dir in DirectionMask.cardinalDirections) {
        if ((currTile.openings & dir) == 0) continue;
        final next = curr.move(dir);

        if (!level.inBounds(next)) {
          breaks.add(
            _buildFailResult(
              level,
              currPath,
              WalkOutcome.broken,
              FailReason.outOfBounds,
              curr,
            ),
          );
          continue;
        }

        final nextTile = level.tileAt(next);
        if (nextTile.type == TileType.lion) {
          hazards.add(
            _buildFailResult(
              level,
              [...currPath, next],
              WalkOutcome.hazard,
              FailReason.lion,
              next,
            ),
          );
          continue;
        }

        if (nextTile.type == TileType.rock) {
          blocks.add(
            _buildFailResult(
              level,
              currPath,
              WalkOutcome.blocked,
              FailReason.rock,
              next,
            ),
          );
          continue;
        }

        if (nextTile.type == TileType.empty) {
          breaks.add(
            _buildFailResult(
              level,
              currPath,
              WalkOutcome.broken,
              FailReason.emptyTile,
              curr,
            ),
          );
          continue;
        }

        if ((nextTile.openings & DirectionMask.opposite(dir)) == 0) {
          breaks.add(
            _buildFailResult(
              level,
              currPath,
              WalkOutcome.broken,
              FailReason.missingConnection,
              curr,
            ),
          );
          continue;
        }

        if (!canAnimalEnter(level.animal, nextTile)) {
          blocks.add(
            _buildFailResult(
              level,
              [...currPath, next],
              WalkOutcome.blocked,
              FailReason.wrongTerrain,
              next,
            ),
          );
          continue;
        }

        if (!parents.containsKey(next)) {
          parents[next] = curr;
          queue.add(next);
        }
      }
    }

    if (hazards.isNotEmpty) return hazards.first;
    if (blocks.isNotEmpty) {
      blocks.sort((a, b) => b.path.length.compareTo(a.path.length));
      return blocks.first;
    }
    if (breaks.isNotEmpty) {
      breaks.sort((a, b) => b.path.length.compareTo(a.path.length));
      return breaks.first;
    }

    return _buildFailResult(
      level,
      [startPos],
      WalkOutcome.broken,
      FailReason.missingConnection,
      startPos,
    );
  }

  static WalkResult _buildFailResult(
    LevelData level,
    List<GridPos> path,
    WalkOutcome outcome,
    FailReason reason,
    GridPos failAt,
  ) {
    return WalkResult(
      path: path,
      collectedStarPositions: _collectStarPositions(level, path),
      outcome: outcome,
      failReason: reason,
      failAt: failAt,
    );
  }

  static List<GridPos> _collectStarPositions(
    LevelData level,
    List<GridPos> path,
  ) {
    final seen = <GridPos>{};
    final stars = <GridPos>[];
    for (final pos in path) {
      if (seen.add(pos) && level.tileAt(pos).hasStar) {
        stars.add(pos);
      }
    }
    return stars;
  }

  static List<GridPos> _reconstructPath(
    Map<GridPos, GridPos?> parents,
    GridPos target,
  ) {
    final reversed = <GridPos>[];
    GridPos? curr = target;
    while (curr != null) {
      reversed.add(curr);
      curr = parents[curr];
    }
    return reversed.reversed.toList();
  }

  /// Enumerates compatible simple paths directly (TRD 4.7) instead of brute-forcing
  /// every grid rotation combination. Returns a realized [LevelData] with minimal
  /// edits along the chosen path.
  static _SolverCandidate? _solveWithDFS({
    required LevelData level,
    required GridPos startPos,
    required GridPos goalPos,
    required _SolverMode mode,
    required int maxSolverSteps,
  }) {
    final rows = level.rows;
    final cols = level.cols;
    final totalStars = level.totalStars;

    // Precompute reverse reachability from Goal respecting animal rules & locked openings.
    final canReachGoal = _computeCanReachGoal(level, goalPos);
    if (!canReachGoal.contains(startPos)) return null;

    final visited = <GridPos>{startPos};
    final pathPositions = <GridPos>[startPos];
    final pathDirs = <int>[]; // direction used to step from path[i] to path[i+1]
    _SolverCandidate? best;
    var searches = 0;

    bool isBetter(_SolverCandidate candidate, _SolverCandidate? currentBest) {
      if (currentBest == null) return true;
      switch (mode) {
        case _SolverMode.fewestEdits:
          if (candidate.editedTiles != currentBest.editedTiles) {
            return candidate.editedTiles < currentBest.editedTiles;
          }
          if (candidate.starsEarned != currentBest.starsEarned) {
            return candidate.starsEarned > currentBest.starsEarned;
          }
          return candidate.pathLength < currentBest.pathLength;
        case _SolverMode.maxStars:
          if (candidate.starsEarned != currentBest.starsEarned) {
            return candidate.starsEarned > currentBest.starsEarned;
          }
          if (candidate.editedTiles != currentBest.editedTiles) {
            return candidate.editedTiles < currentBest.editedTiles;
          }
          return candidate.pathLength < currentBest.pathLength;
        case _SolverMode.minStars:
          if (candidate.starsEarned != currentBest.starsEarned) {
            return candidate.starsEarned < currentBest.starsEarned;
          }
          if (candidate.editedTiles != currentBest.editedTiles) {
            return candidate.editedTiles < currentBest.editedTiles;
          }
          return candidate.pathLength < currentBest.pathLength;
      }
    }

    int minRotationForTile(TileData tile, int requiredMask) {
      if (!tile.isRotatable) {
        return (tile.openings & requiredMask) == requiredMask
            ? tile.rotation
            : -1;
      }
      // Prefer keeping current openings if already compatible (0 edits).
      if ((tile.openings & requiredMask) == requiredMask) {
        return tile.rotation;
      }
      // Prefer degree-2 rotations (corner/straight) over T-junction leaks when picking.
      for (var offset = 1; offset < tile.distinctRotationCount; offset++) {
        final rot = (tile.rotation + offset) % 4;
        final mask = DirectionMask.rotateClockwise(tile.baseOpenings, rot);
        if ((mask & requiredMask) == requiredMask) {
          return rot;
        }
      }
      return -1;
    }

    void search(GridPos curr, int starsOnPath, int edits) {
      if (searches++ > maxSolverSteps) return;
      if (mode == _SolverMode.fewestEdits &&
          best != null &&
          edits > best!.editedTiles) {
        return;
      }
      if (mode == _SolverMode.maxStars &&
          best != null &&
          best!.starsEarned == math.min(3, totalStars) &&
          edits > best!.editedTiles) {
        return;
      }
      if (mode == _SolverMode.minStars &&
          best != null &&
          starsOnPath > best!.starsEarned) {
        return;
      }

      if (curr == goalPos) {
        final builtGrid = [
          for (var r = 0; r < rows; r++)
            [for (var c = 0; c < cols; c++) level.grid[r][c]],
        ];
        var realEdits = 0;
        for (var i = 1; i < pathPositions.length - 1; i++) {
          final pos = pathPositions[i];
          final prevDir = pathDirs[i - 1];
          final nextDir = pathDirs[i];
          final needed = DirectionMask.opposite(prevDir) | nextDir;
          final original = level.tileAt(pos);
          final rot = minRotationForTile(original, needed);
          if (rot < 0) return;
          final updated = original.copyWith(rotation: rot);
          builtGrid[pos.row][pos.col] = updated;
          if (updated.openings != original.openings) realEdits++;
        }

        final candidateLevel = LevelData(
          schemaVersion: level.schemaVersion,
          id: level.id,
          revision: level.revision,
          animal: level.animal,
          rows: rows,
          cols: cols,
          grid: builtGrid,
          easySolution: level.easySolution,
          starSolution: level.starSolution,
        );
        final actualWalk = walk(candidateLevel);
        if (!actualWalk.isSuccess) return;

        final candidate = _SolverCandidate(
          level: candidateLevel,
          starsEarned: actualWalk.starsEarned,
          editedTiles: realEdits,
          pathLength: actualWalk.path.length,
        );
        if (isBetter(candidate, best)) {
          best = candidate;
        }
        return;
      }

      final currTile = level.tileAt(curr);
      final incomingDir = pathDirs.isEmpty ? null : pathDirs.last;
      final mustHave =
          incomingDir == null ? 0 : DirectionMask.opposite(incomingDir);

      final neighborDirs = List<int>.from(DirectionMask.cardinalDirections);
      // Order neighbor exploration: in maxStars favor stars, in minStars avoid stars.
      neighborDirs.sort((a, b) {
        final posA = curr.move(a);
        final posB = curr.move(b);
        final okA = level.inBounds(posA) && canReachGoal.contains(posA);
        final okB = level.inBounds(posB) && canReachGoal.contains(posB);
        if (okA != okB) return okA ? -1 : 1;
        if (okA && okB) {
          final starA = level.tileAt(posA).hasStar ? 1 : 0;
          final starB = level.tileAt(posB).hasStar ? 1 : 0;
          if (mode == _SolverMode.maxStars && starA != starB) {
            return starB - starA;
          }
          if (mode == _SolverMode.minStars && starA != starB) {
            return starA - starB;
          }
          final distA = (goalPos.row - posA.row).abs() +
              (goalPos.col - posA.col).abs();
          final distB = (goalPos.row - posB.row).abs() +
              (goalPos.col - posB.col).abs();
          return distA - distB;
        }
        return 0;
      });

      for (final dir in neighborDirs) {
        final next = curr.move(dir);
        if (!level.inBounds(next) || visited.contains(next)) continue;
        if (!canReachGoal.contains(next)) continue;

        final neededCurr = mustHave | dir;
        final currRot = minRotationForTile(currTile, neededCurr);
        if (currRot < 0) continue;

        final nextTile = level.tileAt(next);
        if (!canAnimalEnter(level.animal, nextTile)) continue;
        final nextEntry = DirectionMask.opposite(dir);
        if (!nextTile.isRotatable && (nextTile.openings & nextEntry) == 0) {
          continue;
        }
        if (next == goalPos && (nextTile.openings & nextEntry) == 0) {
          continue;
        }
        // Check that rotatable tile has at least one rotation matching nextEntry.
        if (nextTile.isRotatable &&
            minRotationForTile(nextTile, nextEntry) < 0) {
          continue;
        }

        final currDidEdit = (currTile.isRotatable &&
                DirectionMask.rotateClockwise(currTile.baseOpenings, currRot) !=
                    currTile.openings)
            ? 1
            : 0;

        visited.add(next);
        pathPositions.add(next);
        pathDirs.add(dir);
        search(
          next,
          starsOnPath + (nextTile.hasStar ? 1 : 0),
          edits + currDidEdit,
        );
        pathDirs.removeLast();
        pathPositions.removeLast();
        visited.remove(next);
      }
    }

    final startTile = level.tileAt(startPos);
    search(startPos, startTile.hasStar ? 1 : 0, 0);
    return best;
  }

  static Set<GridPos> _computeCanReachGoal(LevelData level, GridPos goalPos) {
    final visited = <GridPos>{goalPos};
    final queue = Queue<GridPos>()..add(goalPos);

    while (queue.isNotEmpty) {
      final curr = queue.removeFirst();
      final currTile = level.tileAt(curr);
      for (final dir in DirectionMask.cardinalDirections) {
        if (!currTile.isRotatable && (currTile.openings & dir) == 0) continue;
        final prev = curr.move(dir);
        if (!level.inBounds(prev) || visited.contains(prev)) continue;
        final prevTile = level.tileAt(prev);
        if (!canAnimalEnter(level.animal, prevTile)) continue;
        final towardCurr = DirectionMask.opposite(dir);
        if (!prevTile.isRotatable && (prevTile.openings & towardCurr) == 0) {
          continue;
        }
        visited.add(prev);
        queue.add(prev);
      }
    }
    return visited;
  }
}

enum _SolverMode { maxStars, minStars, fewestEdits }

class _SolverCandidate {
  const _SolverCandidate({
    required this.level,
    required this.starsEarned,
    required this.editedTiles,
    required this.pathLength,
  });

  final LevelData level;
  final int starsEarned;
  final int editedTiles;
  final int pathLength;
}
