import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_pals/core/widgets/svg_assets.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/level_data.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/game/engine/game_controller.dart';

/// Parses the drawn road stroke `<path d="...">` inside a 10x10 tile SVG
/// and returns its directional openings bitmask (N, E, S, W at edges y=0, x=10, y=10, x=0).
int parseTileSvgOpenings(String svgContent) {
  final pathMatches = RegExp(
    r'<path[^>]*d="([^"]+)"[^>]*stroke-width="3\.4"',
  ).allMatches(svgContent);
  var mask = DirectionMask.none;
  for (final match in pathMatches) {
    final d = match.group(1)!;
    // Check edge coordinates on the 10x10 tile canvas.
    if (RegExp(r'M5\s+0').hasMatch(d)) {
      mask |= DirectionMask.north;
    }
    if (RegExp(r'V10').hasMatch(d)) {
      mask |= DirectionMask.south;
    }
    if (RegExp(r'H10|10\s+5\b').hasMatch(d)) {
      mask |= DirectionMask.east;
    }
    if (RegExp(r'M0\s+5').hasMatch(d)) {
      mask |= DirectionMask.west;
    }
  }
  return mask;
}

void main() {
  group('Tile SVGs match TileData.baseOpenings at rotation 0', () {
    final cases = <(String path, TileData tile)>[
      (SvgAssets.tileStraight, const TileData(type: TileType.straight)),
      (SvgAssets.tileCorner, const TileData(type: TileType.corner)),
      (SvgAssets.tileTJunction, const TileData(type: TileType.tJunction)),
      (SvgAssets.tileCross, const TileData(type: TileType.cross)),
      (SvgAssets.tileEmpty, const TileData(type: TileType.empty)),
      (SvgAssets.tileRock, const TileData(type: TileType.rock)),
      (
        SvgAssets.tileWaterStraight,
        const TileData(type: TileType.straight, isWater: true),
      ),
      (
        SvgAssets.tileWaterCorner,
        const TileData(type: TileType.corner, isWater: true),
      ),
      (
        SvgAssets.tileWaterTJunction,
        const TileData(type: TileType.tJunction, isWater: true),
      ),
      (
        SvgAssets.tileWaterCross,
        const TileData(type: TileType.cross, isWater: true),
      ),
    ];

    for (final (path, tile) in cases) {
      test('$path matches ${tile.type.name} (water=${tile.isWater})', () {
        final content = File(path).readAsStringSync();
        expect(parseTileSvgOpenings(content), tile.baseOpenings);
      });
    }
  });

  group('GameController per-tile rotation direction rules', () {
    LevelData makeCornerLevel({int startRotation = 0}) {
      return LevelData(
        id: 1,
        animal: AnimalType.monkey,
        rows: 1,
        cols: 3,
        grid: [
          [
            const TileData(type: TileType.start, rotation: 0),
            TileData(type: TileType.corner, rotation: startRotation),
            const TileData(type: TileType.goal, rotation: 3),
          ],
        ],
      );
    }

    test('tap always goes +90 forward (including 270 -> 0), Undo goes -90 back (including 0 -> 270)', () {
      final controller = GameController(makeCornerLevel(startRotation: 3));
      const pos = GridPos(0, 1);
      final tileN = controller.tileNotifierAt(pos);

      expect(tileN.value.turns, 0.75); // 270 deg

      // Tap from 270 deg -> forward to 360 deg (1.0), NOT back to 0.0!
      controller.tapTile(pos);
      expect(tileN.value.tile.rotation, 0);
      expect(tileN.value.turns, 1.0);

      // Undo from 0 deg -> backward to 270 deg (0.75), NOT +270 deg!
      controller.undoLastRotation();
      expect(tileN.value.tile.rotation, 3);
      expect(tileN.value.turns, 0.75);
    });

    test('Reset takes shortest angular path (never spins 270 degrees)', () {
      final controller = GameController(makeCornerLevel(startRotation: 0));
      const pos = GridPos(0, 1);
      final tileN = controller.tileNotifierAt(pos);

      // Tap 3 times: 0 -> 1 -> 2 -> 3 (turns: 0 -> 0.25 -> 0.5 -> 0.75)
      controller.tapTile(pos);
      controller.tapTile(pos);
      controller.tapTile(pos);
      expect(tileN.value.tile.rotation, 3);
      expect(tileN.value.turns, 0.75);

      // Reset from rotation 3 -> 0 must go +0.25 (to 1.0), NOT -0.75 (270 deg spin)!
      controller.resetGrid();
      expect(tileN.value.tile.rotation, 0);
      expect(tileN.value.turns, 1.0);
    });

    test('shortestTurnDelta never returns +/-0.75', () {
      for (var from = 0; from < 4; from++) {
        for (var to = 0; to < 4; to++) {
          final delta = GameController.shortestTurnDelta(from, to);
          expect(delta.abs(), lessThanOrEqualTo(0.5));
        }
      }
    });

    test('tapping one tile only updates that tile notifier', () {
      final controller = GameController(makeCornerLevel(startRotation: 0));
      var tappedUpdates = 0;
      var otherUpdates = 0;
      controller.tileNotifierAt(const GridPos(0, 1)).addListener(() {
        tappedUpdates++;
      });
      controller.tileNotifierAt(const GridPos(0, 0)).addListener(() {
        otherUpdates++;
      });

      controller.tapTile(const GridPos(0, 1));
      expect(tappedUpdates, 1);
      expect(otherUpdates, 0);
    });
  });
}
