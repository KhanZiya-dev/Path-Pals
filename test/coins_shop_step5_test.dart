import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/dress_up_item.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/world_info.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/game/widgets/win_dialog.dart';
import 'package:path_pals/features/shop/shop_screen.dart';
import 'package:path_pals/game/engine/path_finder.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('PRD 3.10 coins & shop economy', () {
    test('shop prices sum to 8,500 and max earnable coins sum to 11,700', () {
      expect(
        {for (final i in DressUpItem.catalog) i.name: i.price},
        const {
          'Flower': 100,
          'Glasses': 700,
          'Bow tie': 1000,
          'Cap': 1500,
          'Party hat': 2200,
          'Crown': 3000,
        },
      );
      final shopTotal = DressUpItem.catalog.fold<int>(0, (s, i) => s + i.price);
      expect(shopTotal, 8500);

      final maxKeys = KeyLevelRule.byLevel.values.fold<int>(0, (s, r) => s + r.keys);
      final maxEarnable = 60 * PathFinder.computeCoins(3) +
          6 * AppStrings.masterBonusCoins +
          maxKeys * AppStrings.treasureRewardCoins;
      expect(maxEarnable, 11700);
    });

    test('computeNewStarCoins awards 20/new star, +40 first 3★, and 0 on replay without new stars', () async {
      expect(PathFinder.computeNewStarCoins(previousBestStars: 0, starsEarned: 1), 20);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 0, starsEarned: 2), 40);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 0, starsEarned: 3), 100);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 1, starsEarned: 1), 0);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 1, starsEarned: 2), 20);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 1, starsEarned: 3), 80);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 2, starsEarned: 3), 60);
      expect(PathFinder.computeNewStarCoins(previousBestStars: 3, starsEarned: 3), 0);

      final storage = await StorageService.create();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          initialProgressProvider.overrideWithValue(Progress()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(progressProvider.notifier);
      await notifier.completeLevel(levelId: 2, starsEarned: 2);
      expect(container.read(progressProvider).coins, 40);

      // Replay with same/fewer stars gives 0 coins.
      await notifier.completeLevel(levelId: 2, starsEarned: 2);
      await notifier.completeLevel(levelId: 2, starsEarned: 1);
      expect(container.read(progressProvider).coins, 40);

      // Upgrade 2★ -> 3★ gives 20 + 40 = 60 coins.
      await notifier.completeLevel(levelId: 2, starsEarned: 3);
      expect(container.read(progressProvider).coins, 100);
    });

    testWidgets('WinDialog shows "No new stars this time" on replay without new stars', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: WinDialog(
            animal: AnimalType.monkey,
            starsEarned: 2,
            coinsEarned: 0,
            hasNextLevel: true,
            noNewStars: true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('No new stars this time'), findsOneWidget);
      expect(find.text('+0 coins'), findsOneWidget);
    });

    testWidgets('Shop shows progress bar to cheapest unowned item, confirms buy, and shows shortfall', (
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
            initialProgressProvider.overrideWithValue(Progress(coins: 120)),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: const ShopScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text(AppStrings.nameMomo));
      await tester.pump(const Duration(milliseconds: 250));

      // Progress bar targets cheapest unowned (Flower 100 -> ready at 120 coins).
      expect(find.text('Ready: Flower!'), findsOneWidget);

      // Glasses (700) with 120 coins -> "You need 580 more coins".
      await tester.tap(find.text('700'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('You need 580 more coins'), findsOneWidget);
      await tester.tap(find.text(AppStrings.goBackLabel));
      await tester.pump(const Duration(milliseconds: 200));

      // Flower (100) -> "Buy for 100 coins?" -> No keeps coins, Yes buys and updates bar to Glasses: 20 / 700.
      await tester.tap(find.text('100'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Buy for 100 coins?'), findsOneWidget);
      await tester.tap(find.text('No'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Ready: Flower!'), findsOneWidget);

      await tester.tap(find.text('100'));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('Yes'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.text('Glasses: 20 / 700'), findsOneWidget);
    });
  });
}
