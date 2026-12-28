import 'package:flutter_test/flutter_test.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/level_data.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/game/engine/game_controller.dart';
import 'package:path_pals/game/engine/path_finder.dart';

void main() {
  group('DirectionMask & TileData rotation', () {
    test('clockwise rotation cycles N -> E -> S -> W -> N', () {
      expect(
        DirectionMask.rotateClockwise(DirectionMask.north, 1),
        DirectionMask.east,
      );
      expect(
        DirectionMask.rotateClockwise(DirectionMask.north, 2),
        DirectionMask.south,
      );
      expect(
        DirectionMask.rotateClockwise(DirectionMask.north, 3),
        DirectionMask.west,
      );
      expect(
        DirectionMask.rotateClockwise(DirectionMask.north, 4),
        DirectionMask.north,
      );
    });

    test('tile openings rotate correctly for straight, corner, T, and cross', () {
      const straight = TileData(type: TileType.straight);
      expect(straight.openings, DirectionMask.north | DirectionMask.south);
      expect(
        straight.rotatedClockwise().openings,
        DirectionMask.east | DirectionMask.west,
      );

      const corner = TileData(type: TileType.corner);
      expect(corner.openings, DirectionMask.north | DirectionMask.east);
      expect(
        corner.rotatedClockwise().openings,
        DirectionMask.east | DirectionMask.south,
      );
      expect(
        corner.rotatedClockwise().rotatedClockwise().openings,
        DirectionMask.south | DirectionMask.west,
      );

      const tJunction = TileData(type: TileType.tJunction);
      expect(
        tJunction.openings,
        DirectionMask.north | DirectionMask.east | DirectionMask.south,
      );
      expect(
        tJunction.rotatedClockwise().openings,
        DirectionMask.east | DirectionMask.south | DirectionMask.west,
      );

      const cross = TileData(type: TileType.cross);
      expect(cross.openings, DirectionMask.all);
      expect(cross.rotatedClockwise().openings, DirectionMask.all);
    });

    test('locked and fixed tiles do not rotate', () {
      final lockedStraight = TileData.fromToken('straight:1!');
      expect(lockedStraight.isRotatable, isFalse);
      expect(lockedStraight.rotatedClockwise(), lockedStraight);

      for (final token in ['empty:0', 'rock:0', 'lion:0', 'start:0', 'goal:0']) {
        final fixed = TileData.fromToken(token);
        expect(fixed.isRotatable, isFalse);
        expect(fixed.rotatedClockwise(), fixed);
      }
    });

    test('parses and serializes level JSON tokens including stars, locks, and water', () {
      final starCorner = TileData.fromToken('corner:2*');
      expect(starCorner.type, TileType.corner);
      expect(starCorner.rotation, 2);
      expect(starCorner.hasStar, isTrue);
      expect(starCorner.locked, isFalse);
      expect(starCorner.isWater, isFalse);
      expect(starCorner.toToken(), 'corner:2*');

      final lockedWaterCorner = TileData.fromToken('water_corner:1*!');
      expect(lockedWaterCorner.type, TileType.corner);
      expect(lockedWaterCorner.rotation, 1);
      expect(lockedWaterCorner.hasStar, isTrue);
      expect(lockedWaterCorner.locked, isTrue);
      expect(lockedWaterCorner.isWater, isTrue);
      expect(lockedWaterCorner.toToken(), 'water_corner:1*!');
    });
  });

  group('LevelData JSON parsing', () {
    test('parses TRD 4.5 level schema accurately', () {
      final level = LevelData.fromJson({
        'id': 1,
        'animal': 'monkey',
        'rows': 3,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1', 'corner:0'],
          ['empty:0', 'corner:2*', 'straight:0'],
          ['empty:0', 'empty:0', 'goal:0'],
        ],
      });

      expect(level.id, 1);
      expect(level.animal, AnimalType.monkey);
      expect(level.rows, 3);
      expect(level.cols, 3);
      expect(level.findFirst(TileType.start), const GridPos(0, 0));
      expect(level.findFirst(TileType.goal), const GridPos(2, 2));
      expect(level.totalStars, 1);
      expect(level.tileAt(const GridPos(1, 1)).hasStar, isTrue);
    });
  });

  group('PathFinder walk & animal rules', () {
    test('Monkey succeeds on valid land route and earns 3 stars + 25 coins', () {
      final level = LevelData.fromJson({
        'id': 1,
        'animal': 'monkey',
        'rows': 3,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1*', 'corner:2'],
          ['empty:0', 'empty:0', 'straight:0*'],
          ['empty:0', 'empty:0', 'goal:0*'],
        ],
      });

      final result = PathFinder.walk(level);
      expect(result.outcome, WalkOutcome.success);
      expect(result.failReason, FailReason.none);
      expect(result.path, const [
        GridPos(0, 0),
        GridPos(0, 1),
        GridPos(0, 2),
        GridPos(1, 2),
        GridPos(2, 2),
      ]);
      expect(result.starsEarned, 3);
      expect(result.coinsEarned, 25);
    });

    test('milestone level 10 grants +20 bonus coins on completion', () {
      final level = LevelData.fromJson({
        'id': 10,
        'animal': 'fish',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'water:1*', 'goal:3'],
        ],
      });
      final walk = PathFinder.walk(level);
      expect(walk.outcome, WalkOutcome.success);
      expect(walk.starsEarned, 1);
      expect(walk.bonusCoins, 20);
      expect(walk.coinsEarned, 25);
    });

    test('Monkey is blocked when stepping onto water', () {
      final level = LevelData.fromJson({
        'id': 2,
        'animal': 'monkey',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'water:1', 'goal:3'],
        ],
      });

      final result = PathFinder.walk(level);
      expect(result.outcome, WalkOutcome.blocked);
      expect(result.failReason, FailReason.wrongTerrain);
      expect(result.failAt, const GridPos(0, 1));
      expect(result.starsEarned, 0);
      expect(result.coinsEarned, 0);
    });

    test('Fish walks only on water tiles and fails on land tiles', () {
      final validFish = LevelData.fromJson({
        'id': 6,
        'animal': 'fish',
        'rows': 2,
        'cols': 3,
        'tiles': [
          ['start:0', 'water:1*', 'water_corner:2'],
          ['empty:0', 'empty:0', 'goal:0*'],
        ],
      });

      final successWalk = PathFinder.walk(validFish);
      expect(successWalk.outcome, WalkOutcome.success);
      expect(successWalk.starsEarned, 2);
      expect(successWalk.coinsEarned, 10);

      final invalidFish = LevelData.fromJson({
        'id': 7,
        'animal': 'fish',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1', 'goal:3'],
        ],
      });

      final failWalk = PathFinder.walk(invalidFish);
      expect(failWalk.outcome, WalkOutcome.blocked);
      expect(failWalk.failReason, FailReason.wrongTerrain);
      expect(failWalk.failAt, const GridPos(0, 1));
    });

    test('Tortoise walks across both land and water tiles', () {
      final level = LevelData.fromJson({
        'id': 11,
        'animal': 'tortoise',
        'rows': 2,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1*', 'water_corner:2*'],
          ['empty:0', 'empty:0', 'goal:0*'],
        ],
      });

      final result = PathFinder.walk(level);
      expect(result.outcome, WalkOutcome.success);
      expect(result.starsEarned, 3);
      expect(result.coinsEarned, 25);
    });

    test('milestone level 10 grants +20 bonus coins on completion', () {
      final level = LevelData.fromJson({
        'id': 10,
        'animal': 'fish',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'water:1*', 'goal:3'],
        ],
      });
      final walk = PathFinder.walk(level);
      expect(walk.outcome, WalkOutcome.success);
      expect(walk.starsEarned, 1);
      expect(walk.bonusCoins, 20);
      expect(walk.coinsEarned, 25);
    });

    test('reports broken, rock-blocked, and lion-hazard failures accurately', () {
      final brokenLevel = LevelData.fromJson({
        'id': 1,
        'animal': 'monkey',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:0', 'goal:3'],
        ],
      });
      final broken = PathFinder.walk(brokenLevel);
      expect(broken.outcome, WalkOutcome.broken);
      expect(broken.failReason, FailReason.missingConnection);
      expect(broken.failAt, const GridPos(0, 0));

      final rockLevel = LevelData.fromJson({
        'id': 5,
        'animal': 'monkey',
        'rows': 2,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1', 'rock:0'],
          ['empty:0', 'empty:0', 'goal:0'],
        ],
      });
      final rock = PathFinder.walk(rockLevel);
      expect(rock.outcome, WalkOutcome.blocked);
      expect(rock.failReason, FailReason.rock);
      expect(rock.failAt, const GridPos(0, 2));

      final lionLevel = LevelData.fromJson({
        'id': 12,
        'animal': 'tortoise',
        'rows': 2,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:1', 'lion:0'],
          ['empty:0', 'empty:0', 'goal:0'],
        ],
      });
      final lion = PathFinder.walk(lionLevel);
      expect(lion.outcome, WalkOutcome.hazard);
      expect(lion.failReason, FailReason.lion);
      expect(lion.failAt, const GridPos(0, 2));
    });

    test('multi-route puzzle picks path collecting most stars and handles large cross grids', () {
      // Route A (short): (0,0)->(0,1)->(1,1)*->(2,1)->(2,2) earns 1 star.
      // Route B (detour): (0,0)->(0,1)->(0,2)*->(1,2)*->(1,1)*->(2,1)->(2,2) earns 3 stars.
      final multiRoute3Star = LevelData.fromJson({
        'id': 9,
        'animal': 'fish',
        'rows': 3,
        'cols': 3,
        'tiles': [
          ['start:0', 'water_tJunction:1', 'water_corner:2*'],
          ['empty:0', 'water_tJunction:0*', 'water_corner:3*'],
          ['empty:0', 'water_corner:0', 'goal:3'],
        ],
      });
      final walk = PathFinder.walk(multiRoute3Star);
      expect(walk.outcome, WalkOutcome.success);
      expect(walk.starsEarned, 3);

      // 5x5 grid full of crosses should finish rapidly without timing out.
      final allCrosses = LevelData.fromJson({
        'id': 99,
        'animal': 'monkey',
        'rows': 5,
        'cols': 5,
        'tiles': [
          ['start:0', 'cross:0', 'cross:0', 'cross:0', 'cross:0'],
          ['cross:0', 'cross:0', 'cross:0', 'cross:0', 'cross:0'],
          ['cross:0', 'cross:0', 'cross:0', 'cross:0', 'cross:0'],
          ['cross:0', 'cross:0', 'cross:0', 'cross:0', 'cross:0'],
          ['cross:0', 'cross:0', 'cross:0', 'cross:0', 'goal:0'],
        ],
      });
      expect(PathFinder.walk(allCrosses).outcome, WalkOutcome.success);
    });
  });

  group('Star & coin formulas', () {
    test('follows minimum 1 star and 3-star +10 coin bonus', () {
      expect(PathFinder.computeStars(completed: false, collectedOnPath: 3), 0);
      expect(PathFinder.computeStars(completed: true, collectedOnPath: 0), 1);
      expect(PathFinder.computeStars(completed: true, collectedOnPath: 2), 2);
      expect(PathFinder.computeStars(completed: true, collectedOnPath: 5), 3);

      expect(PathFinder.computeCoins(0), 0);
      expect(PathFinder.computeCoins(1), 5);
      expect(PathFinder.computeCoins(2), 10);
      expect(PathFinder.computeCoins(3), 25);
    });
  });

  group('Solver & Hint engine', () {
    test('solves scrambled 5x5 tortoise maze with 3 stars and detects unsolvable level', () {
      final scrambled = LevelData.fromJson({
        'id': 15,
        'animal': 'tortoise',
        'rows': 5,
        'cols': 5,
        'tiles': [
          ['start:0', 'straight:0', 'corner:0*', 'rock:0', 'empty:0'],
          ['empty:0', 'lion:0', 'water:1', 'empty:0', 'empty:0'],
          ['empty:0', 'empty:0', 'water_corner:2*', 'straight:1!', 'corner:1'],
          ['empty:0', 'empty:0', 'empty:0', 'lion:0', 'straight:1*'],
          ['empty:0', 'empty:0', 'empty:0', 'empty:0', 'goal:0'],
        ],
      });

      final solveResult = PathFinder.solveLevel(scrambled);
      expect(solveResult.solvable, isTrue);
      expect(solveResult.maxStarsAchievable, 3);
      expect(PathFinder.walk(solveResult.bestSolution!).starsEarned, 3);

      // Locking a rock in the only bottleneck makes it unsolvable.
      final blocked = scrambled.withTileAt(
        const GridPos(0, 1),
        TileData.fromToken('rock:0'),
      );
      expect(PathFinder.solveLevel(blocked).solvable, isFalse);
    });

    test('applying repeated hints solves a scrambled level', () {
      var level = LevelData.fromJson({
        'id': 3,
        'animal': 'monkey',
        'rows': 3,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:0', 'corner:1'],
          ['empty:0', 'empty:0', 'straight:1!'],
          ['empty:0', 'empty:0', 'goal:0'],
        ],
      });
      // Replace locked straight:1! with rotatable straight:1 so level is solvable.
      level = level.withTileAt(
        const GridPos(1, 2),
        TileData.fromToken('straight:1'),
      );

      for (var step = 0; step < 12 && !PathFinder.walk(level).isSuccess; step++) {
        final hint = PathFinder.findHint(level);
        expect(hint, isNotNull);
        level = level.rotateTileAt(hint!.position);
      }

      expect(PathFinder.walk(level).isSuccess, isTrue);
    });
  });

  group('GameController & Progress', () {
    test('handles tile taps, walk stop/finish, hint pulse after 3 fails, and reset', () {
      final level = LevelData.fromJson({
        'id': 3,
        'animal': 'monkey',
        'rows': 1,
        'cols': 3,
        'tiles': [
          ['start:0', 'straight:0', 'goal:3'],
        ],
      });

      final controller = GameController(level);
      expect(controller.state.shouldPulseHint, isFalse);

      // Tapping locked start returns false.
      expect(controller.tapTile(const GridPos(0, 0)), isFalse);

      // Stop walk cancels without counting a failed attempt.
      controller.startWalk();
      expect(controller.state.isWalking, isTrue);
      controller.stopWalk();
      expect(controller.state.isWalking, isFalse);
      expect(controller.state.failedAttempts, 0);

      // 2 failed walks activate hint pulse (UX 6.5).
      for (var i = 0; i < 2; i++) {
        final walk = controller.startWalk();
        expect(walk.isSuccess, isFalse);
        controller.finishWalk();
      }
      expect(controller.state.failedAttempts, 2);
      expect(controller.state.shouldPulseHint, isTrue);

      // 3 hints unlock Show solution (F11 & UX 6.5).
      for (var i = 0; i < 3; i++) {
        final hint = controller.requestHint();
        expect(hint?.position, const GridPos(0, 1));
      }
      expect(controller.state.hintsUsed, 3);
      expect(controller.state.canShowSolution, isTrue);
      expect(controller.state.hintedTile?.position, const GridPos(0, 1));

      // Tap rotates (0, 1) to E|W and clears hint; Undo restores it (F15).
      expect(controller.tapTile(const GridPos(0, 1)), isTrue);
      expect(controller.state.hintedTile, isNull);
      expect(controller.state.canUndo, isTrue);
      expect(controller.undoLastRotation(), isTrue);
      expect(controller.state.currentLevel, level);

      // Apply solution solves it cleanly.
      expect(controller.applySolution(), isTrue);
      expect(controller.startWalk().isSuccess, isTrue);
      controller.finishWalk();
      expect(controller.state.isCompleted, isTrue);

      controller.resetGrid();
      expect(controller.state.currentLevel, level);
      expect(controller.state.isCompleted, isFalse);
    });

    test('Progress resetProgressOnly preserves audio settings', () {
      final progress = Progress(
        highestUnlocked: 8,
        starsPerLevel: const {1: 3, 2: 2},
        coins: 95,
        soundOn: false,
        musicOn: true,
      );

      final reset = progress.resetProgressOnly();
      expect(reset.highestUnlocked, 1);
      expect(reset.starsPerLevel, isEmpty);
      expect(reset.coins, AppStrings.defaultCoins);
      expect(reset.soundOn, isFalse);
      expect(reset.musicOn, isTrue);
    });
  });
}
