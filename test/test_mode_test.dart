import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/config/test_mode.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/level_select/level_select_screen.dart';
import 'package:path_pals/features/level_select/widgets/level_tile_card.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('TestMode is off by default without TEST_UNLOCK dart-define', () {
    expect(TestMode.isTestUnlockEnabled, isFalse);
  });

  test('completeLevel does not alter saved stars, coins, keys, unlocks, or in-progress state in test mode', () async {
    final storage = await StorageService.create();
    final repo = ProgressRepository(storage);
    const savedInProgress = LevelInProgress(
      levelId: 2,
      rotations: [
        [0, 1, 2],
      ],
    );
    await repo.saveLevelInProgress(savedInProgress);

    final initial = Progress(
      highestUnlocked: 2,
      starsPerLevel: const {1: 2},
      coins: 45,
      keys: 3,
    );
    await repo.saveProgress(initial);

    final container = ProviderContainer(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        initialProgressProvider.overrideWithValue(initial),
        testUnlockProvider.overrideWithValue(true),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressProvider.notifier).completeLevel(
          levelId: 60,
          starsEarned: 3,
          coinsEarned: 525,
          keysEarned: 2,
        );

    final inMemory = container.read(progressProvider);
    expect(inMemory.highestUnlocked, 2);
    expect(inMemory.starsPerLevel, const {1: 2});
    expect(inMemory.coins, 45);
    expect(inMemory.keys, 3);

    final reloaded = await repo.loadProgress();
    expect(reloaded.highestUnlocked, 2);
    expect(reloaded.starsPerLevel, const {1: 2});
    expect(reloaded.coins, 45);
    expect(reloaded.keys, 3);
    expect((await repo.loadLevelInProgress())?.levelId, 2);
  });

  testWidgets('TEST badge is hidden when off, shown when on, and all levels are tappable', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // Default off: no TEST label rendered.
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('test_mode_off'),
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
    expect(find.text('TEST'), findsNothing);

    // Test mode on: TEST badge renders and locked levels (e.g. L2, L4, L11, L60) open.
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('test_mode_on'),
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(Progress()),
          testUnlockProvider.overrideWithValue(true),
        ],
        child: const PathPalsApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('TEST'), findsOneWidget);

    await tester.tap(find.text(AppStrings.playButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LevelSelectScreen), findsOneWidget);
    expect(find.text('TEST'), findsOneWidget);

    // Tap Level 4 even though highestUnlocked is 1.
    final level4Card = tester.widget<LevelTileCard>(
      find.ancestor(of: find.text('4'), matching: find.byType(LevelTileCard)),
    );
    expect(level4Card.unlocked, isTrue);

    await tester.tap(find.text('4'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Level 4').evaluate().isNotEmpty) break;
    }
    expect(find.text('Level 4'), findsOneWidget);
    expect(find.text('TEST'), findsOneWidget);

    // Navigate directly back and confirm Level 60 card is unlocked at the end.
    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));

    final scrollable = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('60'),
      500,
      scrollable: scrollable,
      maxScrolls: 30,
    );
    final level60Card = tester.widget<LevelTileCard>(
      find.ancestor(of: find.text('60'), matching: find.byType(LevelTileCard)),
    );
    expect(level60Card.unlocked, isTrue);
  });
}
