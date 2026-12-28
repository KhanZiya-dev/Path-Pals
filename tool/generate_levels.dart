import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/level_data.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/game/engine/path_finder.dart';

class _LevelSpec {
  const _LevelSpec({
    required this.id,
    required this.animal,
    required this.rows,
    required this.cols,
    required this.locks,
    required this.rocks,
    required this.lions,
    required this.minEditsFinish,
    required this.extraEdits3Star,
    required this.allowTJunction,
  });

  final int id;
  final AnimalType animal;
  final int rows;
  final int cols;
  final int locks;
  final int rocks;
  final int lions;
  final int minEditsFinish;
  final int extraEdits3Star;
  final bool allowTJunction;
}

List<_LevelSpec> _buildSpecs() {
  final specs = <_LevelSpec>[];
  for (var id = 1; id <= 60; id++) {
    final isBoss5 = id % 5 == 0;
    final isBreather = id > 5 && (id - 1) % 5 == 0;
    final isIntro = id == 7 || id == 11 || id == 14;

    final AnimalType animal;
    if (id <= 6) {
      animal = AnimalType.monkey;
    } else if (id <= 10) {
      animal = AnimalType.fish;
    } else if (id <= 20) {
      animal = AnimalType.tortoise;
    } else {
      animal = AnimalType.values[(id - 21) % 3];
    }

    late int rows;
    late int cols;
    late final int locks;
    late final int rocks;
    late final int lions;
    late final int minEdits;
    late final int extraEdits;

    if (id <= 3) {
      rows = 3;
      cols = id == 3 ? 4 : 3;
      locks = id == 3 ? 1 : 0;
      rocks = 0;
      lions = 0;
      minEdits = id == 1 ? 2 : (id == 2 ? 3 : 4);
      extraEdits = 1;
    } else if (id <= 10) {
      rows = id <= 7 ? 4 : 5;
      cols = (id == 6 || id == 8 || id == 9 || id == 10) ? 5 : 4;
      if (id == 7) {
        // Intro fish level: breather below warm-up max.
        rows = 4;
        cols = 4;
        locks = 1;
        rocks = 0;
        lions = 0;
        minEdits = 4;
        extraEdits = 2;
      } else {
        locks = (id >= 8 || isBoss5) ? 2 : 1;
        rocks = id >= 5 ? 1 : 0;
        lions = 0;
        minEdits = isBoss5 ? (id == 10 ? 8 : 7) : (isBreather ? 5 : 6);
        extraEdits = 2;
      }
    } else if (id <= 20) {
      if (id == 11) {
        // Intro tortoise level.
        rows = 5;
        cols = 5;
        locks = 2;
        rocks = 1;
        lions = 0;
        minEdits = 7;
        extraEdits = 3;
      } else if (id == 14) {
        // Intro lion level.
        rows = 5;
        cols = 5;
        locks = 2;
        rocks = 1;
        lions = 1;
        minEdits = 7;
        extraEdits = 3;
      } else {
        rows = id >= 16 ? 5 : 5;
        cols = id >= 16 ? 6 : 5;
        locks = (isBoss5 || id >= 17) ? 3 : 2;
        rocks = (id >= 15 && !isBreather) ? 2 : 1;
        lions = id >= 14 ? (id == 20 ? 2 : 1) : 0;
        minEdits = isBoss5 ? (id == 20 ? 12 : 10) : (isBreather ? 8 : 9 + (id >= 17 ? 1 : 0));
        extraEdits = id >= 16 ? 4 : 3;
      }
    } else if (id <= 40) {
      rows = id >= 28 ? 6 : 5;
      cols = 6;
      locks = isBoss5 ? 4 : (isBreather ? 2 : 3);
      rocks = isBoss5 ? 3 : 2;
      lions = (id >= 30 || isBoss5) ? 2 : 1;
      minEdits = isBoss5
          ? (id >= 35 ? 14 : 13)
          : (isBreather ? 10 : 11 + ((id - 21) ~/ 8));
      extraEdits = (id >= 31 || isBoss5) ? 5 : 4;
    } else {
      rows = 6;
      cols = 6;
      locks = (isBoss5 || id >= 50) ? 4 : 3;
      rocks = isBreather ? 1 : 2;
      lions = isBoss5 ? 3 : (isBreather ? 2 : (id >= 51 ? 3 : 2));
      minEdits = isBoss5
          ? (id >= 55 ? 16 : 15)
          : (isBreather ? 12 : 13 + ((id - 41) ~/ 8));
      extraEdits = (id >= 51 || isBoss5) ? 6 : 5;
    }

    if (isIntro) {
      // Keep intro levels strictly validated with exact specs above.
    }

    specs.add(_LevelSpec(
      id: id,
      animal: animal,
      rows: rows,
      cols: cols,
      locks: locks,
      rocks: rocks,
      lions: lions,
      minEditsFinish: minEdits,
      extraEdits3Star: extraEdits,
      allowTJunction: id >= 8,
    ));
  }
  return specs;
}

int _dirBetween(GridPos a, GridPos b) {
  final dr = b.row - a.row;
  final dc = b.col - a.col;
  if (dr == -1 && dc == 0) return DirectionMask.north;
  if (dr == 0 && dc == 1) return DirectionMask.east;
  if (dr == 1 && dc == 0) return DirectionMask.south;
  if (dr == 0 && dc == -1) return DirectionMask.west;
  throw StateError('Non-adjacent positions: $a -> $b');
}

int _rotationForExactMask(TileType type, int targetMask) {
  final base = TileData(type: type).baseOpenings;
  for (var r = 0; r < 4; r++) {
    if (DirectionMask.rotateClockwise(base, r) == targetMask) {
      return r;
    }
  }
  throw StateError('No rotation of $type matches mask $targetMask');
}

TileType _tileTypeForMask(int mask) {
  final bits = [
    DirectionMask.north,
    DirectionMask.east,
    DirectionMask.south,
    DirectionMask.west,
  ].where((b) => (mask & b) != 0).length;
  if (bits == 4) return TileType.cross;
  if (bits == 3) return TileType.tJunction;
  if (bits == 2) {
    if (mask == (DirectionMask.north | DirectionMask.south) ||
        mask == (DirectionMask.east | DirectionMask.west)) {
      return TileType.straight;
    }
    return TileType.corner;
  }
  throw StateError('Unexpected mask bit count: $mask');
}

int _wrongRotation(TileData solvedTile, Random rng) {
  final count = solvedTile.distinctRotationCount;
  if (count <= 1) return solvedTile.rotation;
  final options = <int>[];
  for (var r = 0; r < 4; r++) {
    final m = DirectionMask.rotateClockwise(solvedTile.baseOpenings, r);
    if (m != solvedTile.openings) options.add(r);
  }
  if (options.isEmpty) return solvedTile.rotation;
  return options[rng.nextInt(options.length)];
}

List<GridPos>? _findRandomSimplePath({
  required int rows,
  required int cols,
  required GridPos start,
  required GridPos goal,
  required int minLen,
  required int maxLen,
  required Random rng,
  Set<GridPos> blocked = const {},
}) {
  final visited = <GridPos>{start, ...blocked};
  final path = <GridPos>[start];
  var calls = 0;

  bool dfs(GridPos curr) {
    if (++calls > 15000) return false;
    if (curr == goal) {
      return path.length >= minLen && path.length <= maxLen;
    }
    final remainingBudget = maxLen - path.length;
    final manhattan = (goal.row - curr.row).abs() + (goal.col - curr.col).abs();
    if (manhattan > remainingBudget) return false;

    final dirs = List<int>.from(DirectionMask.cardinalDirections)..shuffle(rng);
    for (final dir in dirs) {
      final next = curr.move(dir);
      if (next.row < 0 || next.row >= rows || next.col < 0 || next.col >= cols) {
        continue;
      }
      if (visited.contains(next)) continue;
      if (path.length + 1 >= maxLen && next != goal) continue;

      visited.add(next);
      path.add(next);
      if (dfs(next)) return true;
      path.removeLast();
      visited.remove(next);
    }
    return false;
  }

  return dfs(start) ? path : null;
}

List<GridPos>? _findAlternateBridge({
  required int rows,
  required int cols,
  required List<GridPos> longPath,
  required int minDetourLen,
  required int minSharedLen,
  required int maxShortcutLen,
  required Random rng,
}) {
  // Try pairs (splitIdx, mergeIdx) where a short bridge skips >= minDetourLen cells.
  final indices = <List<int>>[];
  for (var s = 1; s < longPath.length - 3; s++) {
    for (var m = s + minDetourLen + 1; m < longPath.length - 1; m++) {
      final dist = (longPath[s].row - longPath[m].row).abs() +
          (longPath[s].col - longPath[m].col).abs();
      if (dist <= 4) {
        indices.add([s, m]);
      }
    }
  }
  indices.shuffle(rng);

  final occupied = longPath.toSet();

  for (final pair in indices.take(40)) {
    final s = pair[0];
    final m = pair[1];
    final splitPos = longPath[s];
    final mergePos = longPath[m];
    final sharedCount = (s + 1) + (longPath.length - m);
    if (sharedCount < minSharedLen) continue;

    final allowedBlocked = Set<GridPos>.from(occupied)
      ..remove(splitPos)
      ..remove(mergePos);

    final bridge = _findRandomSimplePath(
      rows: rows,
      cols: cols,
      start: splitPos,
      goal: mergePos,
      minLen: 2,
      maxLen: max(2, min(6, maxShortcutLen - sharedCount + 2)),
      rng: rng,
      blocked: allowedBlocked,
    );
    if (bridge == null) continue;
    // Ensure bridge doesn't accidentally reuse an immediate detour neighbor needlessly.
    return [
      ...longPath.sublist(0, s),
      ...bridge,
      ...longPath.sublist(m + 1),
    ];
  }
  return null;
}

LevelData _generateLevel(_LevelSpec spec) {
  final rng = Random(20261226 + spec.id * 997);
  final totalCells = spec.rows * spec.cols;

  for (var attempt = 0; attempt < 2500; attempt++) {
    final start = GridPos(0, 0);
    final goal = GridPos(spec.rows - 1, spec.cols - 1);

    final neededDetour = spec.extraEdits3Star;
    final neededMinPathLen = spec.minEditsFinish + neededDetour + 2;
    final minLong = max(neededMinPathLen, (totalCells * 0.52).round());
    final maxLong = totalCells;

    final longPath = _findRandomSimplePath(
      rows: spec.rows,
      cols: spec.cols,
      start: start,
      goal: goal,
      minLen: minLong,
      maxLen: maxLong,
      rng: rng,
    );
    if (longPath == null) continue;

    final int maxShortcut = spec.rows <= 4
        ? longPath.length - 1
        : longPath.length - max(2, spec.extraEdits3Star - 1);
    final altPath = _findAlternateBridge(
      rows: spec.rows,
      cols: spec.cols,
      longPath: longPath,
      minDetourLen: max(2, spec.extraEdits3Star),
      minSharedLen: max(3, spec.minEditsFinish - 1),
      maxShortcutLen: max<int>(4, maxShortcut),
      rng: rng,
    );
    if (altPath == null) continue;

    final longSet = longPath.toSet();
    final altSet = altPath.toSet();
    final detourOnly = longPath.where((p) => !altSet.contains(p)).toList();
    final shared = longPath.where((p) => altSet.contains(p) && p != start && p != goal).toList();
    final bridgeOnly = altPath.where((p) => !longSet.contains(p)).toList();

    if (detourOnly.length < spec.extraEdits3Star) continue;
    if (shared.length + bridgeOnly.length < spec.minEditsFinish) continue;

    // Build union opening masks for every cell touched by longPath or altPath.
    final unionMasks = <GridPos, int>{};
    final longMasks = <GridPos, int>{};
    final altMasks = <GridPos, int>{};

    void addPathMasks(List<GridPos> path, Map<GridPos, int> target) {
      for (var i = 0; i < path.length; i++) {
        var mask = 0;
        if (i > 0) mask |= _dirBetween(path[i], path[i - 1]);
        if (i < path.length - 1) mask |= _dirBetween(path[i], path[i + 1]);
        target[path[i]] = (target[path[i]] ?? 0) | mask;
        unionMasks[path[i]] = (unionMasks[path[i]] ?? 0) | mask;
      }
    }

    addPathMasks(longPath, longMasks);
    addPathMasks(altPath, altMasks);

    // Ensure start & goal keep exactly 1 opening (matching Section 3.2).
    final startDir = _dirBetween(longPath[0], longPath[1]);
    final startAltDir = _dirBetween(altPath[0], altPath[1]);
    if (startDir != startAltDir) continue;
    final goalDir = _dirBetween(longPath.last, longPath[longPath.length - 2]);
    final goalAltDir = _dirBetween(altPath.last, altPath[altPath.length - 2]);
    if (goalDir != goalAltDir) continue;

    // Verify junction tile types respect allowTJunction (T-junction only from level 8).
    final tileTypes = <GridPos, TileType>{};
    final solvedRots = <GridPos, int>{};
    for (final entry in unionMasks.entries) {
      final pos = entry.key;
      if (pos == start || pos == goal) continue;
      final t = _tileTypeForMask(entry.value);
      if (t == TileType.tJunction && !spec.allowTJunction) {
        // Use cross instead of T-junction on Levels 1..7 so Section 3.2 stays exact.
        tileTypes[pos] = TileType.cross;
        solvedRots[pos] = 0;
      } else {
        tileTypes[pos] = t;
        solvedRots[pos] = _rotationForExactMask(t, entry.value);
      }
    }

    // Check cross/junction tiles are rotatable enough to achieve desired edits!
    final pathRotatables = altPath
        .where((p) => p != start && p != goal && tileTypes[p] != TileType.cross)
        .toList();
    final detourRotatables = detourOnly
        .where((p) => tileTypes[p] != TileType.cross)
        .toList();

    // Ensure locks leave enough rotatable tiles on both shortcut and detour.
    if (pathRotatables.length < spec.minEditsFinish + 1 &&
        pathRotatables.length + detourRotatables.length <
            spec.minEditsFinish + spec.extraEdits3Star + spec.locks) {
      continue;
    }
    if (detourRotatables.length < spec.extraEdits3Star) continue;

    // Select 3 stars: 2 on detour-only cells (missed by shortcut!) + 1 on shared cell (earned on shortcut!).
    final starPositions = <GridPos>{};
    final detourForStars = List<GridPos>.from(detourOnly)..shuffle(rng);
    final sharedForStar = List<GridPos>.from(shared)..shuffle(rng);
    if (detourForStars.length < 2 || sharedForStar.isEmpty) continue;
    starPositions.add(detourForStars[0]);
    starPositions.add(detourForStars[1]);
    starPositions.add(sharedForStar[0]);

    // Select unused cells for rocks & lions (and optional decoys).
    final unused = <GridPos>[];
    for (var r = 0; r < spec.rows; r++) {
      for (var c = 0; c < spec.cols; c++) {
        final pos = GridPos(r, c);
        if (!unionMasks.containsKey(pos)) unused.add(pos);
      }
    }
    if (unused.length < spec.rocks + spec.lions) continue;

    // Prefer placing lions/rocks adjacent to walkable tiles for engaging hazard UX.
    unused.sort((a, b) {
      int adjCount(GridPos p) {
        var n = 0;
        for (final d in DirectionMask.cardinalDirections) {
          if (unionMasks.containsKey(p.move(d))) n++;
        }
        return n;
      }
      return adjCount(b) - adjCount(a);
    });
    final topUnused = unused.take(min(unused.length, spec.rocks + spec.lions + 4)).toList()
      ..shuffle(rng);
    final rockPositions = topUnused.take(spec.rocks).toSet();
    final lionPositions = topUnused.skip(spec.rocks).take(spec.lions).toSet();

    // Select lock positions (prefer straight/corner/cross tiles along path that won't block required edits).
    final lockCandidates = <GridPos>[
      ...detourOnly.where((p) => tileTypes[p] != TileType.cross),
      ...shared.where((p) => tileTypes[p] != TileType.cross),
    ]..shuffle(rng);

    // Ensure after placing locks we still have >= minEditsFinish rotatable on shortcut
    // and >= extraEdits3Star rotatable on detourOnly.
    final lockPositions = <GridPos>{};
    for (final cand in lockCandidates) {
      if (lockPositions.length >= spec.locks) break;
      final remainingDetourRot = detourRotatables
          .where((p) => p != cand && !lockPositions.contains(p))
          .length;
      final remainingAltRot = pathRotatables
          .where((p) => p != cand && !lockPositions.contains(p))
          .length;
      if (remainingDetourRot >= spec.extraEdits3Star &&
          remainingAltRot >= spec.minEditsFinish) {
        lockPositions.add(cand);
      }
    }
    if (lockPositions.length != spec.locks) continue;

    // Choose which shortcut tiles and detour tiles start scrambled.
    final altPool = pathRotatables.where((p) => !lockPositions.contains(p)).toList()
      ..shuffle(rng);
    final detourPool =
        detourRotatables.where((p) => !lockPositions.contains(p)).toList()
          ..shuffle(rng);

    if (altPool.length < spec.minEditsFinish ||
        detourPool.length < spec.extraEdits3Star) {
      continue;
    }

    final scrambledShortcut = altPool.take(spec.minEditsFinish).toSet();
    final scrambledDetour = detourPool.take(spec.extraEdits3Star).toSet();

    // Assign water vs land per animal rule (Section 3.3).
    bool isWaterForPath(GridPos pos, int idx) {
      if (spec.animal == AnimalType.monkey) return false;
      if (spec.animal == AnimalType.fish) return true;
      // Tortoise: mix land and water!
      return (pos.row + pos.col + spec.id + idx) % 2 == 0;
    }

    final initialGrid = <List<TileData>>[];
    final solutionMatrix = <List<int>>[];
    var pathTileIdx = 0;

    for (var r = 0; r < spec.rows; r++) {
      final rowTiles = <TileData>[];
      final rowSol = <int>[];
      for (var c = 0; c < spec.cols; c++) {
        final pos = GridPos(r, c);
        if (pos == start) {
          final rot = _rotationForExactMask(TileType.start, startDir);
          rowTiles.add(TileData(type: TileType.start, rotation: rot));
          rowSol.add(rot);
        } else if (pos == goal) {
          final rot = _rotationForExactMask(TileType.goal, goalDir);
          rowTiles.add(TileData(type: TileType.goal, rotation: rot));
          rowSol.add(rot);
        } else if (rockPositions.contains(pos)) {
          rowTiles.add(const TileData(type: TileType.rock));
          rowSol.add(0);
        } else if (lionPositions.contains(pos)) {
          rowTiles.add(const TileData(type: TileType.lion));
          rowSol.add(0);
        } else if (unionMasks.containsKey(pos)) {
          pathTileIdx++;
          final rawType = tileTypes[pos]!;
          final water = isWaterForPath(pos, pathTileIdx);
          final actualType =
              (water && rawType == TileType.straight) ? TileType.water : rawType;
          final sRot = solvedRots[pos]!;
          final locked = lockPositions.contains(pos);
          final star = starPositions.contains(pos);
          final solvedTile = TileData(
            type: actualType,
            rotation: sRot,
            locked: locked,
            hasStar: star,
            isWater: water,
          );
          final shouldScramble =
              scrambledShortcut.contains(pos) || scrambledDetour.contains(pos);
          final initRot =
              shouldScramble ? _wrongRotation(solvedTile, rng) : sRot;
          rowTiles.add(solvedTile.copyWith(rotation: initRot));
          rowSol.add(sRot);
        } else {
          // Unused cell: place harmless decoy tile or empty grass.
          final roll = rng.nextInt(10);
          if (roll < 3) {
            rowTiles.add(const TileData(type: TileType.empty));
            rowSol.add(0);
          } else {
            final useTJunction = spec.allowTJunction && roll == 9;
            final decoyType = useTJunction
                ? TileType.tJunction
                : (roll.isEven ? TileType.corner : TileType.straight);
            final decoyWater = spec.animal == AnimalType.monkey
                ? (roll == 8)
                : spec.animal == AnimalType.fish
                    ? (roll != 7) // land decoy trap on Fish levels
                    : rng.nextBool();
            final actualType = (decoyWater && decoyType == TileType.straight)
                ? TileType.water
                : decoyType;
            final rot = rng.nextInt(4);
            rowTiles.add(TileData(
              type: actualType,
              rotation: rot,
              isWater: decoyWater,
            ));
            rowSol.add(rot);
          }
        }
      }
      initialGrid.add(rowTiles);
      solutionMatrix.add(rowSol);
    }

    final level = LevelData(
      schemaVersion: 1,
      id: spec.id,
      revision: 1,
      animal: spec.animal,
      rows: spec.rows,
      cols: spec.cols,
      grid: initialGrid,
      solution: solutionMatrix,
    );

    // 1. Must NOT start solved.
    if (PathFinder.walk(level).isSuccess) continue;

    // 2. Stored 3-star solution must actually succeed with 3 stars.
    final solvedLevel = level.applySolution();
    final solvedWalk = PathFinder.walk(solvedLevel);
    if (!solvedWalk.isSuccess || solvedWalk.starsEarned != 3) continue;

    // 3. Shortcut state (unscrambling only scrambledShortcut) must succeed with < 3 stars!
    var shortcutLevel = level;
    for (final p in scrambledShortcut) {
      shortcutLevel = shortcutLevel.withTileAt(
        p,
        shortcutLevel.tileAt(p).copyWith(rotation: solutionMatrix[p.row][p.col]),
      );
    }
    final shortcutWalk = PathFinder.walk(shortcutLevel);
    if (!shortcutWalk.isSuccess || shortcutWalk.starsEarned >= 3) continue;

    // 4. Verify exact edit counts on both routes.
    final finishEdits = PathFinder.countDifferingOpenings(level, shortcutLevel);
    final threeStarEdits = PathFinder.countDifferingOpenings(level, solvedLevel);
    if (finishEdits != spec.minEditsFinish) continue;
    if (threeStarEdits != spec.minEditsFinish + spec.extraEdits3Star) continue;

    // 5. Verify Tortoise actually mixes land & water on the 3-star path.
    if (spec.animal == AnimalType.tortoise) {
      var sawWater = false;
      var sawLand = false;
      for (final pos in solvedWalk.path) {
        final t = solvedLevel.tileAt(pos);
        if (t.type == TileType.start || t.type == TileType.goal) continue;
        if (t.isWater) sawWater = true;
        if (!t.isWater) sawLand = true;
      }
      if (!sawWater || !sawLand) continue;
    }

    return level;
  }

  throw StateError('Failed to generate level ${spec.id} matching spec $spec');
}

void main() {
  final specs = _buildSpecs();
  final generated = <Map<String, dynamic>>[];

  for (final spec in specs) {
    final level = _generateLevel(spec);
    stdout.writeln(
      'Level ${spec.id.toString().padLeft(2)}: ${spec.animal.name.padRight(8)} '
      '${spec.rows}x${spec.cols} locks=${spec.locks} rocks=${spec.rocks} lions=${spec.lions} '
      'edits=${spec.minEditsFinish}+${spec.extraEdits3Star} (tJ=${spec.allowTJunction})',
    );
    generated.add(level.toJson());
  }

  final file = File('assets/levels/levels.json');
  final encoder = const JsonEncoder.withIndent('  ');
  file.writeAsStringSync('${encoder.convert(generated)}\n');
  stdout.writeln('\nWrote ${generated.length} validated levels to ${file.path}');
}
