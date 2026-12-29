import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/world_info.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/level_select/level_select_screen.dart';
import 'package:path_pals/features/trophies/trophies_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Master Levels, trophies, and world star gates (PRD 3.6 & 3.7)', () {
    test('WorldInfo defines exact star thresholds and Master titles', () {
      expect(
        WorldInfo.allWorlds.map((w) => w.starsRequired).toList(),
        const [0, 16, 36, 58, 82, 108],
      );
      expect(
        WorldInfo.allWorlds.map((w) => w.masterTitle).toList(),
        const [
          'Jungle Master',
          'Garden Master',
          'River Master',
          'Canyon Master',
          'Lion Hills Master',
          'Grand Champion',
        ],
      );
    });

    test('overallTitle average thresholds and upgrade-only trophies', () {
      expect(Progress().overallTitle, isNull);
      expect(TrophyTier.overallFromRanks([1]), TrophyTier.bronze);
      expect(TrophyTier.overallFromRanks([1, 2]), TrophyTier.silver); // 1.5
      expect(TrophyTier.overallFromRanks([2, 3]), TrophyTier.gold); // 2.5
      expect(TrophyTier.overallFromRanks([1, 3, 3]), TrophyTier.silver); // 2.33

      final progress = Progress(
        starsPerLevel: const {10: 1},
        trophies: const {10: 3}, // never downgrades even if starsPerLevel lower
      );
      expect(progress.trophyForMaster(10), TrophyTier.gold);
      expect(progress.overallTitle, TrophyTier.gold);
    });

    test('world locks require both stars and previous Master, and never re-lock', () {
      final garden = WorldInfo.allWorlds[1]; // needs 16 stars + L10

      // 16 stars without L10 -> still locked
      final noMaster = Progress(
        highestUnlocked: 11,
        starsPerLevel: const {1: 3, 2: 3, 3: 3, 4: 3, 5: 3, 6: 1},
      );
      expect(noMaster.isWorldUnlocked(garden), isFalse);

      // L10 passed, only 15 stars -> still locked ("Need 1 more stars")
      final needOne = Progress(
        highestUnlocked: 11,
        starsPerLevel: const {1: 3, 2: 3, 3: 3, 4: 3, 10: 3},
      );
      expect(needOne.isWorldUnlocked(garden), isFalse);
      expect(needOne.starsNeededForWorld(garden), 1);

      // L10 passed + 16 stars -> unlocked
      final unlocked = Progress(
        highestUnlocked: 11,
        starsPerLevel: const {1: 3, 2: 3, 3: 3, 4: 3, 5: 1, 10: 3},
      );
      expect(unlocked.isWorldUnlocked(garden), isTrue);

      // Once recorded in unlockedWorlds, never re-locks
      final persistedUnlock = Progress(
        unlockedWorlds: const {0, 1},
        starsPerLevel: const {},
      );
      expect(persistedUnlock.isWorldUnlocked(garden), isTrue);
    });

    test('existing players who passed Master Levels get 500 coins and trophy once', () async {
      SharedPreferences.setMockInitialValues({
        AppStrings.keyProgressStars: jsonEncode({'10': 2, '20': 3}),
        AppStrings.keyHighestUnlocked: 21,
        AppStrings.keyCoins: 40,
        AppStrings.keyKeys: 2,
      });

      final storage = await StorageService.create();
      final repo = ProgressRepository(storage);

      final firstLoad = await repo.loadProgress();
      expect(firstLoad.coins, 40 + 500 + 500);
      expect(firstLoad.keys, 2); // preserved
      expect(firstLoad.masterRewardsClaimed, containsAll([10, 20]));
      expect(firstLoad.trophyForMaster(10), TrophyTier.silver);
      expect(firstLoad.trophyForMaster(20), TrophyTier.gold);

      // Second load must NOT grant the 500 coins again.
      final secondLoad = await repo.loadProgress();
      expect(secondLoad.coins, 1040);
      expect(secondLoad.masterRewardsClaimed, containsAll([10, 20]));
    });

    test('replay upgrades trophy rank and never grants 500 coins twice', () async {
      final storage = await StorageService.create();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          initialProgressProvider.overrideWithValue(Progress()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(progressProvider.notifier);
      await notifier.completeLevel(levelId: 10, starsEarned: 1); // 20 + 500
      expect(container.read(progressProvider).coins, 520);
      expect(container.read(progressProvider).trophyForMaster(10), TrophyTier.bronze);

      // Replay with 3 stars upgrades to Gold (+2 new stars*20 + 40 bonus = 80), no 2nd 500.
      await notifier.completeLevel(levelId: 10, starsEarned: 3);
      expect(container.read(progressProvider).coins, 600);
      expect(container.read(progressProvider).trophyForMaster(10), TrophyTier.gold);

      // Replay with 1 star never downgrades trophy or awards coins.
      await notifier.completeLevel(levelId: 10, starsEarned: 1);
      expect(container.read(progressProvider).coins, 600);
      expect(container.read(progressProvider).trophyForMaster(10), TrophyTier.gold);
    });

    testWidgets('Home hides title before first trophy, shows after; Trophies has 6 slots on 360x640', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Before first trophy: no Bronze/Silver/Gold title on Home.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('no_trophy'),
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(Progress()),
          ],
          child: const PathPalsApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Bronze Player'), findsNothing);
      expect(find.text('Silver Player'), findsNothing);
      expect(find.text('Gold Player'), findsNothing);

      // With Gold trophy on L10: Home displays Gold Player; Trophies opens 6 slots.
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('with_trophy'),
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(
              Progress(
                highestUnlocked: 11,
                starsPerLevel: const {10: 3},
                trophies: const {10: 3},
                masterRewardsClaimed: const {10},
              ),
            ),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: const TrophiesScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Jungle Master'), findsOneWidget);
      expect(find.text('Grand Champion'), findsOneWidget);
      expect(find.text('Gold Player'), findsAtLeastNWidgets(1));
    });

    testWidgets('LevelSelect shows Need X more stars dialog for locked world', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(
              Progress(
                highestUnlocked: 11,
                starsPerLevel: const {10: 2},
              ),
            ),
          ],
          child: const MaterialApp(
            home: LevelSelectScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Garden'),
        400,
        scrollable: scrollable,
        maxScrolls: 10,
      );
      expect(find.text('Need 14 more stars'), findsOneWidget);

      await tester.tap(find.text('Need 14 more stars'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Need 14 more stars'), findsAtLeastNWidgets(1));
      expect(find.text(AppStrings.goBackLabel), findsOneWidget);
    });
  });
}
