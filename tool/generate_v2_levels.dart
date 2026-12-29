import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'validate_levels.dart';

/// Generates pure-Dart PRD/TRD v2.0 straight+corner-only levels with two
/// switchable routes (`easySolution` and `starSolution`).
/// Usage: `dart run tool/generate_v2_levels.dart --only 1,4,11,60`
class _GenTile {
  _GenTile({
    required this.type,
    required this.isWater,
    required this.rotation,
  });

  String type;
  bool isWater;
  int rotation;
  bool hasStar = false;
  bool locked = false;

  bool get isRotatable =>
      !locked && (type == 'straight' || type == 'corner');

  Map<String, dynamic> toJson() => {
        'type': type,
        'terrain': isWater ? 'water' : 'land',
        'rotation': rotation % 4,
        'star': hasStar,
        'locked': locked,
      };
}

int _rotForMask(String type, int mask) {
  final base = switch (type) {
    'straight' => DirMask.north | DirMask.south,
    'corner' => DirMask.north | DirMask.east,
    'start' => DirMask.east,
    'goal' => DirMask.north,
    _ => DirMask.none,
  };
  for (var r = 0; r < 4; r++) {
    if (DirMask.rotateClockwise(base, r) == mask) return r;
  }
  throw StateError('No rotation of $type produces mask $mask');
}

int _dirFrom(Pos a, Pos b) {
  final dr = b.row - a.row;
  final dc = b.col - a.col;
  if (dr == -1 && dc == 0) return DirMask.north;
  if (dr == 0 && dc == 1) return DirMask.east;
  if (dr == 1 && dc == 0) return DirMask.south;
  if (dr == 0 && dc == -1) return DirMask.west;
  throw StateError('Non-adjacent positions $a -> $b');
}

bool _isStraightPair(int m) =>
    m == (DirMask.north | DirMask.south) ||
    m == (DirMask.east | DirMask.west);

bool _isCornerPair(int m) => m != DirMask.none && !_isStraightPair(m);

Map<String, dynamic>? _tryGenerateOne({
  required int id,
  required String animal,
  required int rows,
  required int cols,
  required int targetLocks,
  required int targetRocks,
  required int targetLions,
  required Random rng,
  required int minEasyLen,
  required int maxEasyLen,
  required int minStarLen,
  required int maxStarLen,
}) {
  bool inB(int r, int c) => r >= 0 && r < rows && c >= 0 && c < cols;
  final dirs = DirMask.allDirs;

  final start = Pos(rng.nextInt(rows), rng.nextInt(cols));
  final sDir = dirs[rng.nextInt(4)];
  final s1 = start.move(sDir);
  if (!inB(s1.row, s1.col)) return null;
  final sIn = DirMask.opposite(sDir);
  final sPerp = dirs.where((d) => d != sIn && d != sDir).toList();
  final a1 = s1.move(sPerp[0]);
  final a2 = s1.move(sPerp[1]);
  if (!inB(a1.row, a1.col) || !inB(a2.row, a2.col)) return null;

  final goal = Pos(rng.nextInt(rows), rng.nextInt(cols));
  if (goal == start || goal == s1) return null;
  final gDir = dirs[rng.nextInt(4)];
  final g1 = goal.move(gDir);
  if (!inB(g1.row, g1.col) || g1 == start || g1 == s1) return null;
  final gOut = DirMask.opposite(gDir);
  final gPerp = dirs.where((d) => d != gOut && d != gDir).toList();
  final b1 = g1.move(gPerp[0]);
  final b2 = g1.move(gPerp[1]);
  if (!inB(b1.row, b1.col) || !inB(b2.row, b2.col)) return null;

  final reserved = <Pos>{start, s1, g1, goal};
  if (reserved.contains(a1) ||
      reserved.contains(a2) ||
      reserved.contains(b1) ||
      reserved.contains(b2)) {
    return null;
  }
  if (a1 == a2 || b1 == b2) return null;

  final swap = rng.nextBool();
  final eStart = swap ? a2 : a1;
  final tStart = swap ? a1 : a2;
  final eEnd = swap ? b1 : b2;
  final tEnd = swap ? b2 : b1;
  if (eStart == tStart || eEnd == tEnd || eStart == tEnd || tStart == eEnd) {
    return null;
  }

  List<Pos>? randomPath(
    Pos from,
    Pos to,
    Set<Pos> blocked,
    int minLen,
    int maxLen, {
    bool preferLong = false,
  }) {
    var nodes = 0;
    List<Pos>? found;
    final vis = <Pos>{from};
    final path = <Pos>[from];

    bool dfs(Pos cur) {
      nodes++;
      if (nodes > 450) return false;
      if (cur == to) {
        if (path.length >= minLen && path.length <= maxLen) {
          found = List<Pos>.of(path);
          return true;
        }
        return false;
      }
      if (path.length >= maxLen) return false;
      final remDist = (to.row - cur.row).abs() + (to.col - cur.col).abs();
      if (path.length + remDist > maxLen) return false;

      final nexts = <Pos>[];
      for (final d in dirs) {
        final n = cur.move(d);
        if (!inB(n.row, n.col) || blocked.contains(n) || vis.contains(n)) {
          continue;
        }
        nexts.add(n);
      }
      nexts.shuffle(rng);
      if (preferLong) {
        nexts.sort((x, y) {
          final dx = (to.row - x.row).abs() + (to.col - x.col).abs();
          final dy = (to.row - y.row).abs() + (to.col - y.col).abs();
          return (dy + rng.nextInt(3)) - (dx + rng.nextInt(3));
        });
      }
      for (final n in nexts) {
        vis.add(n);
        path.add(n);
        if (dfs(n)) return true;
        path.removeLast();
        vis.remove(n);
      }
      return false;
    }

    dfs(from);
    return found;
  }

  final easyBranch = randomPath(
    eStart,
    eEnd,
    {...reserved, tStart, tEnd},
    minEasyLen,
    maxEasyLen,
  );
  if (easyBranch == null) return null;

  final starBranch = randomPath(
    tStart,
    tEnd,
    {...reserved, ...easyBranch},
    minStarLen,
    maxStarLen,
    preferLong: true,
  );
  if (starBranch == null || starBranch.length < 3) return null;

  final easyFull = [start, s1, ...easyBranch, g1, goal];
  final starFull = [start, s1, ...starBranch, g1, goal];

  final defaultWater = animal == 'fish';
  final grid = List.generate(
    rows,
    (r) => List.generate(
      cols,
      (c) => _GenTile(type: 'empty', isWater: defaultWater, rotation: 0),
    ),
  );

  grid[start.row][start.col] = _GenTile(
    type: 'start',
    isWater: defaultWater,
    rotation: _rotForMask('start', sDir),
  );
  grid[goal.row][goal.col] = _GenTile(
    type: 'goal',
    isWater: defaultWater,
    rotation: _rotForMask('goal', gDir),
  );

  final easySol = List.generate(rows, (r) => List.filled(cols, 0));
  final starSol = List.generate(rows, (r) => List.filled(cols, 0));
  easySol[start.row][start.col] = grid[start.row][start.col].rotation;
  starSol[start.row][start.col] = grid[start.row][start.col].rotation;
  easySol[goal.row][goal.col] = grid[goal.row][goal.col].rotation;
  starSol[goal.row][goal.col] = grid[goal.row][goal.col].rotation;

  final s1EasyMask = _dirFrom(s1, start) | _dirFrom(s1, eStart);
  final s1StarMask = _dirFrom(s1, start) | _dirFrom(s1, tStart);
  final g1EasyMask = _dirFrom(g1, eEnd) | _dirFrom(g1, goal);
  final g1StarMask = _dirFrom(g1, tEnd) | _dirFrom(g1, goal);
  if (!_isCornerPair(s1EasyMask) ||
      !_isCornerPair(s1StarMask) ||
      !_isCornerPair(g1EasyMask) ||
      !_isCornerPair(g1StarMask)) {
    return null;
  }
  grid[s1.row][s1.col] = _GenTile(
    type: 'corner',
    isWater: defaultWater,
    rotation: _rotForMask('corner', s1EasyMask),
  );
  easySol[s1.row][s1.col] = _rotForMask('corner', s1EasyMask);
  starSol[s1.row][s1.col] = _rotForMask('corner', s1StarMask);

  grid[g1.row][g1.col] = _GenTile(
    type: 'corner',
    isWater: defaultWater,
    rotation: _rotForMask('corner', g1EasyMask),
  );
  easySol[g1.row][g1.col] = _rotForMask('corner', g1EasyMask);
  starSol[g1.row][g1.col] = _rotForMask('corner', g1StarMask);

  void fillBranch(List<Pos> full, List<List<int>> solMat) {
    for (var i = 2; i < full.length - 2; i++) {
      final p = full[i];
      final mask = _dirFrom(p, full[i - 1]) | _dirFrom(p, full[i + 1]);
      final type = _isStraightPair(mask) ? 'straight' : 'corner';
      final rot = _rotForMask(type, mask);
      final isWater = animal == 'fish'
          ? true
          : (animal == 'tortoise' ? rng.nextBool() : false);
      grid[p.row][p.col] = _GenTile(type: type, isWater: isWater, rotation: rot);
      solMat[p.row][p.col] = rot;
    }
  }

  fillBranch(easyFull, easySol);
  fillBranch(starFull, starSol);

  if (animal == 'tortoise') {
    final waterOnPath = [...easyBranch, ...starBranch]
        .where((p) => grid[p.row][p.col].isWater)
        .length;
    if (waterOnPath < 2) {
      grid[starBranch[0].row][starBranch[0].col].isWater = true;
      grid[easyBranch[0].row][easyBranch[0].col].isWater = true;
    }
  }

  // Place 1 star on the tile just before Goal (shared by every solvable route)
  // and 2 stars spaced on the 3-star-only detour.
  grid[g1.row][g1.col].hasStar = true;
  grid[starBranch.first.row][starBranch.first.col].hasStar = true;
  grid[starBranch.last.row][starBranch.last.col].hasStar = true;

  final empties = <Pos>[];
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      if (grid[r][c].type == 'empty') empties.add(Pos(r, c));
    }
  }
  if (empties.length < targetRocks + targetLions) return null;
  empties.shuffle(rng);
  for (var i = 0; i < targetRocks; i++) {
    grid[empties[i].row][empties[i].col].type = 'rock';
  }
  for (var i = 0; i < targetLions; i++) {
    grid[empties[targetRocks + i].row][empties[targetRocks + i].col].type =
        'lion';
  }

  if (targetLocks > starBranch.length) return null;
  final lockCandidates = List<Pos>.of(starBranch)..shuffle(rng);
  for (var i = 0; i < targetLocks; i++) {
    grid[lockCandidates[i].row][lockCandidates[i].col].locked = true;
  }

  final easyRotatables =
      easyFull.where((p) => grid[p.row][p.col].isRotatable).toList();
  if (easyRotatables.length < 3) return null;

  final spec = specForLevel(id);
  final preRotated =
      id >= 4 ? easyRotatables.take(2).toSet() : <Pos>{};
  final scrambleEasy =
      easyRotatables.where((p) => !preRotated.contains(p)).toList();
  final starOnlyRot =
      starBranch.where((p) => grid[p.row][p.col].isRotatable).toList();

  int maxTapsFor(List<Pos> ps) => ps.fold(
        0,
        (s, p) => s + (grid[p.row][p.col].type == 'straight' ? 1 : 3),
      );
  final maxEasyPossible = maxTapsFor(scrambleEasy);
  if (maxEasyPossible < spec.minEasyTaps) return null;

  final easyCap = min(spec.maxEasyTaps, maxEasyPossible);
  final targetEasyTaps =
      spec.minEasyTaps + rng.nextInt(easyCap - spec.minEasyTaps + 1);

  final easyDiffs = <Pos, int>{for (final p in scrambleEasy) p: 1};
  var remEasy = targetEasyTaps - scrambleEasy.length;
  if (remEasy < 0) return null;
  var guard = 0;
  while (remEasy > 0 && guard < 200) {
    guard++;
    final p = scrambleEasy[rng.nextInt(scrambleEasy.length)];
    final maxD = grid[p.row][p.col].type == 'straight' ? 1 : 3;
    if (easyDiffs[p]! < maxD) {
      easyDiffs[p] = easyDiffs[p]! + 1;
      remEasy--;
    }
  }
  if (remEasy != 0) return null;

  for (final p in scrambleEasy) {
    final t = grid[p.row][p.col];
    final period = t.type == 'straight' ? 2 : 4;
    t.rotation = (easySol[p.row][p.col] - easyDiffs[p]! + period) % period;
  }

  int diffOn(Pos p, int targetRot) {
    final t = grid[p.row][p.col];
    final period = t.type == 'straight' ? 2 : 4;
    return ((targetRot - t.rotation) % period + period) % period;
  }

  final switchStarTaps =
      diffOn(s1, starSol[s1.row][s1.col]) + diffOn(g1, starSol[g1.row][g1.col]);
  final maxStarPossible = switchStarTaps + maxTapsFor(starOnlyRot);
  final minStarNeeded = max(
    spec.minStarTaps,
    id >= 4 ? (targetEasyTaps / 0.60).ceil() : 1,
  );
  if (maxStarPossible < minStarNeeded) return null;
  final starCap = spec.maxStarTaps == null
      ? maxStarPossible
      : min(spec.maxStarTaps!, maxStarPossible);
  if (starCap < minStarNeeded) return null;

  final targetStarTaps =
      minStarNeeded + rng.nextInt(starCap - minStarNeeded + 1);
  final starBranchTarget = targetStarTaps - switchStarTaps;
  if (starBranchTarget < 0) return null;

  final starDiffs = <Pos, int>{for (final p in starOnlyRot) p: 0};
  var remStar = starBranchTarget;
  final shuffledStar = List<Pos>.of(starOnlyRot)..shuffle(rng);
  for (final p in shuffledStar) {
    if (remStar <= 0) break;
    starDiffs[p] = 1;
    remStar--;
  }
  guard = 0;
  while (remStar > 0 && guard < 400) {
    guard++;
    final p = starOnlyRot[rng.nextInt(starOnlyRot.length)];
    final maxD = grid[p.row][p.col].type == 'straight' ? 1 : 3;
    if (starDiffs[p]! < maxD) {
      starDiffs[p] = starDiffs[p]! + 1;
      remStar--;
    }
  }
  if (remStar != 0) return null;

  for (final p in starOnlyRot) {
    final t = grid[p.row][p.col];
    final period = t.type == 'straight' ? 2 : 4;
    t.rotation = (starSol[p.row][p.col] - starDiffs[p]! + period) % period;
  }

  // Keep non-route cells at their initial rotation in each stored solution
  // so easySolution only touches the easy route and starSolution only touches the star route.
  final easySet = easyFull.toSet();
  final starSet = starFull.toSet();
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final p = Pos(r, c);
      if (!easySet.contains(p)) easySol[r][c] = grid[r][c].rotation;
      if (!starSet.contains(p)) starSol[r][c] = grid[r][c].rotation;
    }
  }

  final levelJson = <String, dynamic>{
    'schemaVersion': 2,
    'id': id,
    'revision': 2,
    'animal': animal,
    'rows': rows,
    'cols': cols,
    'tiles': [
      for (var r = 0; r < rows; r++)
        [for (var c = 0; c < cols; c++) grid[r][c].toJson()],
    ],
    'easySolution': easySol,
    'starSolution': starSol,
  };

  final errs = validateLevelJson(levelJson);
  if (errs.isNotEmpty) return null;
  return levelJson;
}

Map<String, dynamic> generateValidLevel(int id, Random rng) {
  final spec = specForLevel(id);
  final String animal = switch (id) {
    <= 6 => 'monkey',
    <= 10 => 'fish',
    <= 20 => 'tortoise',
    _ => const ['monkey', 'fish', 'tortoise'][(id - 21) % 3],
  };

  final int rows;
  final int cols;
  final int locks;
  final int rocks;
  final int lions;
  final int maxEasyLen;

  if (id <= 3) {
    rows = 3;
    cols = 4;
    locks = id == 3 ? 1 : 0;
    rocks = 0;
    lions = 0;
    maxEasyLen = 2;
  } else if (id <= 10) {
    rows = id <= 6 ? 4 : 5;
    cols = id <= 6 ? 4 : 5;
    locks = (id == 6 || id >= 9) ? 2 : 1;
    rocks = id >= 5 ? 1 : 0;
    lions = 0;
    maxEasyLen = 5;
  } else if (id <= 20) {
    rows = 5;
    cols = id <= 14 ? 5 : 6;
    locks = id >= 18 ? 3 : 2;
    rocks = id >= 18 ? 2 : 1;
    lions = id >= 18 ? 2 : (id >= 14 ? 1 : 0);
    maxEasyLen = id <= 14 ? 7 : 8;
  } else if (id <= 40) {
    rows = id <= 30 ? 5 : 6;
    cols = 6;
    locks = id >= 36 ? 4 : (id >= 26 ? 3 : 2);
    rocks = id >= 36 ? 3 : 2;
    lions = id >= 31 ? 2 : 1;
    maxEasyLen = 9;
  } else {
    rows = 6;
    cols = 6;
    locks = id >= 51 ? 4 : 3;
    rocks = 2;
    lions = id >= 51 ? 3 : 2;
    maxEasyLen = 10;
  }

  // Try preferred grid size first; if tight (e.g. 5x6 in L21-30), allow spec.maxRows x spec.maxCols.
  final candidates = <(int, int)>[
    (rows, cols),
    if (rows < spec.maxRows || cols < spec.maxCols) (spec.maxRows, spec.maxCols),
  ];

  for (final (r, c) in candidates) {
    for (var attempt = 0; attempt < 50000; attempt++) {
      final result = _tryGenerateOne(
        id: id,
        animal: animal,
        rows: r,
        cols: c,
        targetLocks: locks,
        targetRocks: rocks,
        targetLions: lions,
        rng: rng,
        minEasyLen: 1,
        maxEasyLen: maxEasyLen,
        minStarLen: 3,
        maxStarLen: r * c,
      );
      if (result != null) return result;
    }
  }
  throw StateError('Failed to generate valid v2.0 level $id');
}

void main(List<String> args) {
  var onlyIds = <int>[1, 4, 11, 60];
  var preserveIds = <int>{};
  var allLevels = false;
  var outPath = 'assets/levels/preview_v2_levels.json';

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--only' && i + 1 < args.length) {
      onlyIds = args[i + 1].split(',').map((s) => int.parse(s.trim())).toList();
      i++;
    } else if (args[i] == '--all') {
      allLevels = true;
    } else if (args[i] == '--preserve' && i + 1 < args.length) {
      preserveIds =
          args[i + 1].split(',').map((s) => int.parse(s.trim())).toSet();
      i++;
    } else if (args[i] == '--out' && i + 1 < args.length) {
      outPath = args[i + 1];
      i++;
    }
  }

  final existingById = <int, Map<String, dynamic>>{};
  if (preserveIds.isNotEmpty && File(outPath).existsSync()) {
    final existingList =
        (jsonDecode(File(outPath).readAsStringSync()) as List<dynamic>)
            .cast<Map<String, dynamic>>();
    for (final lvl in existingList) {
      final id = lvl['id'] as int;
      if (preserveIds.contains(id)) existingById[id] = lvl;
    }
  }

  final idsToBuild = allLevels ? [for (var id = 1; id <= 60; id++) id] : onlyIds;
  final rng = Random(20261228);
  final levels = <Map<String, dynamic>>[];

  for (final id in idsToBuild) {
    final preserved = existingById[id];
    final lvl = preserved ?? generateValidLevel(id, rng);
    levels.add(lvl);
    final rawTiles = lvl['tiles'] as List<dynamic>;
    final gridRows = lvl['rows'] as int;
    final gridCols = lvl['cols'] as int;
    var locks = 0;
    var rocks = 0;
    var lions = 0;
    for (var r = 0; r < gridRows; r++) {
      for (var c = 0; c < gridCols; c++) {
        final t = (rawTiles[r] as List<dynamic>)[c] as Map<String, dynamic>;
        if (t['locked'] == true) locks++;
        if (t['type'] == 'rock') rocks++;
        if (t['type'] == 'lion') lions++;
      }
    }
    final tag = preserved != null ? 'Preserved' : 'Generated';
    stdout.writeln(
      '$tag L$id (${gridRows}x$gridCols, ${lvl['animal']}, locks=$locks, rocks=$rocks, lions=$lions)',
    );
  }

  File(outPath).writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(levels),
  );
  stdout.writeln('Wrote ${levels.length} level(s) to $outPath');
}
