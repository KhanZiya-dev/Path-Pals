import 'package:flutter/foundation.dart';

/// 4-bit directional opening mask (TRD 4.6).
abstract final class DirectionMask {
  static const int none = 0;
  static const int north = 1;
  static const int east = 2;
  static const int south = 4;
  static const int west = 8;
  static const int all = north | east | south | west;

  static const List<int> cardinalDirections = [north, east, south, west];

  static int rotateClockwise(int mask, int steps) {
    final normalized = ((steps % 4) + 4) % 4;
    var result = mask & all;
    for (var i = 0; i < normalized; i++) {
      result = ((result << 1) | (result >> 3)) & all;
    }
    return result;
  }

  static int opposite(int direction) => switch (direction) {
        north => south,
        east => west,
        south => north,
        west => east,
        _ => none,
      };

  static (int dr, int dc) delta(int direction) => switch (direction) {
        north => (-1, 0),
        east => (0, 1),
        south => (1, 0),
        west => (0, -1),
        _ => (0, 0),
      };
}

/// Grid coordinate (`row`, `col`).
@immutable
class GridPos {
  const GridPos(this.row, this.col);

  final int row;
  final int col;

  GridPos move(int direction) {
    final (dr, dc) = DirectionMask.delta(direction);
    return GridPos(row + dr, col + dc);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GridPos && row == other.row && col == other.col;

  @override
  int get hashCode => Object.hash(row, col);

  @override
  String toString() => 'GridPos($row, $col)';
}

/// Surface terrain for path tiles (TRD 4.4 v2.0).
enum Terrain {
  land,
  water,
}

/// Tile types defined in TRD 4.4 (v2.0 — straight and corner path tiles only).
enum TileType {
  straight,
  corner,
  empty,
  water,
  rock,
  lion,
  start,
  goal,
}

/// Immutable state for a single grid cell (TRD 4.4 & 4.5).
@immutable
class TileData {
  const TileData({
    required this.type,
    int rotation = 0,
    this.locked = false,
    this.hasStar = false,
    Terrain? terrain,
    bool? isWater,
  })  : rotation = ((rotation % 4) + 4) % 4,
        terrain = terrain ??
            ((isWater ?? (type == TileType.water))
                ? Terrain.water
                : Terrain.land);

  /// Parses either a v2.0 JSON object (`{type, terrain, rotation, star, locked}`)
  /// or a legacy v1.1 compact string token (e.g. `"corner:2*"`).
  factory TileData.fromJson(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final rawType = (raw['type'] as String).trim();
      final type = _parseTileType(rawType, raw.toString());
      final rawTerrain = (raw['terrain'] as String?)?.trim().toLowerCase();
      final terrain = (rawTerrain == 'water' || type == TileType.water)
          ? Terrain.water
          : Terrain.land;
      final rotation = ((raw['rotation'] as int?) ?? 0) % 4;
      final hasStar = (raw['star'] as bool?) ?? false;
      final locked = (raw['locked'] as bool?) ?? false;
      return TileData(
        type: type,
        terrain: terrain,
        rotation: rotation,
        hasStar: hasStar,
        locked: locked,
      );
    }
    if (raw is String) {
      return TileData.fromToken(raw);
    }
    throw FormatException('Unsupported tile JSON entry: $raw');
  }

  /// Parses compact level notation such as `"corner:2*"` or `"water_corner:1*!"`.
  factory TileData.fromToken(String raw) {
    var token = raw.trim();
    if (token.isEmpty) {
      throw const FormatException('Empty tile token');
    }

    final hasStar = token.contains('*');
    final isLocked = token.contains('!');
    token = token.replaceAll('*', '').replaceAll('!', '');

    final parts = token.split(':');
    if (parts.length > 2) {
      throw FormatException('Invalid tile token: "$raw"');
    }

    var typeName = parts[0].trim();
    var isWater = false;
    if (typeName.startsWith('water_')) {
      isWater = true;
      typeName = typeName.substring('water_'.length);
    }

    final type = _parseTileType(typeName, raw);
    if (type == TileType.water) {
      isWater = true;
    }

    final rotation = parts.length == 2 ? int.parse(parts[1].trim()) : 0;
    return TileData(
      type: type,
      rotation: ((rotation % 4) + 4) % 4,
      locked: isLocked,
      hasStar: hasStar,
      terrain: isWater ? Terrain.water : Terrain.land,
    );
  }

  final TileType type;
  final Terrain terrain;
  final int rotation;
  final bool locked;
  final bool hasStar;

  bool get isWater => terrain == Terrain.water;

  /// Base directional openings before rotation (Game Design 3.2 & TRD 4.6).
  /// `start:0` opens East and `goal:0` opens North to match TRD 4.5.
  int get baseOpenings => switch (type) {
        TileType.straight => DirectionMask.north | DirectionMask.south,
        TileType.water => DirectionMask.north | DirectionMask.south,
        TileType.corner => DirectionMask.north | DirectionMask.east,
        TileType.start => DirectionMask.east,
        TileType.goal => DirectionMask.north,
        TileType.empty || TileType.rock || TileType.lion => DirectionMask.none,
      };

  /// Bitmask of open sides after applying clockwise [rotation].
  int get openings => DirectionMask.rotateClockwise(baseOpenings, rotation);

  /// Whether the player can rotate this tile by tapping.
  bool get isRotatable =>
      !locked &&
      type != TileType.empty &&
      type != TileType.rock &&
      type != TileType.lion &&
      type != TileType.start &&
      type != TileType.goal;

  /// Number of distinct rotational states relevant to solving.
  int get distinctRotationCount {
    if (!isRotatable) return 1;
    return switch (type) {
      TileType.straight || TileType.water => 2,
      TileType.corner => 4,
      TileType.empty ||
      TileType.rock ||
      TileType.lion ||
      TileType.start ||
      TileType.goal =>
        1,
    };
  }

  TileData rotatedClockwise() {
    if (!isRotatable) return this;
    return copyWith(rotation: (rotation + 1) % 4);
  }

  TileData copyWith({
    TileType? type,
    int? rotation,
    bool? locked,
    bool? hasStar,
    Terrain? terrain,
    bool? isWater,
  }) {
    final nextType = type ?? this.type;
    final Terrain nextTerrain;
    if (terrain != null) {
      nextTerrain = terrain;
    } else if (isWater != null) {
      nextTerrain = isWater ? Terrain.water : Terrain.land;
    } else if (nextType == TileType.water) {
      nextTerrain = Terrain.water;
    } else {
      nextTerrain = this.terrain;
    }
    return TileData(
      type: nextType,
      rotation: ((rotation ?? this.rotation) % 4 + 4) % 4,
      locked: locked ?? this.locked,
      hasStar: hasStar ?? this.hasStar,
      terrain: nextTerrain,
    );
  }

  /// Emits TRD 4.5 v2.0 object JSON.
  Map<String, dynamic> toJson() => {
        'type': type.name,
        'terrain': terrain.name,
        'rotation': rotation,
        'star': hasStar,
        'locked': locked,
      };

  String toToken() {
    final prefix = (isWater && type != TileType.water) ? 'water_' : '';
    final starSuffix = hasStar ? '*' : '';
    final lockSuffix = locked ? '!' : '';
    return '$prefix${type.name}:$rotation$starSuffix$lockSuffix';
  }

  static TileType _parseTileType(String rawName, String fullToken) {
    final normalized = rawName.toLowerCase();
    return switch (normalized) {
      'straight' => TileType.straight,
      'corner' => TileType.corner,
      'empty' => TileType.empty,
      'water' => TileType.water,
      'rock' => TileType.rock,
      'lion' => TileType.lion,
      'start' => TileType.start,
      'goal' => TileType.goal,
      _ => throw FormatException('Unknown tile type "$rawName" in "$fullToken"'),
    };
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TileData &&
          type == other.type &&
          rotation == other.rotation &&
          locked == other.locked &&
          hasStar == other.hasStar &&
          terrain == other.terrain;

  @override
  int get hashCode =>
      Object.hash(type, rotation, locked, hasStar, terrain);
}
