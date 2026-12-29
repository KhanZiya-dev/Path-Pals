import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/app.dart';
import 'package:path_pals/core/constants/app_sizes.dart';
import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/theme/app_colors.dart';
import 'package:path_pals/core/widgets/coin_chip.dart';
import 'package:path_pals/core/widgets/key_chip.dart';
import 'package:path_pals/data/models/animal_type.dart';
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

  testWidgets('Home screen renders on minimum 360x640 screen at 1.3x scale', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2.0)),
        child: ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(
              AudioService(backend: NoopSoundBackend()),
            ),
            initialProgressProvider.overrideWithValue(
              Progress(coins: 120),
            ),
          ],
          child: const PathPalsApp(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Path\nPals'), findsOneWidget);
    expect(find.text(AppStrings.playButton), findsOneWidget);
    expect(find.text(AppStrings.shopButton), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.byType(KeyChip), findsOneWidget);
    expect(find.byTooltip(AppStrings.friendsTitle), findsOneWidget);
    expect(find.byTooltip(AppStrings.settingsTooltip), findsOneWidget);

    final titleContext = tester.element(find.text('Path\nPals'));
    final effectiveScale = MediaQuery.textScalerOf(titleContext).scale(10);
    expect(effectiveScale, closeTo(10 * AppSizes.maxFontScale, 0.001));

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(
      materialApp.theme?.scaffoldBackgroundColor,
      AppColors.skyBackground,
    );
  });

  testWidgets('Play navigates to Level Select and opens unlocked level only', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          audioServiceProvider.overrideWithValue(
            AudioService(backend: NoopSoundBackend()),
          ),
          initialProgressProvider.overrideWithValue(
            Progress(highestUnlocked: 3, starsPerLevel: const {1: 3, 2: 2}, coins: 35),
          ),
        ],
        child: const PathPalsApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text(AppStrings.playButton));
    await pumpRouteTransition(tester);

    expect(find.text(AppStrings.worldJungle), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(AppStrings.worldGarden),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(AppStrings.worldGarden), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text(AppStrings.worldChampionIsland),
      800,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(AppStrings.worldChampionIsland), findsOneWidget);

    // Tapping locked level 60 (in locked Champion Island) shows "Need X more stars" dialog.
    await tester.scrollUntilVisible(
      find.text('60'),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('60'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('Need 103 more stars'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text(AppStrings.goBackLabel));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.worldChampionIsland), findsOneWidget);

    // Scroll back up and tap unlocked level 1.
    await tester.scrollUntilVisible(
      find.text('1'),
      -800,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('1'));
    await pumpRouteTransition(tester);
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
      if (find.text('Level 1').evaluate().isNotEmpty) break;
    }
    expect(find.text('Level 1'), findsOneWidget);

    // Back returns to Level Map.
    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await pumpRouteTransition(tester);
    expect(find.text(AppStrings.worldJungle), findsOneWidget);
  });

  testWidgets('Settings toggles and gated Reset Progress flow work', (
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
              highestUnlocked: 3,
              starsPerLevel: const {1: 3},
              coins: 120,
              keys: 2,
              ownedItems: const {'Glasses'},
              outfits: const {
                AnimalType.monkey: ['Glasses'],
              },
            ),
          ),
        ],
        child: const PathPalsApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byTooltip(AppStrings.settingsTooltip));
    await pumpRouteTransition(tester);

    expect(find.text(AppStrings.settingsTitle), findsOneWidget);
    expect(find.text(AppStrings.soundLabel), findsOneWidget);
    expect(find.text(AppStrings.musicLabel), findsOneWidget);
    expect(find.text(AppStrings.volumeLabel), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(
      find.text('${AppStrings.versionLabel} ${AppStrings.appVersion}'),
      findsOneWidget,
    );

    // Drag volume slider smoothly left and verify updated volume percentage persists.
    await tester.drag(find.byType(Slider), const Offset(-120, 0));
    await tester.pump(const Duration(milliseconds: 250));
    final sliderValueAfterDrag = tester.widget<Slider>(find.byType(Slider)).value;
    expect(sliderValueAfterDrag, lessThan(1.0));
    expect(find.text('${(sliderValueAfterDrag * 100).round()}%'), findsOneWidget);

    // Toggle custom chunky Sound switch off, keeping Music on.
    final soundToggle = find.byKey(const ValueKey('toggle_sound'));
    final musicToggle = find.byKey(const ValueKey('toggle_music'));
    expect(soundToggle, findsOneWidget);
    expect(musicToggle, findsOneWidget);
    expect(
      tester.getSemantics(soundToggle).flagsCollection.isToggled,
      Tristate.isTrue,
    );
    await tester.tap(soundToggle);
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      tester.getSemantics(soundToggle).flagsCollection.isToggled,
      Tristate.isFalse,
    );

    // Scroll Reset button into view and open Grown-ups Gate.
    await tester.ensureVisible(find.text(AppStrings.resetProgress));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(AppStrings.resetProgress));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.parentalGateTitle), findsOneWidget);
    expect(find.text(AppStrings.goBackLabel), findsOneWidget);

    // Solve the displayed "What is a × b?" equation dynamically.
    final equationFinder = find.textContaining('×');
    final equationText = tester.widget<Text>(equationFinder).data!;
    final match = RegExp(r'(\d+)\s*×\s*(\d+)').firstMatch(equationText)!;
    final expectedAnswer =
        int.parse(match.group(1)!) * int.parse(match.group(2)!);

    await tester.tap(find.text('$expectedAnswer'));
    await tester.pump(const Duration(milliseconds: 300));

    // Confirmation dialog opens.
    expect(find.text(AppStrings.resetConfirmTitle), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text(AppStrings.confirmResetLabel),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Return to Home via Back home and verify coins + keys reset to 0 while Sound stayed off.
    await tester.ensureVisible(find.text(AppStrings.backHomeLabel));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(AppStrings.backHomeLabel));
    await pumpRouteTransition(tester);
    expect(
      find.descendant(
        of: find.byType(CoinChip),
        matching: find.text('${AppStrings.defaultCoins}'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byType(KeyChip), matching: find.text('0')),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip(AppStrings.settingsTooltip));
    await pumpRouteTransition(tester);
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('toggle_sound')))
          .flagsCollection
          .isToggled,
      Tristate.isFalse,
    );
  });
}
