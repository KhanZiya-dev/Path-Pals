import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/widgets/coin_chip.dart';
import 'package:path_pals/core/widgets/key_chip.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';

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

  testWidgets('ShopScreen picker and dressing room work on 360x640 at 1.3x scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(Progress(coins: 250)),
          ],
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text(AppStrings.shopButton));
    await pumpRouteTransition(tester);

    expect(find.text('Who shall we dress?'), findsOneWidget);
    expect(find.text(AppStrings.nameMomo), findsOneWidget);
    expect(find.text(AppStrings.nameFinny), findsOneWidget);
    expect(find.text(AppStrings.nameTilo), findsOneWidget);

    await tester.tap(find.text(AppStrings.nameMomo));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Tap an item to wear it.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Flower')), findsAtLeastNWidgets(1));

    // Scroll to Flower (100) and buy it with confirmation dialog -> coins 250 -> 150.
    await tester.tap(find.text('100'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Buy for 100 coins?'), findsOneWidget);
    await tester.tap(find.text('Yes'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Take off'), findsOneWidget);
    expect(
      find.descendant(of: find.byType(CoinChip), matching: find.text('150')),
      findsOneWidget,
    );

    // Take off -> button switches to "Wear".
    await tester.tap(find.text('Take off'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Wear'), findsOneWidget);
    expect(find.text(AppStrings.chooseFriendLabel), findsOneWidget);
  });

  testWidgets('FriendsScreen lists Momo, Finny, Tilo, and Leo on 360x640 at 1.3x scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(Progress()),
          ],
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byTooltip(AppStrings.friendsTitle));
    await pumpRouteTransition(tester);

    expect(find.text(AppStrings.friendsTitle), findsOneWidget);
    expect(find.text(AppStrings.nameMomo), findsOneWidget);
    expect(find.text(AppStrings.nameFinny), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(AppStrings.nameLeo),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(AppStrings.nameTilo), findsOneWidget);
    expect(find.text(AppStrings.nameLeo), findsOneWidget);
  });

  testWidgets('TreasureScreen exchanges 1 key for +150 coins on 360x640 at 1.3x scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(Progress(keys: 1, coins: 10)),
          ],
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byType(KeyChip));
    await pumpRouteTransition(tester);

    expect(find.text(AppStrings.treasureTitle), findsOneWidget);
    expect(find.text('Use 1 key to open!'), findsOneWidget);
    expect(find.text('+150'), findsOneWidget);

    await tester.tap(find.text(AppStrings.collectLabel));
    await tester.pump();
    for (var i = 0; i < 42; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    // Completed with 0 keys remaining -> shows only "Done" (no "Open another") and coin total 160.
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Open another'), findsNothing);
    expect(
      find.descendant(of: find.byType(KeyChip), matching: find.text('0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(CoinChip), matching: find.text('160')),
      findsOneWidget,
    );

    await tester.tap(find.text('Done'));
    await pumpRouteTransition(tester);

    // Returned to Home with 0 keys and 160 coins.
    expect(
      find.descendant(of: find.byType(KeyChip), matching: find.text('0')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(CoinChip), matching: find.text('160')),
      findsOneWidget,
    );
  });
}
