import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/widgets/cartoon_animal.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/features/game/game_screen.dart';
import 'package:path_pals/features/game/widgets/try_again_dialog.dart';
import 'package:path_pals/game/widgets/cartoon_props.dart';
import 'package:path_pals/game/widgets/tile_widget.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpUntilLevelLoaded(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
        return;
      }
    }
  }

  testWidgets('Level 1 renders on 360x640 at 1.3x scale and clears tutorial hand on first tap', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const GameScreen(levelId: 1),
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);

    expect(find.text('Level 1'), findsOneWidget);
    expect(find.text(AppStrings.goButton), findsOneWidget);
    expect(find.byKey(const ValueKey('tutorial_pointer')), findsOneWidget);

    // Tap (0,1) -> tutorial pointer clears, Undo reverts rotation cleanly (F15).
    final tileFinder = find.byKey(const ValueKey('tile_1_0_1'));
    final beforeRot = tester.widget<TileWidget>(tileFinder).tile.rotation;
    await tester.tap(tileFinder);
    await tester.pump(const Duration(milliseconds: 220));
    expect(find.byKey(const ValueKey('tutorial_pointer')), findsNothing);
    expect(tester.widget<TileWidget>(tileFinder).tile.rotation, (beforeRot + 1) % 4);

    await tester.tap(find.byTooltip(AppStrings.undoTooltip));
    await tester.pump(const Duration(milliseconds: 220));
    expect(tester.widget<TileWidget>(tileFinder).tile.rotation, beforeRot);
  });

  testWidgets('Reset asks confirmation; Cancel keeps edits and OK resets all tiles including hints', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(Progress()),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const GameScreen(levelId: 1),
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);

    final startRot01 = tester
        .widget<TileWidget>(find.byKey(const ValueKey('tile_1_0_1')))
        .tile
        .rotation;
    final startRot13 = tester
        .widget<TileWidget>(find.byKey(const ValueKey('tile_1_1_3')))
        .tile
        .rotation;

    // Make a manual rotation and apply a hint (which rotates a tile).
    await tester.tap(find.byKey(const ValueKey('tile_1_0_1')));
    await tester.pump(const Duration(milliseconds: 180));
    await tester.tap(find.byTooltip(AppStrings.hintTooltip));
    await tester.pump(const Duration(milliseconds: 200));

    final beforeReset01 = tester
        .widget<TileWidget>(find.byKey(const ValueKey('tile_1_0_1')))
        .tile
        .rotation;
    final beforeReset13 = tester
        .widget<TileWidget>(find.byKey(const ValueKey('tile_1_1_3')))
        .tile
        .rotation;
    expect(
      beforeReset01 != startRot01 || beforeReset13 != startRot13,
      isTrue,
    );

    // Tap Reset -> confirmation popup shown; Cancel leaves tiles unchanged.
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Reset this level?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.widget<TileWidget>(find.byKey(const ValueKey('tile_1_0_1'))).tile.rotation,
      beforeReset01,
    );
    expect(
      tester.widget<TileWidget>(find.byKey(const ValueKey('tile_1_1_3'))).tile.rotation,
      beforeReset13,
    );

    // Tap Reset -> OK resets ALL tiles (including hinted tiles) back to starting rotations.
    await tester.tap(find.text('Reset'));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 220));
    expect(
      tester.widget<TileWidget>(find.byKey(const ValueKey('tile_1_0_1'))).tile.rotation,
      startRot01,
    );
    expect(
      tester.widget<TileWidget>(find.byKey(const ValueKey('tile_1_1_3'))).tile.rotation,
      startRot13,
    );
  });

  testWidgets('Failed walk shows TryAgainDialog, 2 free hints on L1, no Show solution, paid hint asks 150 coins', (
    WidgetTester tester,
  ) async {
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(Progress(coins: 200)),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const MaterialApp(
              home: GameScreen(levelId: 1),
            );
          },
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);

    // Fail walk -> TryAgainDialog shown with Try again + Show a hint.
    await tester.tap(find.text(AppStrings.goButton));
    await tester.pump();
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.byType(TryAgainDialog), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(TryAgainDialog),
        matching: find.text(AppStrings.almostThere),
      ),
      findsOneWidget,
    );
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    expect(find.text(AppStrings.showHintButton), findsOneWidget);

    // Tap "Show a hint" -> uses 1st free hint on L1 (no coins spent).
    await tester.tap(find.text(AppStrings.showHintButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(TryAgainDialog), findsNothing);
    expect(container.read(progressProvider).hintsUsedForLevel(1), 1);
    expect(container.read(progressProvider).coins, 200);

    // Tap Hint once more -> uses 2nd free hint on L1 (no coins spent, no "Show solution").
    await tester.tap(find.byTooltip(AppStrings.hintTooltip));
    await tester.pump(const Duration(milliseconds: 200));
    expect(container.read(progressProvider).hintsUsedForLevel(1), 2);
    expect(container.read(progressProvider).coins, 200);
    expect(find.text('Show solution'), findsNothing);

    // 3rd hint prompts "Use 150 coins for a hint?" (Yes/No) -> Yes deducts 150 coins & shows "-150 coins".
    await tester.tap(find.byTooltip(AppStrings.hintTooltip));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Use 150 coins for a hint?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(container.read(progressProvider).coins, 50);
    expect(container.read(progressProvider).hintsUsedForLevel(1), 3);
    expect(find.text('-150 coins'), findsOneWidget);

    // Verify Stop cancels an active walk cleanly.
    await tester.tap(find.text(AppStrings.goButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('STOP'), findsOneWidget);

    await tester.tap(find.text('STOP'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text(AppStrings.goButton), findsOneWidget);
  });

  testWidgets('Solving Level 1 saves 3 stars + 100 coins, shows WinDialog, and advances to Level 2', (
    WidgetTester tester,
  ) async {
    late ProviderContainer container;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(Progress()),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            container = ProviderScope.containerOf(context);
            return const PathPalsApp();
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    // Navigate Home -> Level Select -> Level 1.
    await tester.tap(find.text(AppStrings.playButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    await pumpUntilLevelLoaded(tester);

    expect(find.text('Level 1'), findsOneWidget);

    // Solve v2.0 Level 1 3-star path: (1,3) x1, (2,3) x1, (2,2) x1, (2,1) x1.
    await tester.tap(find.byKey(const ValueKey('tile_1_1_3')));
    await tester.tap(find.byKey(const ValueKey('tile_1_2_3')));
    await tester.tap(find.byKey(const ValueKey('tile_1_2_2')));
    await tester.tap(find.byKey(const ValueKey('tile_1_2_1')));
    await tester.pump(const Duration(milliseconds: 250));

    // Tap GO! and step through the 8 hops.
    await tester.tap(find.text(AppStrings.goButton));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 450));
    }

    expect(find.text(AppStrings.winTitle), findsOneWidget);
    final updated = container.read(progressProvider);
    expect(updated.highestUnlocked, 2);
    expect(updated.starsForLevel(1), 3);
    expect(updated.coins, 100);
    expect(updated.keys, 0);

    // Advance to Level 2 via Next button.
    await tester.tap(find.text(AppStrings.nextLevelLabel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    await pumpUntilLevelLoaded(tester);
    expect(find.text('Level 2'), findsOneWidget);
  });

  testWidgets('Locked tile on Level 3 shows lock bubble and ignores rotation taps', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
        ],
        child: const MaterialApp(
          home: GameScreen(levelId: 3),
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);

    // Find the locked tile on the new v2.0 Level 3 dynamically.
    final lockedTile = find.byWidgetPredicate(
      (w) => w is TileWidget && w.tile.locked,
    );
    expect(lockedTile, findsOneWidget);
    expect(tester.widget<TileWidget>(lockedTile).showLockBubble, isTrue);
    final before = tester.widget<TileWidget>(lockedTile).tile.rotation;

    await tester.tap(lockedTile);
    await tester.pump(const Duration(milliseconds: 300));

    final after = tester.widget<TileWidget>(lockedTile).tile.rotation;
    expect(after, before);
  });

  testWidgets('Level 7 shows Water only fish demo bubble and Level 60 fits 360x640', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
        ],
        child: const MaterialApp(
          home: GameScreen(levelId: 7),
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);
    expect(find.text('Water only!'), findsOneWidget);

    // Level 60 6x6 master boss maze with 3 lions fits 360x640 at 1.3x scale.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: const GameScreen(levelId: 60),
        ),
      ),
    );
    await pumpUntilLevelLoaded(tester);
    // Level 60 is a Master Level -> shows Grand Champion intro first.
    expect(find.text('Grand Champion'), findsOneWidget);
    final playButton = find.text(AppStrings.playButton);
    await tester.ensureVisible(playButton);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(playButton);
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Level 60'), findsOneWidget);
    expect(find.byType(CartoonLion), findsNWidgets(3));
  });

  testWidgets('Custom cartoon animals and props render across all moods', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final animal in AnimalType.values)
                for (final mood in AnimalMood.values)
                  CartoonAnimal(animal: animal, size: 48, mood: mood),
              for (final animal in AnimalType.values) ...[
                CartoonGoalFood(animal: animal, size: 48),
                CartoonStartHome(animal: animal, size: 48),
              ],
              const CartoonLion(size: 48),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CartoonAnimal), findsNWidgets(15));
    expect(find.byType(CartoonLion), findsOneWidget);
  });
}
