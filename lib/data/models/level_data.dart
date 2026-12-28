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
    List<List<int>>? solution,
  })  : grid = List.unmodifiable(
          grid.map((row) => List<TileData>.unmodifiable(row)),
        ),
        solution = solution == null
            ? null
            : List.unmodifiable(
                solution.map((row) => List<int>.unmodifiable(row)),
              ) {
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
    if (this.solution != null) {
      if (this.solution!.length != rows) {
        throw ArgumentError.value(
          this.solution!.length,
          'solution',
          'Expected $rows rows in solution for level $id',
        );
      }
      for (var r = 0; r < rows; r++) {
        if (this.solution![r].length != cols) {
          throw ArgumentError.value(
            this.solution![r].length,
            'solution[$r]',
            'Expected $cols columns in solution row $r for level $id',
          );
        }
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
              .map((token) => TileData.fromToken(token as String))
              .toList(),
        )
        .toList();

    List<List<int>>? solution;
    final rawSolution = json['solution'];
    if (rawSolution is List<dynamic>) {
      solution = rawSolution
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
      solution: solution,
    );
  }

  final int schemaVersion;
  final int id;
  final int revision;
  final AnimalType animal;
  final int rows;
  final int cols;
  final List<List<TileData>> grid;
  final List<List<int>>? solution;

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
      solution: solution,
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
      solution: solution,
    );
  }

  /// Applies the stored 3-star [solution] rotations to all rotatable tiles.
  LevelData applySolution() {
    if (solution == null) return this;
    return withRotations(solution!);
  }

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'id': id,
        'revision': revision,
        'animal': animal.name,
        'rows': rows,
        'cols': cols,
        'tiles': [
          for (final row in grid) [for (final tile in row) tile.toToken()],
        ],
        if (solution != null)
          'solution': [
            for (final row in solution!) [for (final rot in row) rot],
          ],
      };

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
          _solutionEquals(solution, other.solution);

  @override
  int get hashCode => Object.hash(
        schemaVersion,
        id,
        revision,
        animal,
        rows,
        cols,
        Object.hashAll(grid.expand((row) => row)),
        solution == null ? null : Object.hashAll(solution!.expand((r) => r)),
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
