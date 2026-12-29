import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/level_select/widgets/level_tile_card.dart';
import 'package:path_pals/game/widgets/tile_widget.dart';

class _ReadFailingSpyPrefs implements SharedPreferences {
  int writeAttempts = 0;
  int removeAttempts = 0;

  @override
  String? getString(String key) => throw StateError('disk read failed');

  @override
  int? getInt(String key) => throw StateError('disk read failed');

  @override
  bool? getBool(String key) => throw StateError('disk read failed');

  @override
  double? getDouble(String key) => throw StateError('disk read failed');

  @override
  Future<bool> setString(String key, String value) async {
    writeAttempts++;
    return true;
  }

  @override
  Future<bool> setInt(String key, int value) async {
    writeAttempts++;
    return true;
  }

  @override
  Future<bool> setBool(String key, bool value) async {
    writeAttempts++;
    return true;
  }

  @override
  Future<bool> setDouble(String key, double value) async {
    writeAttempts++;
    return true;
  }

  @override
  Future<bool> remove(String key) async {
    removeAttempts++;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpRouteTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
  }

  void expectTopLeftBackButton(WidgetTester tester) {
    final backFinder = find.byTooltip(AppStrings.backTooltip);
    expect(backFinder, findsOneWidget);
    final rect = tester.getRect(backFinder);
    expect(rect.left, lessThan(120), reason: 'Back button should be top-left');
    expect(rect.top, lessThan(140), reason: 'Back button should be near top');
  }

  test('storage read failure sets readFailed and never overwrites saved data', () async {
    final spyPrefs = _ReadFailingSpyPrefs();
    final storage = StorageService(preferences: spyPrefs);
    final repo = ProgressRepository(storage);

    expect(storage.readFailed, isFalse);
    final loaded = await repo.loadProgress();
    expect(storage.readFailed, isTrue);
    expect(repo.storageReadFailed, isTrue);
    expect(loaded, Progress());

    // Subsequent saves/resets stay in memory and do not touch disk.
    await repo.saveProgress(
      Progress(highestUnlocked: 5, coins: 400, starsPerLevel: const {1: 3}),
    );
    await repo.saveSoundOn(false);
    await repo.saveMusicOn(false);
    await repo.saveVolume(0.2);
    await repo.resetProgressOnly();

    expect(spyPrefs.writeAttempts, 0);
    expect(spyPrefs.removeAttempts, 0);
  });

  testWidgets('storage read failure shows dismissible flat notice on 360x640 at 1.3x', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final failingStorage = StorageService.failing();
    final container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(failingStorage),
        audioServiceProvider.overrideWithValue(
          AudioService(backend: NoopSoundBackend()),
        ),
        initialProgressProvider.overrideWithValue(Progress()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    final warningFinder = find.text(
      'Could not load saved progress. Your save was kept safe.',
    );
    expect(warningFinder, findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(warningFinder, findsNothing);
  });

  test('Reset progress clears all progress keys and keeps sound settings', () async {
    final storage = await StorageService.create();
    final repo = ProgressRepository(storage);
    final initial = Progress(
      highestUnlocked: 25,
      starsPerLevel: const {1: 3, 5: 3, 10: 3, 20: 2},
      coins: 1200,
      keys: 4,
      ownedItems: const {'Flower', 'Glasses'},
      outfits: const {
        AnimalType.monkey: ['Flower'],
        AnimalType.fish: ['Glasses'],
      },
      masterRewardsClaimed: const {10, 20},
      keyLevelsClaimed: const {5, 10},
      unlockedWorlds: const {0, 1},
      trophies: const {10: 3, 20: 2},
      hintsUsed: const {1: 2, 5: 1},
      soundOn: false,
      musicOn: false,
      volume: 0.35,
    );
    await repo.saveProgress(initial);
    await repo.saveLevelInProgress(
      const LevelInProgress(
        levelId: 2,
        rotations: [
          [0, 1],
        ],
        hintedRotations: {'0,1': 1},
        elapsedSeconds: 17,
      ),
    );

    final container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        initialProgressProvider.overrideWithValue(initial),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressProvider.notifier).resetProgress();
    final after = container.read(progressProvider);
    final reloaded = await repo.loadProgress();
    final savedLevel = await repo.loadLevelInProgress();

    for (final state in [after, reloaded]) {
      expect(state.highestUnlocked, 1);
      expect(state.starsPerLevel, isEmpty);
      expect(state.coins, 0);
      expect(state.keys, 0);
      expect(state.ownedItems, isEmpty);
      for (final animal in AnimalType.values) {
        expect(state.outfitFor(animal), isEmpty);
      }
      expect(state.masterRewardsClaimed, isEmpty);
      expect(state.keyLevelsClaimed, isEmpty);
      expect(state.unlockedWorlds, {0});
      expect(state.trophies, isEmpty);
      expect(state.hintsUsed, isEmpty);
      expect(state.soundOn, isFalse);
      expect(state.musicOn, isFalse);
      expect(state.volume, closeTo(0.35, 0.001));
    }
    expect(savedLevel, isNull);
  });

  testWidgets('all non-Home screens have top-left Back and handle Android back on 360x640 at 1.3x', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final storage = await StorageService.create();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(
            Progress(
              highestUnlocked: 10,
              starsPerLevel: const {1: 3, 10: 3},
              trophies: const {10: 3},
              masterRewardsClaimed: const {10},
              coins: 200,
              keys: 1,
            ),
          ),
        ],
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 250));

    // Home has no Back button.
    expect(find.byTooltip(AppStrings.backTooltip), findsNothing);

    // Settings: top-left Back + Android back -> Home.
    await tester.tap(find.byTooltip(AppStrings.settingsTooltip));
    await pumpRouteTransition(tester);
    expectTopLeftBackButton(tester);
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.playButton), findsOneWidget);

    // Friends: top-left Back + Android back -> Home.
    await tester.tap(find.byTooltip(AppStrings.friendsTitle));
    await pumpRouteTransition(tester);
    expectTopLeftBackButton(tester);
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.playButton), findsOneWidget);

    // Treasure: top-left Back + Android back -> Home.
    await tester.tap(find.text('1').first); // KeyChip count '1'
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.treasureTitle), findsOneWidget);
    expectTopLeftBackButton(tester);
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.playButton), findsOneWidget);

    // Trophies: top-left Back + Android back -> Home.
    await tester.tap(find.byTooltip(AppStrings.trophiesTitle));
    await pumpRouteTransition(tester);
    expectTopLeftBackButton(tester);
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.playButton), findsOneWidget);

    // Shop: picker -> dressing room -> Android back returns to picker -> Android back returns to Home.
    await tester.tap(find.text(AppStrings.shopButton));
    await pumpRouteTransition(tester);
    expect(find.text('Who shall we dress?'), findsOneWidget);
    expectTopLeftBackButton(tester);
    await tester.tap(find.text(AppStrings.nameMomo));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Tap an item to wear it.'), findsOneWidget);
    expectTopLeftBackButton(tester);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Who shall we dress?'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.playButton), findsOneWidget);

    // Level map: top-left Back -> open Level 1 -> tap tile + hint -> Android back flushes save immediately.
    await tester.tap(find.text(AppStrings.playButton));
    await pumpRouteTransition(tester);
    expectTopLeftBackButton(tester);
    await tester.tap(
      find.byWidgetPredicate((w) => w is LevelTileCard && w.levelId == 1),
    );
    await pumpRouteTransition(tester);
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Level 1').evaluate().isNotEmpty) break;
    }
    expectTopLeftBackButton(tester);

    final tileFinder = find.byKey(const ValueKey('tile_1_0_1'));
    final beforeRot = tester.widget<TileWidget>(tileFinder).tile.rotation;
    await tester.tap(tileFinder);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(find.byTooltip(AppStrings.hintTooltip));
    await tester.pump(const Duration(milliseconds: 80));

    // Pop via Android back immediately (before 500ms debounce timer fires).
    await tester.binding.handlePopRoute();
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.worldJungle), findsOneWidget);

    final saved = await ProgressRepository(storage).loadLevelInProgress();
    expect(saved, isNotNull);
    expect(saved!.levelId, 1);
    expect(saved.rotations[0][1], (beforeRot + 1) % 4);
    expect(saved.hintedRotations, isNotEmpty);
  });
}
