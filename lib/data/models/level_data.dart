import 'package:flutter/foundation.dart';

import 'animal_type.dart';
import 'tile_data.dart';

/// Puzzle level definition parsed from `assets/levels/levels.json` (TRD 4.4 & 4.5).
@immutable
class LevelData {
  LevelData({
    this.schemaVersion = 1,
    required this.id,
    this.revision = 1,
    required this.animal,
    required this.rows,
    required this.cols,
    required List<List<TileData>> grid,
    List<List<int>>? easySolution,
    List<List<int>>? starSolution,
    List<List<int>>? solution,
  })  : grid = List.unmodifiable(
          grid.map((row) => List<TileData>.unmodifiable(row)),
        ),
        easySolution = _freezeMatrix(easySolution),
        starSolution = _freezeMatrix(starSolution),
        _legacySolution = _freezeMatrix(solution) {
    if (this.grid.length != rows) {
      throw ArgumentError.value(
        this.grid.length,
        'grid',
        'Expected $rows rows for level $id',
      );
    }
    for (var r = 0; r < rows; r++) {
      if (this.grid[r].length != cols) {
        throw ArgumentError.value(
          this.grid[r].length,
          'grid[$r]',
          'Expected $cols columns in row $r for level $id',
        );
      }
    }
    _validateMatrix(this.easySolution, 'easySolution');
    _validateMatrix(this.starSolution, 'starSolution');
    _validateMatrix(_legacySolution, 'solution');
  }

  static List<List<int>>? _freezeMatrix(List<List<int>>? matrix) {
    if (matrix == null) return null;
    return List.unmodifiable(
      matrix.map((row) => List<int>.unmodifiable(row)),
    );
  }

  void _validateMatrix(List<List<int>>? matrix, String name) {
    if (matrix == null) return;
    if (matrix.length != rows) {
      throw ArgumentError.value(
        matrix.length,
        name,
        'Expected $rows rows in $name for level $id',
      );
    }
    for (var r = 0; r < rows; r++) {
      if (matrix[r].length != cols) {
        throw ArgumentError.value(
          matrix[r].length,
          '$name[$r]',
          'Expected $cols columns in $name row $r for level $id',
        );
      }
    }
  }

  factory LevelData.fromJson(Map<String, dynamic> json) {
    final schemaVersion = (json['schemaVersion'] as int?) ?? 1;
    final id = json['id'] as int;
    final revision = (json['revision'] as int?) ?? 1;
    final animal = AnimalType.fromJson(json['animal'] as String);
    final rows = json['rows'] as int;
    final cols = json['cols'] as int;
    final rawTiles = json['tiles'] as List<dynamic>;

    final grid = rawTiles
        .map(
          (row) => (row as List<dynamic>)
              .map((entry) => TileData.fromJson(entry))
              .toList(),
        )
        .toList();

    List<List<int>>? parseMatrix(dynamic raw) {
      if (raw is! List<dynamic>) return null;
      return raw
          .map(
            (row) => (row as List<dynamic>)
                .map((rot) => ((rot as int) % 4 + 4) % 4)
                .toList(),
          )
          .toList();
    }

    return LevelData(
      schemaVersion: schemaVersion,
      id: id,
      revision: revision,
      animal: animal,
      rows: rows,
      cols: cols,
      grid: grid,
      easySolution: parseMatrix(json['easySolution']),
      starSolution: parseMatrix(json['starSolution']),
      solution: parseMatrix(json['solution']),
    );
  }

  final int schemaVersion;
  final int id;
  final int revision;
  final AnimalType animal;
  final int rows;
  final int cols;
  final List<List<TileData>> grid;
  final List<List<int>>? easySolution;
  final List<List<int>>? starSolution;
  final List<List<int>>? _legacySolution;

  /// Active 3-star solution matrix (prefers v2.0 `starSolution`, falling back
  /// to legacy `solution`).
  List<List<int>>? get solution => starSolution ?? _legacySolution;

  /// Stable fingerprint of the level's layout (schema, revision, animal,
  /// dimensions, tile types, terrain, stars, and locks — ignoring runtime
  /// rotation changes after the initial snapshot).
  String get layoutHash {
    final buf = StringBuffer()
      ..write('v$schemaVersion|r$revision|${animal.name}|${rows}x$cols|');
    for (final row in grid) {
      for (final t in row) {
        buf
          ..write(t.type.index)
          ..write(t.terrain.index)
          ..write(t.hasStar ? 1 : 0)
          ..write(t.locked ? 1 : 0)
          ..write(',');
      }
      buf.write(';');
    }
    // Simple deterministic FNV-1a 32-bit hex digest (platform-independent).
    var hash = 0x811c9dc5;
    for (final unit in buf.toString().codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  bool inBounds(GridPos pos) =>
      pos.row >= 0 && pos.row < rows && pos.col >= 0 && pos.col < cols;

  TileData tileAt(GridPos pos) => grid[pos.row][pos.col];

  GridPos? findFirst(TileType type) {
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        if (grid[r][c].type == type) {
          return GridPos(r, c);
        }
      }
    }
    return null;
  }

  int get totalStars {
    var count = 0;
    for (final row in grid) {
      for (final tile in row) {
        if (tile.hasStar) count++;
      }
    }
    return count;
  }

  List<List<int>> get rotationsMatrix => [
        for (var r = 0; r < rows; r++)
          [for (var c = 0; c < cols; c++) grid[r][c].rotation],
      ];

  LevelData withTileAt(GridPos pos, TileData tile) {
    final nextGrid = [
      for (var r = 0; r < rows; r++)
        [
          for (var c = 0; c < cols; c++)
            (r == pos.row && c == pos.col) ? tile : grid[r][c],
        ],
    ];
    return LevelData(
      schemaVersion: schemaVersion,
      id: id,
      revision: revision,
      animal: animal,
      rows: rows,
      cols: cols,
      grid: nextGrid,
      easySolution: easySolution,
      starSolution: starSolution,
      solution: _legacySolution,
    );
  }

  LevelData rotateTileAt(GridPos pos) {
    final current = tileAt(pos);
    final rotated = current.rotatedClockwise();
    if (identical(rotated, current)) return this;
    return withTileAt(pos, rotated);
  }

  LevelData withRotations(List<List<int>> rotations) {
    if (rotations.length != rows) return this;
    final nextGrid = <List<TileData>>[];
    for (var r = 0; r < rows; r++) {
      if (rotations[r].length != cols) return this;
      nextGrid.add([
        for (var c = 0; c < cols; c++)
          grid[r][c].isRotatable
              ? grid[r][c].copyWith(rotation: rotations[r][c])
              : grid[r][c],
      ]);
    }
    return LevelData(
      schemaVersion: schemaVersion,
      id: id,
      revision: revision,
      animal: animal,
      rows: rows,
      cols: cols,
      grid: nextGrid,
      easySolution: easySolution,
      starSolution: starSolution,
      solution: _legacySolution,
    );
  }

  /// Applies the stored `easySolution` rotations (when present).
  LevelData applyEasySolution() {
    if (easySolution == null) return this;
    return withRotations(easySolution!);
  }

  /// Applies the stored `starSolution` rotations (when present).
  LevelData applyStarSolution() {
    if (starSolution == null) return this;
    return withRotations(starSolution!);
  }

  /// Applies the stored 3-star [solution] rotations to all rotatable tiles.
  LevelData applySolution() {
    final active = solution;
    if (active == null) return this;
    return withRotations(active);
  }

  Map<String, dynamic> toJson() {
    if (schemaVersion >= 2) {
      return {
        'schemaVersion': schemaVersion,
        'id': id,
        'revision': revision,
        'animal': animal.name,
        'rows': rows,
        'cols': cols,
        'tiles': [
          for (final row in grid) [for (final tile in row) tile.toJson()],
        ],
        if (easySolution != null)
          'easySolution': [
            for (final row in easySolution!) [for (final rot in row) rot],
          ],
        if (starSolution != null)
          'starSolution': [
            for (final row in starSolution!) [for (final rot in row) rot],
          ],
      };
    }
    return {
      'schemaVersion': schemaVersion,
      'id': id,
      'revision': revision,
      'animal': animal.name,
      'rows': rows,
      'cols': cols,
      'tiles': [
        for (final row in grid) [for (final tile in row) tile.toToken()],
      ],
      if (_legacySolution != null)
        'solution': [
          for (final row in _legacySolution) [for (final rot in row) rot],
        ],
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LevelData &&
          schemaVersion == other.schemaVersion &&
          id == other.id &&
          revision == other.revision &&
          animal == other.animal &&
          rows == other.rows &&
          cols == other.cols &&
          _gridEquals(grid, other.grid) &&
          _solutionEquals(easySolution, other.easySolution) &&
          _solutionEquals(starSolution, other.starSolution) &&
          _solutionEquals(_legacySolution, other._legacySolution);

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        id,
        revision,
        animal,
        rows,
        cols,
        Object.hashAll(grid.expand((row) => row)),
        easySolution == null
            ? null
            : Object.hashAll(easySolution!.expand((r) => r)),
        starSolution == null
            ? null
            : Object.hashAll(starSolution!.expand((r) => r)),
        _legacySolution == null
            ? null
            : Object.hashAll(_legacySolution.expand((r) => r)),
      );

  static bool _gridEquals(List<List<TileData>> a, List<List<TileData>> b) {
    if (a.length != b.length) return false;
    for (var r = 0; r < a.length; r++) {
      if (!listEquals(a[r], b[r])) return false;
    }
    return true;
  }

  static bool _solutionEquals(List<List<int>>? a, List<List<int>>? b) {
    if (a == null && b == null) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var r = 0; r < a.length; r++) {
      if (!listEquals(a[r], b[r])) return false;
    }
    return true;
  }
}
