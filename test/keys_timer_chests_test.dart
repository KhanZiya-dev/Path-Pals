import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/widgets/hourglass_icon.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/world_info.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/game/game_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PRD 3.9 keys, timer, and chests', () {
    test('KeyLevelRule matches exact spec table for L5, L10..L60', () {
      const expected = {
        5: (60, 1),
        10: (90, 2),
        15: (90, 1),
        20: (120, 2),
        25: (150, 1),
        30: (180, 2),
        35: (150, 1),
        40: (180, 2),
        45: (210, 1),
        50: (240, 2),
        55: (210, 1),
        60: (240, 2),
      };
      expect(KeyLevelRule.byLevel.length, 12);
      for (final entry in expected.entries) {
        final rule = KeyLevelRule.forLevel(entry.key)!;
        expect(rule.timeLimitSeconds, entry.value.$1, reason: 'L${entry.key} secs');
        expect(rule.keys, entry.value.$2, reason: 'L${entry.key} keys');
      }
      expect(KeyLevelRule.forLevel(1), isNull);
      expect(KeyLevelRule.forLevel(14), isNull);
      expect(AppStrings.treasureKeyCost, 1);
      expect(AppStrings.treasureRewardCoins, 150);
    });

    test('keys awarded once per key level only when within time limit; 0 on normal levels', () async {
      final storage = await StorageService.create();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          initialProgressProvider.overrideWithValue(Progress()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(progressProvider.notifier);

      // Normal level awards 0 keys even when fast.
      expect(
        await notifier.completeLevel(
          levelId: 4,
          starsEarned: 3,
          coinsEarned: 10,
          elapsedSeconds: 5,
        ),
        0,
      );
      expect(container.read(progressProvider).keys, 0);

      // L5 over limit (61s > 60s) awards 0 keys and does NOT mark claimed.
      expect(
        await notifier.completeLevel(
          levelId: 5,
          starsEarned: 2,
          coinsEarned: 10,
          elapsedSeconds: 61,
        ),
        0,
      );
      expect(container.read(progressProvider).keys, 0);
      expect(container.read(progressProvider).hasClaimedKeyLevel(5), isFalse);

      // L5 within limit (60s) awards 1 key and claims L5.
      expect(
        await notifier.completeLevel(
          levelId: 5,
          starsEarned: 2,
          coinsEarned: 10,
          elapsedSeconds: 60,
        ),
        1,
      );
      expect(container.read(progressProvider).keys, 1);
      expect(container.read(progressProvider).hasClaimedKeyLevel(5), isTrue);

      // Replay L5 within limit awards 0 keys (once per level).
      expect(
        await notifier.completeLevel(
          levelId: 5,
          starsEarned: 3,
          coinsEarned: 10,
          elapsedSeconds: 10,
        ),
        0,
      );
      expect(container.read(progressProvider).keys, 1);

      // L10 within 90s awards 2 keys once.
      expect(
        await notifier.completeLevel(
          levelId: 10,
          starsEarned: 3,
          coinsEarned: 10,
          elapsedSeconds: 89,
        ),
        2,
      );
      expect(container.read(progressProvider).keys, 3);

      // 1 key opens a chest for +150 coins.
      // L4: 100 (3*), L5 2*: 40, L5 2*: 0, L5 3*: 60, L10 3*: 100+500, chest: 150 = 950.
      expect(await notifier.openTreasureChest(), isTrue);
      expect(container.read(progressProvider).keys, 2);
      expect(container.read(progressProvider).coins, 950);

      // Persistence round-trip keeps keyLevelsClaimed.
      final reloaded = await ProgressRepository(storage).loadProgress();
      expect(reloaded.keyLevelsClaimed, containsAll([5, 10]));
    });

    test('LevelInProgress persists elapsedSeconds', () {
      const saved = LevelInProgress(
        levelId: 5,
        layoutHash: 'abcd1234',
        rotations: [
          [0, 1],
        ],
        elapsedSeconds: 37,
      );
      final roundTrip = LevelInProgress.fromJson(saved.toJson());
      expect(roundTrip.elapsedSeconds, 37);
    });

    testWidgets('Hourglass appears on unclaimed L5 only (no countdown digits) and hides on L1 or claimed L5', (
      WidgetTester tester,
    ) async {
      Future<void> openLevel(int id, Progress progress) async {
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey('lvl_${id}_${progress.keyLevelsClaimed.length}'),
            overrides: [
              audioServiceProvider.overrideWithValue(
                AudioService(backend: NoopSoundBackend()),
              ),
              initialProgressProvider.overrideWithValue(progress),
            ],
            child: MaterialApp(home: GameScreen(levelId: id)),
          ),
        );
        for (var i = 0; i < 30; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump(const Duration(milliseconds: 50));
          if (find.text('Level $id').evaluate().isNotEmpty) break;
        }
      }

      await openLevel(1, Progress());
      expect(find.byType(HourglassIcon), findsNothing);

      await openLevel(5, Progress());
      expect(find.byType(HourglassIcon), findsOneWidget);
      expect(find.text('60'), findsNothing);
      expect(find.text('0:60'), findsNothing);

      await openLevel(5, Progress(keyLevelsClaimed: const {5}));
      expect(find.byType(HourglassIcon), findsNothing);
    });
  });
}
