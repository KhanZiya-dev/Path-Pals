import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/widgets/coin_chip.dart';
import 'package:path_pals/core/widgets/key_chip.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/features/level_select/widgets/level_tile_card.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Home -> Level Select -> Level 1 win -> Level 2 unlocked', (
    WidgetTester tester,
  ) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});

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
    await tester.pump(const Duration(milliseconds: 250));

    // 1. Verify Home screen starts with 0 coins, 0 keys, and Play button.
    expect(find.text('Path\nPals'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(CoinChip), matching: find.text('0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(KeyChip), matching: find.text('0')),
      findsOneWidget,
    );

    // 2. Navigate to Level Map.
    await tester.tap(find.text(AppStrings.playButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.worldJungle), findsOneWidget);

    // Level 2 is locked initially; tapping it keeps us on Level Map.
    await tester.tap(find.text('2'));
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text(AppStrings.worldJungle), findsOneWidget);

    // 3. Open Level 1.
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Level 1').evaluate().isNotEmpty) break;
    }
    expect(find.text('Level 1'), findsOneWidget);

    // 4. Rotate Level 1 3-star solution tiles: (0,1) x1, (0,2) x3, (2,1) x1.
    await tester.tap(find.byKey(const ValueKey('tile_1_0_1')));
    await tester.tap(find.byKey(const ValueKey('tile_1_0_2')));
    await tester.tap(find.byKey(const ValueKey('tile_1_0_2')));
    await tester.tap(find.byKey(const ValueKey('tile_1_0_2')));
    await tester.tap(find.byKey(const ValueKey('tile_1_2_1')));
    await tester.pump(const Duration(milliseconds: 250));

    // 5. Walk and win.
    await tester.tap(find.text(AppStrings.goButton));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 450));
    }
    expect(find.text(AppStrings.winTitle), findsOneWidget);

    // Verify Level 2 unlocked and 3-star rewards persisted (25 coins, 1 key).
    final progress = container.read(progressProvider);
    expect(progress.highestUnlocked, 2);
    expect(progress.starsForLevel(1), 3);
    expect(progress.coins, 25);
    expect(progress.keys, 1);

    // 6. Tap Next to advance to Level 2, then return to Level Select.
    await tester.tap(find.text(AppStrings.nextLevelLabel));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Level 2').evaluate().isNotEmpty) break;
    }
    expect(find.text('Level 2'), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.worldJungle), findsOneWidget);
    expect(
      find.descendant(of: find.byType(CoinChip), matching: find.text('25')),
      findsOneWidget,
    );
    final level1Tile = tester.widget<LevelTileCard>(
      find.ancestor(of: find.text('1'), matching: find.byType(LevelTileCard)),
    );
    final level2Tile = tester.widget<LevelTileCard>(
      find.ancestor(of: find.text('2'), matching: find.byType(LevelTileCard)),
    );
    expect(level1Tile.unlocked, isTrue);
    expect(level1Tile.stars, 3);
    expect(level2Tile.unlocked, isTrue);
  });
}
