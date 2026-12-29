import 'dart:convert';
import 'dart:io';

/// Pure-Dart direction bitmask mirroring `lib/data/models/tile_data.dart`.
abstract final class DirMask {
  static const int none = 0;
  static const int north = 1;
  static const int east = 2;
  static const int south = 4;
  static const int west = 8;
  static const int all = north | east | south | west;
  static const List<int> allDirs = [north, east, south, west];

  static int rotateClockwise(int mask, int steps) {
    final n = ((steps % 4) + 4) % 4;
    var r = mask & all;
    for (var i = 0; i < n; i++) {
      r = ((r << 1) | (r >> 3)) & all;
    }
    return r;
  }

  static int opposite(int dir) => switch (dir) {
        north => south,
        east => west,
        south => north,
        west => east,
        _ => none,
      };
}

class Pos {
  const Pos(this.row, this.col);
  final int row;
  final int col;

  Pos move(int dir) => switch (dir) {
        DirMask.north => Pos(row - 1, col),
        DirMask.east => Pos(row, col + 1),
        DirMask.south => Pos(row + 1, col),
        DirMask.west => Pos(row, col - 1),
        _ => this,
      };

  @override
  bool operator ==(Object other) =>
      other is Pos && other.row == row && other.col == col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => '($row,$col)';
}

/// Strict offline validator for PRD/TRD v2.0 levels (sections 3.2, 3.5, 4.5, 4.7).
/// Run via: `dart run tool/validate_levels.dart [path/to/levels.json] [--only 1,4,11,60]`
class LevelSpecRange {
  const LevelSpecRange({
    required this.minRows,
    required this.maxRows,
    required this.minCols,
    required this.maxCols,
    required this.minLocks,
    required this.maxLocks,
    required this.minRocks,
    required this.maxRocks,
    required this.minLions,
    required this.maxLions,
    required this.minEasyTaps,
    required this.maxEasyTaps,
    required this.minStarTaps,
    required this.maxStarTaps,
    this.isIntro = false,
  });

  final int minRows;
  final int maxRows;
  final int minCols;
  final int maxCols;
  final int minLocks;
  final int maxLocks;
  final int minRocks;
  final int maxRocks;
  final int minLions;
  final int maxLions;
  final int minEasyTaps;
  final int maxEasyTaps;
  final int minStarTaps;
  final int? maxStarTaps;
  final bool isIntro;
}

LevelSpecRange specForLevel(int id) {
  final isIntro = id == 7 || id == 11 || id == 14;
  if (id <= 3) {
    return const LevelSpecRange(
      minRows: 3,
      maxRows: 3,
      minCols: 3,
      maxCols: 4,
      minLocks: 0,
      maxLocks: 1,
      minRocks: 0,
      maxRocks: 0,
      minLions: 0,
      maxLions: 0,
      minEasyTaps: 2,
      maxEasyTaps: 4,
      minStarTaps: 0,
      maxStarTaps: null,
    );
  }
  if (id <= 10) {
    return LevelSpecRange(
      minRows: 4,
      maxRows: 5,
      minCols: 4,
      maxCols: 5,
      minLocks: 1,
      maxLocks: 2,
      minRocks: id >= 5 ? 1 : 0,
      maxRocks: id >= 5 ? 1 : 0,
      minLions: 0,
      maxLions: 0,
      minEasyTaps: isIntro ? 1 : 5,
      maxEasyTaps: 8,
      minStarTaps: isIntro ? 0 : 9,
      maxStarTaps: 14,
      isIntro: isIntro,
    );
  }
  if (id <= 20) {
    return LevelSpecRange(
      minRows: 5,
      maxRows: 5,
      minCols: 5,
      maxCols: 6,
      minLocks: 2,
      maxLocks: 3,
      minRocks: 0,
      maxRocks: 4,
      minLions: id >= 14 ? 1 : 0,
      maxLions: id >= 14 ? 2 : 0,
      minEasyTaps: isIntro ? 1 : 8,
      maxEasyTaps: 12,
      minStarTaps: isIntro ? 0 : 14,
      maxStarTaps: 20,
      isIntro: isIntro,
    );
  }
  if (id <= 40) {
    return const LevelSpecRange(
      minRows: 5,
      maxRows: 6,
      minCols: 6,
      maxCols: 6,
      minLocks: 2,
      maxLocks: 4,
      minRocks: 2,
      maxRocks: 3,
      minLions: 1,
      maxLions: 2,
      minEasyTaps: 10,
      maxEasyTaps: 14,
      minStarTaps: 17,
      maxStarTaps: 24,
    );
  }
  return const LevelSpecRange(
    minRows: 6,
    maxRows: 6,
    minCols: 6,
    maxCols: 6,
    minLocks: 3,
    maxLocks: 4,
    minRocks: 0,
    maxRocks: 4,
    minLions: 2,
    maxLions: 3,
    minEasyTaps: 12,
    maxEasyTaps: 16,
    minStarTaps: 20,
    maxStarTaps: 27,
  );
}

class RawTile {
  const RawTile({
    required this.type,
    required this.isWater,
    required this.rotation,
    required this.hasStar,
    required this.locked,
  });

  final String type;
  final bool isWater;
  final int rotation;
  final bool hasStar;
  final bool locked;

  bool get isRotatable =>
      !locked && (type == 'straight' || type == 'corner');

  int get baseOpenings => switch (type) {
        'straight' => DirMask.north | DirMask.south,
        'corner' => DirMask.north | DirMask.east,
        'start' => DirMask.east,
        'goal' => DirMask.north,
        _ => DirMask.none,
      };

  int openingsAt(int rot) => DirMask.rotateClockwise(baseOpenings, rot);
}

RawTile _parseRawTile(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return RawTile(
      type: (raw['type'] as String).toLowerCase(),
      isWater: raw['terrain'] == 'water',
      rotation: ((raw['rotation'] as int?) ?? 0) % 4,
      hasStar: (raw['star'] as bool?) ?? false,
      locked: (raw['locked'] as bool?) ?? false,
    );
  }
  final tok = (raw as String).trim();
  final hasStar = tok.contains('*');
  final locked = tok.contains('!');
  final clean = tok.replaceAll('*', '').replaceAll('!', '');
  final parts = clean.split(':');
  var name = parts[0].toLowerCase();
  var isWater = false;
  if (name.startsWith('water_')) {
    isWater = true;
    name = name.substring('water_'.length);
  }
  if (name == 'water') {
    isWater = true;
    name = 'straight';
  }
  if (name == 'tjunction' || name == 't') name = 't_junction';
  final rot = parts.length == 2 ? int.parse(parts[1]) % 4 : 0;
  return RawTile(
    type: name,
    isWater: isWater,
    rotation: rot,
    hasStar: hasStar,
    locked: locked,
  );
}

bool _canEnter(String animal, RawTile tile) {
  if (tile.type == 'empty' || tile.type == 'rock' || tile.type == 'lion') {
    return false;
  }
  return switch (animal) {
    'monkey' => !tile.isWater,
    'fish' => tile.isWater,
    'tortoise' => true,
    _ => false,
  };
}

class WalkCheck {
  const WalkCheck({
    required this.success,
    required this.stars,
    required this.path,
  });

  final bool success;
  final int stars;
  final List<Pos> path;
}

/// Deterministic single-route walker for straight+corner-only levels (spec 3.2 & 4.6).
WalkCheck walkSingleRoute({
  required List<List<RawTile>> grid,
  required List<List<int>> rotations,
  required String animal,
}) {
  final rows = grid.length;
  final cols = grid[0].length;
  Pos? start;
  Pos? goal;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      if (grid[r][c].type == 'start') start = Pos(r, c);
      if (grid[r][c].type == 'goal') goal = Pos(r, c);
    }
  }
  if (start == null || goal == null) {
    return const WalkCheck(success: false, stars: 0, path: []);
  }

  final path = <Pos>[start];
  final visited = <Pos>{start};
  var stars = grid[start.row][start.col].hasStar ? 1 : 0;
  var cur = start;
  int? cameFromDir;

  while (true) {
    final tile = grid[cur.row][cur.col];
    final rot = rotations[cur.row][cur.col];
    final mask = tile.openingsAt(rot);
    final exits = DirMask.allDirs
        .where((d) => (mask & d) != 0 && d != cameFromDir)
        .toList();
    if (exits.isEmpty || exits.length > 1) {
      return WalkCheck(success: false, stars: stars, path: path);
    }
    final dir = exits.first;
    final next = cur.move(dir);
    if (next.row < 0 || next.row >= rows || next.col < 0 || next.col >= cols) {
      return WalkCheck(success: false, stars: stars, path: path);
    }
    final nextTile = grid[next.row][next.col];
    if (!_canEnter(animal, nextTile)) {
      return WalkCheck(success: false, stars: stars, path: path);
    }
    final opposite = DirMask.opposite(dir);
    final nextMask = nextTile.openingsAt(rotations[next.row][next.col]);
    if ((nextMask & opposite) == 0) {
      return WalkCheck(success: false, stars: stars, path: path);
    }
    if (visited.contains(next)) {
      return WalkCheck(success: false, stars: stars, path: path);
    }
    visited.add(next);
    path.add(next);
    if (nextTile.hasStar) stars++;
    if (next == goal) {
      return WalkCheck(success: true, stars: stars, path: path);
    }
    cur = next;
    cameFromDir = opposite;
  }
}

int countClockwiseTaps(
  List<List<RawTile>> grid,
  List<List<int>> targetRotations, {
  Iterable<Pos>? onlyPositions,
}) {
  var taps = 0;
  if (onlyPositions != null) {
    final seen = <Pos>{};
    for (final p in onlyPositions) {
      if (!seen.add(p)) continue;
      final tile = grid[p.row][p.col];
      if (!tile.isRotatable) continue;
      final period = tile.type == 'straight' ? 2 : 4;
      final diff = ((targetRotations[p.row][p.col] - tile.rotation) % period +
              period) %
          period;
      taps += diff;
    }
    return taps;
  }
  for (var r = 0; r < grid.length; r++) {
    for (var c = 0; c < grid[r].length; c++) {
      final tile = grid[r][c];
      if (!tile.isRotatable) continue;
      final period = tile.type == 'straight' ? 2 : 4;
      final diff = ((targetRotations[r][c] - tile.rotation) % period + period) %
          period;
      taps += diff;
    }
  }
  return taps;
}

/// Finds minimum-tap solution, verifies no shorter/equal solution beats 1 star,
/// and tracks the minimum stars collected across all explored solvable routes.
({int minTaps, int maxStarsAtMinTaps, int minStarsFound}) analyzeGridRoutes({
  required List<List<RawTile>> grid,
  required String animal,
  int? upperBoundTaps,
  int upperBoundStars = 0,
}) {
  final rows = grid.length;
  final cols = grid[0].length;
  Pos? start;
  Pos? goal;
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      if (grid[r][c].type == 'start') start = Pos(r, c);
      if (grid[r][c].type == 'goal') goal = Pos(r, c);
    }
  }
  if (start == null || goal == null) {
    return (minTaps: 999, maxStarsAtMinTaps: 0, minStarsFound: 0);
  }

  final startRot = List<List<int>>.generate(
    rows,
    (r) => List<int>.generate(cols, (c) => grid[r][c].rotation),
  );

  int? minTapsForTile(Pos pos, int neededMask) {
    final t = grid[pos.row][pos.col];
    if (t.type == 'start' || t.type == 'goal') {
      return (t.openingsAt(t.rotation) & neededMask) == neededMask ? 0 : null;
    }
    if (t.type != 'straight' && t.type != 'corner') return null;
    if (t.locked) {
      return t.openingsAt(t.rotation) == neededMask ? 0 : null;
    }
    final period = t.type == 'straight' ? 2 : 4;
    for (var k = 0; k < period; k++) {
      final rot = (t.rotation + k) % 4;
      if (t.openingsAt(rot) == neededMask) return k;
    }
    return null;
  }

  var bestTaps = upperBoundTaps ?? 999999;
  var bestStarsAtBest = upperBoundTaps == null ? 0 : upperBoundStars;
  var minStarsFound = upperBoundTaps == null ? 999 : upperBoundStars;

  final startMask =
      grid[start.row][start.col].openingsAt(startRot[start.row][start.col]);
  final firstDirs =
      DirMask.allDirs.where((d) => (startMask & d) != 0).toList();
  if (firstDirs.isEmpty) {
    return (minTaps: 999, maxStarsAtMinTaps: 0, minStarsFound: 0);
  }

  final visited = <Pos>{start};

  void dfs(Pos cur, int incomingMask, int tapsSoFar, int starsSoFar) {
    if (tapsSoFar > bestTaps) return;

    for (final outDir in DirMask.allDirs) {
      if (outDir == incomingMask) continue;
      final neededCurMask = incomingMask | outDir;
      final stepCost = minTapsForTile(cur, neededCurMask);
      if (stepCost == null) continue;

      final nextTaps = tapsSoFar + stepCost;
      if (nextTaps > bestTaps) continue;

      final nextPos = cur.move(outDir);
      if (nextPos.row < 0 ||
          nextPos.row >= rows ||
          nextPos.col < 0 ||
          nextPos.col >= cols) {
        continue;
      }
      if (visited.contains(nextPos)) continue;
      final nextTile = grid[nextPos.row][nextPos.col];
      if (!_canEnter(animal, nextTile)) continue;
      final nextIn = DirMask.opposite(outDir);

      if (nextPos == goal) {
        final goalMask = nextTile.openingsAt(nextTile.rotation);
        if ((goalMask & nextIn) == 0) continue;
        final totalStars = starsSoFar + (nextTile.hasStar ? 1 : 0);
        if (totalStars < minStarsFound) {
          minStarsFound = totalStars;
        }
        if (nextTaps < bestTaps) {
          bestTaps = nextTaps;
          bestStarsAtBest = totalStars;
        } else if (nextTaps == bestTaps && totalStars > bestStarsAtBest) {
          bestStarsAtBest = totalStars;
        }
        continue;
      }

      if (nextTile.type != 'straight' && nextTile.type != 'corner') continue;
      visited.add(nextPos);
      dfs(
        nextPos,
        nextIn,
        nextTaps,
        starsSoFar + (nextTile.hasStar ? 1 : 0),
      );
      visited.remove(nextPos);
    }
  }

  final firstDir = firstDirs.first;
  final s1 = start.move(firstDir);
  if (s1.row >= 0 && s1.row < rows && s1.col >= 0 && s1.col < cols) {
    final s1Tile = grid[s1.row][s1.col];
    if (_canEnter(animal, s1Tile) &&
        (s1Tile.type == 'straight' || s1Tile.type == 'corner')) {
      visited.add(s1);
      dfs(
        s1,
        DirMask.opposite(firstDir),
        0,
        (grid[start.row][start.col].hasStar ? 1 : 0) + (s1Tile.hasStar ? 1 : 0),
      );
    }
  }

  return (
    minTaps: bestTaps,
    maxStarsAtMinTaps: bestStarsAtBest,
    minStarsFound: minStarsFound == 999 ? 0 : minStarsFound,
  );
}

List<String> validateLevelJson(Map<String, dynamic> json) {
  final errors = <String>[];
  final id = json['id'] as int;
  final rows = json['rows'] as int;
  final cols = json['cols'] as int;
  final animal = (json['animal'] as String).toLowerCase();
  final rawTiles = json['tiles'] as List<dynamic>;
  final spec = specForLevel(id);

  if (rows < spec.minRows || rows > spec.maxRows || cols < spec.minCols || cols > spec.maxCols) {
    errors.add('grid ${rows}x$cols outside ${spec.minRows}-${spec.maxRows}x${spec.minCols}-${spec.maxCols}');
  }

  final grid = [
    for (final row in rawTiles)
      [for (final cell in row as List<dynamic>) _parseRawTile(cell)],
  ];

  // Check schema 4.5 object format
  if (rawTiles.first is List && (rawTiles.first as List).first is! Map) {
    errors.add('tiles not in v2.0 object format {type, terrain, rotation, star, locked}');
  }

  var locks = 0;
  var rocks = 0;
  var lions = 0;
  var stars = 0;
  var badTiles = 0;

  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final t = grid[r][c];
      if (t.type == 't_junction' || t.type == 'cross') badTiles++;
      if (t.locked) locks++;
      if (t.type == 'rock') rocks++;
      if (t.type == 'lion') lions++;
      if (t.hasStar) stars++;
    }
  }

  if (badTiles > 0) errors.add('contains $badTiles forbidden T/cross tile(s)');
  if (stars != 3) errors.add('expected 3 stars, found $stars');
  if (locks < spec.minLocks || locks > spec.maxLocks) {
    errors.add('locks=$locks outside ${spec.minLocks}..${spec.maxLocks}');
  }
  if (rocks < spec.minRocks || rocks > spec.maxRocks) {
    errors.add('rocks=$rocks outside ${spec.minRocks}..${spec.maxRocks}');
  }
  if (lions < spec.minLions || lions > spec.maxLions) {
    errors.add('lions=$lions outside ${spec.minLions}..${spec.maxLions}');
  }

  final easyRaw = json['easySolution'];
  final starRaw = json['starSolution'];
  if (easyRaw is! List || starRaw is! List) {
    errors.add('missing easySolution and/or starSolution');
    return errors;
  }

  final easySol = [
    for (final row in easyRaw) [for (final v in row as List) (v as int) % 4],
  ];
  final starSol = [
    for (final row in starRaw) [for (final v in row as List) (v as int) % 4],
  ];

  // Must not start solved
  final initRot = [
    for (var r = 0; r < rows; r++) [for (var c = 0; c < cols; c++) grid[r][c].rotation],
  ];
  if (badTiles == 0) {
    final initWalk = walkSingleRoute(grid: grid, rotations: initRot, animal: animal);
    if (initWalk.success) {
      errors.add('starts already solved');
    }

    final easyWalk = walkSingleRoute(grid: grid, rotations: easySol, animal: animal);
    if (!easyWalk.success) {
      errors.add('easySolution does not reach goal');
    } else if (easyWalk.stars != 1) {
      errors.add('easySolution collects ${easyWalk.stars} stars (expected 1)');
    }

    final starWalk = walkSingleRoute(grid: grid, rotations: starSol, animal: animal);
    if (!starWalk.success) {
      errors.add('starSolution does not reach goal');
    } else if (starWalk.stars != 3) {
      errors.add('starSolution collects ${starWalk.stars} stars (expected 3)');
    }

    // Every solvable route must pass through Goal's unique single-entry neighbor,
    // which must carry 1 star; the other 2 stars must sit on the 3-star detour only.
    Pos? goalPos;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (grid[r][c].type == 'goal') goalPos = Pos(r, c);
      }
    }
    if (goalPos != null) {
      final goalMask = grid[goalPos.row][goalPos.col].openingsAt(
        grid[goalPos.row][goalPos.col].rotation,
      );
      final goalDirs = DirMask.allDirs.where((d) => (goalMask & d) != 0).toList();
      if (goalDirs.length != 1) {
        errors.add('goal must have exactly 1 opening (found ${goalDirs.length})');
      } else {
        final preGoal = goalPos.move(goalDirs.first);
        if (preGoal.row < 0 ||
            preGoal.row >= rows ||
            preGoal.col < 0 ||
            preGoal.col >= cols) {
          errors.add('tile before goal $preGoal is out of bounds');
        } else if (!grid[preGoal.row][preGoal.col].hasStar) {
          errors.add('tile just before goal $preGoal must have a star');
        }
      }
    }

    if (easyWalk.success && starWalk.success) {
      final easySet = easyWalk.path.toSet();
      final detourStars = starWalk.path
          .where((p) => !easySet.contains(p) && grid[p.row][p.col].hasStar)
          .toSet()
          .length;
      if (detourStars != 2) {
        errors.add('expected 2 stars on 3-star detour only (found $detourStars)');
      }
    }

    // Confirm no solvable route collects 0 stars (checked via Goal single-entry
    // proof above AND route DFS for all levels 1–60).
    if (easyWalk.success && starWalk.success) {
      final easyTapsCheck = countClockwiseTaps(
        grid,
        easySol,
        onlyPositions: easyWalk.path,
      );
      final minRouteAnalysis = analyzeGridRoutes(
        grid: grid,
        animal: animal,
        upperBoundTaps: easyTapsCheck,
        upperBoundStars: easyWalk.stars,
      );
      if (minRouteAnalysis.minStarsFound < 1) {
        errors.add(
          'a solvable route collects ${minRouteAnalysis.minStarsFound} stars (min 1)',
        );
      }
    }

    final easyTaps = countClockwiseTaps(
      grid,
      easySol,
      onlyPositions: easyWalk.path,
    );
    final starTaps = countClockwiseTaps(
      grid,
      starSol,
      onlyPositions: starWalk.path,
    );
    if (easyTaps < spec.minEasyTaps || easyTaps > spec.maxEasyTaps) {
      errors.add('easyTaps=$easyTaps outside ${spec.minEasyTaps}..${spec.maxEasyTaps}');
    }
    if (spec.minStarTaps > 0 && starTaps < spec.minStarTaps) {
      errors.add('starTaps=$starTaps below min ${spec.minStarTaps}');
    }
    if (spec.maxStarTaps != null && starTaps > spec.maxStarTaps!) {
      errors.add('starTaps=$starTaps above max ${spec.maxStarTaps}');
    }

    if (id >= 4 && easyWalk.success && starWalk.success) {
      if (easyTaps > starTaps * 0.60 + 1e-9) {
        errors.add(
          'easyTaps ($easyTaps) > 60% of starTaps ($starTaps = ${(starTaps * 0.60).toStringAsFixed(1)})',
        );
      }

      // First 2 rotatable tiles on easy route start correctly rotated
      final firstRotatable = easyWalk.path
          .where((p) => grid[p.row][p.col].isRotatable)
          .take(2)
          .toList();
      for (final p in firstRotatable) {
        final t = grid[p.row][p.col];
        final period = t.type == 'straight' ? 2 : 4;
        if ((t.rotation % period) != (easySol[p.row][p.col] % period)) {
          errors.add('first 2 rotatable easy tiles not pre-rotated at $p');
          break;
        }
      }

      // Shortest solution collects <= 1 star
      final analysis = analyzeGridRoutes(
        grid: grid,
        animal: animal,
        upperBoundTaps: easyTaps,
        upperBoundStars: easyWalk.stars,
      );
      if (analysis.maxStarsAtMinTaps > 1) {
        errors.add(
          'shortest solution (${analysis.minTaps} taps) collects ${analysis.maxStarsAtMinTaps} stars (max 1)',
        );
      }
      if (analysis.minTaps < easyTaps) {
        errors.add(
          'a shorter solution (${analysis.minTaps} taps) exists than easySolution ($easyTaps taps)',
        );
      }
    }
  }

  return errors;
}

void main(List<String> args) {
  var filePath = 'assets/levels/levels.json';
  Set<int>? onlyIds;

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--only' && i + 1 < args.length) {
      onlyIds = args[i + 1]
          .split(',')
          .map((s) => int.parse(s.trim()))
          .toSet();
      i++;
    } else if (!args[i].startsWith('--')) {
      filePath = args[i];
    }
  }

  final raw = File(filePath).readAsStringSync();
  final list = (jsonDecode(raw) as List<dynamic>).cast<Map<String, dynamic>>();
  var passCount = 0;
  var failCount = 0;

  for (final lvl in list) {
    final id = lvl['id'] as int;
    if (onlyIds != null && !onlyIds.contains(id)) continue;
    final errs = validateLevelJson(lvl);
    if (errs.isEmpty) {
      passCount++;
      stdout.writeln('PASS L$id');
    } else {
      failCount++;
      stdout.writeln('FAIL L$id: ${errs.join('; ')}');
    }
  }

  stdout.writeln('---');
  stdout.writeln('Passed: $passCount, Failed: $failCount');
  if (failCount > 0) exitCode = 1;
}
