import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/core/widgets/coin_chip.dart';
import 'package:path_pals/core/widgets/key_chip.dart';
import 'package:path_pals/core/widgets/treasure_chest_art.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/world_info.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';
import 'package:path_pals/features/game/widgets/win_dialog.dart';
import 'package:path_pals/features/treasure/treasure_screen.dart';
import 'package:path_pals/features/trophies/trophies_screen.dart';

class _RecordingSoundBackend implements SoundBackend {
  final List<String> played = [];
  final List<String> stopped = [];

  @override
  Future<void> preload(List<String> assets) async {}

  @override
  Future<void> playSfx(String asset, {double volume = 1.0}) async {
    played.add(asset);
  }

  @override
  Future<void> stopSfx(String asset) async {
    stopped.add(asset);
  }

  @override
  Future<bool> startMusic(String asset, {double volume = 0.25}) async => true;

  @override
  Future<void> setMusicVolume(double volume) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Reward animations & safety', () {
    testWidgets('TreasureChestArt keeps key clip inside padlock group and hides chest_lid at 2.2s', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: TreasureChestArt(
                width: 160,
                isOpeningOrOpen: true,
                elapsedSeconds: 1.50,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // Key clip is nested inside padlock_group so clip rotates/moves with padlock.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('chest_padlock_group')),
          matching: find.byKey(const ValueKey('chest_key_clip')),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('chest_lid')), findsOneWidget);
      expect(find.byKey(const ValueKey('chest_open_back')), findsNothing);
      expect(find.byKey(const ValueKey('chest_reward_pop')), findsNothing);

      // At 2.2s+: lid hidden, open back shown behind base.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: TreasureChestArt(
                width: 160,
                isOpeningOrOpen: true,
                elapsedSeconds: 2.25,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('chest_lid')), findsNothing);
      expect(find.byKey(const ValueKey('chest_open_back')), findsOneWidget);
      expect(find.byKey(const ValueKey('chest_reward_pop')), findsNothing);

      // At 2.75s+: "+150" pops in.
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: TreasureChestArt(
                width: 160,
                isOpeningOrOpen: true,
                elapsedSeconds: 2.90,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('chest_reward_pop')), findsOneWidget);
      expect(find.text('+150'), findsOneWidget);
    });

    testWidgets('No key shows "You need a key" and does not animate', (
      WidgetTester tester,
    ) async {
      final backend = _RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      await audio.init(soundOn: true, musicOn: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(audio),
            initialProgressProvider.overrideWithValue(Progress(keys: 0, coins: 25)),
          ],
          child: const MaterialApp(home: TreasureScreen()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('You need a key'), findsOneWidget);
      await tester.tap(find.text(AppStrings.collectLabel));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const ValueKey('chest_open_back')), findsNothing);
      expect(backend.played, isEmpty);
    });

    testWidgets('Spends key and saves +150 BEFORE animation, blocks double tap, schedules & stops sounds, supports Open another', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final storage = await StorageService.create();
      final backend = _RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      await audio.init(soundOn: true, musicOn: false);

      late ProviderContainer container;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            storageServiceProvider.overrideWithValue(storage),
            audioServiceProvider.overrideWithValue(audio),
            initialProgressProvider.overrideWithValue(Progress(keys: 2, coins: 50)),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return const MaterialApp(
                home: MediaQuery(
                  data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
                  child: TreasureScreen(),
                ),
              );
            },
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      // Tap Collect twice rapidly -> only 1 key spent and +150 saved immediately.
      await tester.tap(find.text(AppStrings.collectLabel));
      await tester.tap(find.text(AppStrings.collectLabel), warnIfMissed: false);
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();

      expect(container.read(progressProvider).keys, 1);
      expect(container.read(progressProvider).coins, 200);
      final savedImmediately = await ProgressRepository(storage).loadProgress();
      expect(savedImmediately.keys, 1);
      expect(savedImmediately.coins, 200);

      // Displayed coin chip still shows old total (50) while animation plays before 3.15s.
      expect(
        find.descendant(of: find.byType(CoinChip), matching: find.text('50')),
        findsOneWidget,
      );
      expect(backend.played, [AudioAssets.keyUnlock]);

      // Advance to 1.75s -> chest_shake played.
      await tester.pump(const Duration(milliseconds: 1750));
      expect(backend.played, [AudioAssets.keyUnlock, AudioAssets.chestShake]);

      // Advance to 2.25s -> lid_open played and lid hidden.
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        backend.played,
        [AudioAssets.keyUnlock, AudioAssets.chestShake, AudioAssets.lidOpen],
      );
      expect(find.byKey(const ValueKey('chest_lid')), findsNothing);
      expect(find.byKey(const ValueKey('chest_open_back')), findsOneWidget);

      // Advance to 2.55s -> first coins.wav.
      await tester.pump(const Duration(milliseconds: 300));
      expect(backend.played.where((a) => a == AudioAssets.coins).length, 1);

      // Advance to 3.30s -> second coins.wav and coin counter counting up.
      await tester.pump(const Duration(milliseconds: 750));
      expect(backend.played.where((a) => a == AudioAssets.coins).length, 2);

      // Finish animation -> counter reaches 200, "Open another" & "Done" shown (1 key left).
      await tester.pump(const Duration(milliseconds: 700));
      expect(
        find.descendant(of: find.byType(CoinChip), matching: find.text('200')),
        findsOneWidget,
      );
      expect(find.text('Open another'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);

      // Tap "Open another" -> resets chest back to closed.
      await tester.tap(find.text('Open another'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const ValueKey('chest_lid')), findsOneWidget);
      expect(find.byKey(const ValueKey('chest_open_back')), findsNothing);
      expect(find.text(AppStrings.collectLabel), findsOneWidget);

      // Backgrounding stops reward SFX immediately.
      backend.stopped.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(backend.stopped, contains(AudioAssets.keyUnlock));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('Reduce motion jumps straight to final open chest state', (
      WidgetTester tester,
    ) async {
      final backend = _RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      await audio.init(soundOn: true, musicOn: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(audio),
            initialProgressProvider.overrideWithValue(Progress(keys: 1, coins: 10)),
          ],
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: true),
              child: TreasureScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.text(AppStrings.collectLabel));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump();

      expect(find.byKey(const ValueKey('chest_open_back')), findsOneWidget);
      expect(find.byKey(const ValueKey('chest_lid')), findsNothing);
      expect(find.text('+150'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.text('Open another'), findsNothing);
      expect(
        find.descendant(of: find.byType(CoinChip), matching: find.text('160')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: find.byType(KeyChip), matching: find.text('0')),
        findsOneWidget,
      );
      expect(backend.played, isEmpty);
    });

    testWidgets('Sound off setting prevents chest reward sounds from playing', (
      WidgetTester tester,
    ) async {
      final backend = _RecordingSoundBackend();
      final audio = AudioService(backend: backend);
      await audio.init(soundOn: false, musicOn: false);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            audioServiceProvider.overrideWithValue(audio),
            initialProgressProvider.overrideWithValue(Progress(keys: 1, coins: 0)),
          ],
          child: const MaterialApp(home: TreasureScreen()),
        ),
      );
      await tester.pump();
      await tester.tap(find.text(AppStrings.collectLabel));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 2500));
      expect(backend.played, isEmpty);
    });

    testWidgets('WinDialog animates trophy only when animateTrophy is true and stops sound on dispose', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      var playCalls = 0;
      var stopCalls = 0;

      // First win / upgrade -> plays trophy sound & drops trophy from above.
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: WinDialog(
              animal: AnimalType.monkey,
              starsEarned: 3,
              coinsEarned: 600,
              bonusCoins: 500,
              masterTitle: 'Jungle Master',
              trophyEarned: TrophyTier.gold,
              animateTrophy: true,
              onPlayTrophySound: () => playCalls++,
              onStopSounds: () => stopCalls++,
              hasNextLevel: true,
            ),
          ),
        ),
      );
      expect(playCalls, 1);
      final dropAtStart = tester
          .widget<Transform>(find.byKey(const ValueKey('win_trophy_drop')))
          .transform
          .getTranslation()
          .y;
      expect(dropAtStart, lessThan(-100));

      await tester.pump(const Duration(milliseconds: 1200));
      final dropAfterLand = tester
          .widget<Transform>(find.byKey(const ValueKey('win_trophy_drop')))
          .transform
          .getTranslation()
          .y;
      expect(dropAfterLand, closeTo(0.0, 0.5));
      expect(find.text('Gold Player'), findsOneWidget);

      // Replay without upgrade -> static trophy, zero trophy sound.
      playCalls = 0;
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('replay_dialog'),
          home: WinDialog(
            animal: AnimalType.monkey,
            starsEarned: 2,
            coinsEarned: 0,
            noNewStars: true,
            masterTitle: 'Jungle Master',
            trophyEarned: TrophyTier.gold,
            animateTrophy: false,
            onPlayTrophySound: () => playCalls++,
            onStopSounds: () => stopCalls++,
            hasNextLevel: true,
          ),
        ),
      );
      await tester.pump();
      expect(playCalls, 0);
      expect(stopCalls, greaterThanOrEqualTo(1));
      final replayDrop = tester
          .widget<Transform>(find.byKey(const ValueKey('win_trophy_drop')))
          .transform
          .getTranslation()
          .y;
      expect(replayDrop, closeTo(0.0, 0.001));
    });

    testWidgets('TrophiesScreen pops slots in cleanly and shows instant state on reduce motion', (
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
            initialProgressProvider.overrideWithValue(
              Progress(
                highestUnlocked: 21,
                starsPerLevel: const {10: 3, 20: 2},
                trophies: const {10: 3, 20: 2},
              ),
            ),
          ],
          child: const MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(1.3),
                disableAnimations: true,
              ),
              child: TrophiesScreen(),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Jungle Master'), findsOneWidget);
      expect(find.text('Grand Champion'), findsOneWidget);
    });
  });
}
