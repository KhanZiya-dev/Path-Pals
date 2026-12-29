import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/level_data.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/game/game_screen.dart';
import 'package:path_pals/game/engine/game_controller.dart';
import 'package:path_pals/game/engine/path_finder.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PRD 3.8 hints + user override (hinted tiles rotatable, undo/reset rules)', () {
    LevelData makeDualRouteLevel() {
      // Easy route: (1,2)->(0,2)->(0,1)->(1,1)->(1,0)
      // Star route: (1,2)->(0,2)->(0,3)->(1,3)->(2,3)->(2,2)->(2,1)->(1,1)->(1,0)
      return LevelData.fromJson({
        'schemaVersion': 2,
        'id': 4,
        'revision': 2,
        'animal': 'fish',
        'rows': 3,
        'cols': 4,
        'tiles': [
          [
            {'type': 'empty', 'terrain': 'water', 'rotation': 0, 'star': false, 'locked': false},
            {'type': 'corner', 'terrain': 'water', 'rotation': 1, 'star': false, 'locked': false}, // easy E|S
            {'type': 'corner', 'terrain': 'water', 'rotation': 1, 'star': false, 'locked': false}, // star E|S
            {'type': 'corner', 'terrain': 'water', 'rotation': 2, 'star': true, 'locked': false},  // star S|W
          ],
          [
            {'type': 'goal', 'terrain': 'water', 'rotation': 1, 'star': false, 'locked': false},
            {'type': 'corner', 'terrain': 'water', 'rotation': 2, 'star': false, 'locked': false}, // star S|W
            {'type': 'start', 'terrain': 'water', 'rotation': 3, 'star': false, 'locked': false},
            {'type': 'straight', 'terrain': 'water', 'rotation': 1, 'star': false, 'locked': false}, // wrong (needs 0)
          ],
          [
            {'type': 'empty', 'terrain': 'water', 'rotation': 0, 'star': false, 'locked': false},
            {'type': 'corner', 'terrain': 'water', 'rotation': 3, 'star': true, 'locked': false}, // wrong (needs 0)
            {'type': 'straight', 'terrain': 'water', 'rotation': 0, 'star': false, 'locked': false}, // wrong (needs 1)
            {'type': 'corner', 'terrain': 'water', 'rotation': 2, 'star': true, 'locked': false}, // wrong (needs 3)
          ],
        ],
        'easySolution': [
          [0, 1, 2, 2],
          [1, 3, 3, 1],
          [0, 3, 0, 2],
        ],
        'starSolution': [
          [0, 1, 1, 2],
          [1, 2, 3, 0],
          [0, 0, 1, 3],
        ],
      });
    }

    test('freeHintsForLevel is 2 for L1-L10 and 3 for L11-L60; hintsUsed persists and clears only on reset', () async {
      expect(AppStrings.freeHintsForLevel(1), 2);
      expect(AppStrings.freeHintsForLevel(10), 2);
      expect(AppStrings.freeHintsForLevel(11), 3);
      expect(AppStrings.freeHintsForLevel(60), 3);

      final storage = await StorageService.create();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          initialProgressProvider.overrideWithValue(Progress(coins: 200)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(progressProvider.notifier);
      expect(await notifier.recordHintUsed(levelId: 11, coinCost: 0), isTrue);
      expect(await notifier.recordHintUsed(levelId: 11, coinCost: 0), isTrue);
      expect(container.read(progressProvider).freeHintsLeftForLevel(11), 1);

      // Reload persists hintsUsed immediately.
      final reloaded = await ProgressRepository(storage).loadProgress();
      expect(reloaded.hintsUsedForLevel(11), 2);
      expect(reloaded.freeHintsLeftForLevel(11), 1);

      // Reset clears hintsUsed.
      await notifier.resetProgress();
      expect(container.read(progressProvider).hintsUsedForLevel(11), 0);
    });

    test('findHint prefers starSolution when more tiles match it, else easySolution; solved returns null', () {
      final level = makeDualRouteLevel();
      // More tiles match star route (0,2), (0,3), (1,1) = 3 vs easy route (0,1) = 1.
      final hint = PathFinder.findHint(level);
      expect(hint, isNotNull);
      expect(hint!.position, const GridPos(1, 3));
      expect(hint.targetRotation, 0);

      // When already solved, findHint returns null (no-op never charged).
      expect(PathFinder.findHint(level.applyStarSolution()), isNull);
    });

    test('hinted tile stays rotatable, Undo never goes past hint, Reset restores starting rotations', () {
      final level = LevelData(
        id: 5,
        animal: AnimalType.monkey,
        rows: 1,
        cols: 4,
        grid: const [
          [
            TileData(type: TileType.start, rotation: 0),
            TileData(type: TileType.straight, rotation: 0), // needs 1
            TileData(type: TileType.straight, rotation: 0), // needs 1
            TileData(type: TileType.goal, rotation: 3),
          ],
        ],
        easySolution: const [
          [0, 1, 1, 3],
        ],
        starSolution: const [
          [0, 1, 1, 3],
        ],
      );

      final controller = GameController(level);
      // Pre-hint tap on (0,2).
      controller.tapTile(const GridPos(0, 2));
      expect(controller.state.canUndo, isTrue);

      // Apply hint -> fixes (0,1) to rot 1, clears undo stack.
      final hint = controller.requestHint();
      expect(hint?.position, const GridPos(0, 1));
      expect(controller.state.currentLevel.tileAt(const GridPos(0, 1)).rotation, 1);
      expect(controller.state.canUndo, isFalse);
      expect(controller.undoLastRotation(), isFalse);

      // Hinted tile is NOT locked: player can rotate (0,1) away!
      expect(controller.tapTile(const GridPos(0, 1)), isTrue);
      expect(controller.state.currentLevel.tileAt(const GridPos(0, 1)).rotation, 2);

      // Undo reverts ONLY the post-hint tap back to hinted rotation (1), then stops.
      expect(controller.undoLastRotation(), isTrue);
      expect(controller.state.currentLevel.tileAt(const GridPos(0, 1)).rotation, 1);
      expect(controller.state.canUndo, isFalse);

      // Rotate hinted tile again, then Reset -> restores ALL tiles (including hinted tile) to start (0).
      controller.tapTile(const GridPos(0, 1));
      controller.resetGrid();
      expect(controller.state.currentLevel.tileAt(const GridPos(0, 1)).rotation, 0);
      expect(controller.state.currentLevel.tileAt(const GridPos(0, 2)).rotation, 0);
      expect(controller.hintedRotations, isEmpty);
    });

    test('LevelInProgress serializes and restores hintedRotations', () {
      const saved = LevelInProgress(
        levelId: 4,
        layoutHash: 'abcd1234',
        rotations: [
          [0, 1, 2],
        ],
        hintedRotations: {'0,1': 3},
      );
      final roundTrip = LevelInProgress.fromJson(saved.toJson());
      expect(roundTrip.parsedHintedRotations, {const GridPos(0, 1): 3});
    });

    testWidgets('Insufficient coins for paid hint shows "You need X more coins"', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(
              Progress(coins: 40, hintsUsed: const {1: 2}),
            ),
          ],
          child: const MaterialApp(
            home: GameScreen(levelId: 1),
          ),
        ),
      );
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (find.text('Level 1').evaluate().isNotEmpty) break;
      }

      await tester.tap(find.byTooltip(AppStrings.hintTooltip));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('You need 110 more coins'), findsOneWidget);
      expect(find.text(AppStrings.goBackLabel), findsOneWidget);
    });
  });
}
