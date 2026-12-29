import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:path_pals/core/constants/app_strings.dart';
import 'package:path_pals/data/models/animal_type.dart';
import 'package:path_pals/data/models/dress_up_item.dart';
import 'package:path_pals/data/models/level_data.dart';
import 'package:path_pals/data/models/progress.dart';
import 'package:path_pals/data/models/tile_data.dart';
import 'package:path_pals/data/repositories/progress_repository.dart';
import 'package:path_pals/data/services/audio_service.dart';
import 'package:path_pals/data/services/storage_service.dart';

class _RecordingSoundBackend implements SoundBackend {
  final List<String> preloaded = [];
  final List<String> sfxPlayed = [];
  final List<double> sfxVolumes = [];
  final List<double> musicVolumesSet = [];
  int startMusicCalls = 0;
  int pauseMusicCalls = 0;
  int resumeMusicCalls = 0;
  int stopMusicCalls = 0;
  bool disposed = false;

  @override
  Future<void> preload(List<String> assets) async {
    preloaded.addAll(assets);
  }

  @override
  Future<void> playSfx(String asset, {double volume = 1.0}) async {
    sfxPlayed.add(asset);
    sfxVolumes.add(volume);
  }

  @override
  Future<void> stopSfx(String asset) async {}

  @override
  Future<bool> startMusic(String asset, {double volume = 0.25}) async {
    startMusicCalls++;
    musicVolumesSet.add(volume);
    return true;
  }

  @override
  Future<void> setMusicVolume(double volume) async {
    musicVolumesSet.add(volume);
  }

  @override
  Future<void> pauseMusic() async {
    pauseMusicCalls++;
  }

  @override
  Future<void> resumeMusic() async {
    resumeMusicCalls++;
  }

  @override
  Future<void> stopMusic() async {
    stopMusicCalls++;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
  }
}

void main() {
  group('StorageService & ProgressRepository', () {
    test('loads defaults on fresh storage and persists progress across restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final storage1 = await StorageService.create();
      final container1 = ProviderContainer(
        overrides: [storageServiceProvider.overrideWithValue(storage1)],
      );
      addTearDown(container1.dispose);

      // Hydrate initial defaults
      final initial = await ProgressRepository(storage1).loadProgress();
      expect(initial.highestUnlocked, 1);
      expect(initial.starsPerLevel, isEmpty);
      expect(initial.coins, AppStrings.defaultCoins);
      expect(initial.soundOn, isTrue);
      expect(initial.musicOn, isTrue);
      expect(initial.volume, AppStrings.defaultVolume);

      await container1.read(progressProvider.notifier).completeLevel(
            levelId: 1,
            starsEarned: 1,
          );
      await container1.read(progressProvider.notifier).completeLevel(
            levelId: 2,
            starsEarned: 2,
          );
      await container1.read(progressProvider.notifier).toggleSound(false);
      await container1.read(progressProvider.notifier).setVolume(0.45);

      // Normal levels 1 and 2 award 0 keys under PRD 3.9.
      expect(container1.read(progressProvider).keys, 0);

      // Save mid-level progress (F16 & TRD 4.8).
      final repo1 = ProgressRepository(storage1);
      await repo1.saveLevelInProgress(
        const LevelInProgress(
          levelId: 3,
          rotations: [
            [0, 2, 1, 0],
            [1, 0, 3, 0],
            [0, 0, 1, 3],
          ],
        ),
      );

      // Verify exact TRD 4.8 keys + volume written to SharedPreferences (20 + 40 = 60).
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt(AppStrings.keyHighestUnlocked), 3);
      expect(prefs.getInt(AppStrings.keyCoins), 60);
      expect(prefs.getBool(AppStrings.keySoundOn), isFalse);
      expect(prefs.getBool(AppStrings.keyMusicOn), isTrue);
      expect(prefs.getDouble(AppStrings.keyVolume), closeTo(0.45, 0.001));
      expect(prefs.getString(AppStrings.keyProgressStars), contains('"1":1'));
      expect(prefs.getString(AppStrings.keyLevelInProgress), contains('"levelId":3'));

      // Spending more than available fails cleanly without going negative.
      final overspend = await container1.read(progressProvider.notifier).spendCoins(100);
      expect(overspend, isFalse);

      // Open treasure chest fails with 0 keys, succeeds once L5 awards 1 key within 60s.
      expect(await container1.read(progressProvider.notifier).openTreasureChest(), isFalse);
      await container1.read(progressProvider.notifier).completeLevel(
            levelId: 3,
            starsEarned: 3,
          );
      expect(container1.read(progressProvider).keys, 0);
      await container1.read(progressProvider.notifier).completeLevel(
            levelId: 5,
            starsEarned: 3,
            elapsedSeconds: 45,
          );
      expect(container1.read(progressProvider).keys, 1);
      expect(await container1.read(progressProvider.notifier).openTreasureChest(), isTrue);
      expect(container1.read(progressProvider).keys, 0);
      expect(container1.read(progressProvider).coins, 410); // 20 + 40 + 100 + 100 + 150 chest

      // Simulate cold app restart reading from storage.
      final storage2 = await StorageService.create();
      final repo2 = ProgressRepository(storage2);
      final reloaded = await repo2.loadProgress();
      expect(reloaded.highestUnlocked, 6);
      expect(reloaded.starsPerLevel, const {1: 1, 2: 2, 3: 3, 5: 3});
      expect(reloaded.coins, 410);
      expect(reloaded.keys, 0);
      expect(reloaded.hasClaimedKeyLevel(5), isTrue);
      expect(reloaded.soundOn, isFalse);
      expect(reloaded.musicOn, isTrue);
      expect(reloaded.volume, closeTo(0.45, 0.001));
      final savedLevel = await repo2.loadLevelInProgress();
      expect(savedLevel, isNull); // cleared on level 3 completion

      // Reset clears progress keys + keys/items/outfits while preserving audio settings.
      await container1.read(progressProvider.notifier).resetProgress();
      final afterReset = await repo2.loadProgress();
      expect(afterReset.highestUnlocked, 1);
      expect(afterReset.starsPerLevel, isEmpty);
      expect(afterReset.coins, AppStrings.defaultCoins);
      expect(afterReset.keys, 0);
      expect(afterReset.ownedItems, isEmpty);
      expect(
        afterReset.outfits.values.every((list) => list.isEmpty),
        isTrue,
      );
      expect(afterReset.soundOn, isFalse);
      expect(afterReset.musicOn, isTrue);
      expect(afterReset.volume, closeTo(0.45, 0.001));
      expect(await repo2.loadLevelInProgress(), isNull);
    });

    test('dress-up shop enforces prices, headwear swaps, and accessory stacking', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final container = ProviderContainer(
        overrides: [
          storageServiceProvider.overrideWithValue(storage),
          initialProgressProvider.overrideWithValue(Progress(coins: 2500)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(progressProvider.notifier);
      final flower = DressUpItem.byName('Flower')!; // 100 head
      final cap = DressUpItem.byName('Cap')!; // 1500 head
      final glasses = DressUpItem.byName('Glasses')!; // 700 face
      final crown = DressUpItem.byName('Crown')!; // 3000 head

      expect(await notifier.buyOrToggleOutfitItem(animal: AnimalType.monkey, item: flower), isTrue);
      expect(await notifier.buyOrToggleOutfitItem(animal: AnimalType.monkey, item: glasses), isTrue);
      expect(container.read(progressProvider).coins, 1700);
      expect(
        container.read(progressProvider).outfitFor(AnimalType.monkey),
        containsAll(['Flower', 'Glasses']),
      );

      // Buying Cap replaces Flower on head slot while keeping Glasses.
      expect(await notifier.buyOrToggleOutfitItem(animal: AnimalType.monkey, item: cap), isTrue);
      expect(container.read(progressProvider).coins, 200);
      expect(
        container.read(progressProvider).outfitFor(AnimalType.monkey),
        unorderedEquals(['Glasses', 'Cap']),
      );

      // Crown costs 3000 (> 200 remaining) -> returns false cleanly.
      expect(await notifier.buyOrToggleOutfitItem(animal: AnimalType.monkey, item: crown), isFalse);
      expect(container.read(progressProvider).coins, 200);

      // Toggle off owned Cap cleanly without charging coins.
      expect(await notifier.buyOrToggleOutfitItem(animal: AnimalType.monkey, item: cap), isTrue);
      expect(container.read(progressProvider).outfitFor(AnimalType.monkey), ['Glasses']);
      expect(container.read(progressProvider).coins, 200);

      // Verify persistence across reload.
      final reloaded = await ProgressRepository(storage).loadProgress();
      expect(reloaded.ownedItems, containsAll(['Flower', 'Glasses', 'Cap']));
      expect(reloaded.outfitFor(AnimalType.monkey), ['Glasses']);
    });

    test('handles corrupt JSON and storage read failures gracefully without crashing', () async {
      SharedPreferences.setMockInitialValues({
        AppStrings.keyProgressStars: '{corrupt-json',
        AppStrings.keyHighestUnlocked: 999,
        AppStrings.keyCoins: -25,
      });
      final storage = await StorageService.create();
      final loaded = await ProgressRepository(storage).loadProgress();
      expect(loaded.starsPerLevel, isEmpty);
      expect(loaded.highestUnlocked, AppStrings.totalLevels);
      expect(loaded.coins, 0);

      // Simulated storage failure falls back to defaults and in-memory writes.
      final failingStorage = StorageService.failing();
      final repo = ProgressRepository(failingStorage);
      final defaults = await repo.loadProgress();
      expect(defaults, Progress());

      await repo.saveProgress(
        Progress(highestUnlocked: 4, starsPerLevel: const {1: 3}, coins: 25),
      );
      final inMemory = await repo.loadProgress();
      expect(inMemory.highestUnlocked, 4);
      expect(inMemory.coins, 25);
    });

    test('clearing device app data restarts all 15 levels from zero', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.create();
      final repo = ProgressRepository(storage);

      // Save full progression across multiple levels.
      await repo.saveProgress(
        Progress(
          highestUnlocked: 15,
          starsPerLevel: const {1: 3, 2: 2, 10: 3, 15: 3},
          coins: 350,
          soundOn: false,
          musicOn: false,
        ),
      );
      final saved = await repo.loadProgress();
      expect(saved.highestUnlocked, 15);
      // Level 10 was already passed without masterRewardsClaimed -> +500 once.
      expect(saved.coins, 850);
      expect(saved.masterRewardsClaimed, contains(10));
      expect(saved.trophyForMaster(10), isNotNull);
      expect((await repo.loadProgress()).coins, 850);

      // Simulate OS "Clear Data" wiping local storage completely.
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();

      final freshStorage = await StorageService.create();
      final afterClear = await ProgressRepository(freshStorage).loadProgress();
      expect(afterClear.highestUnlocked, 1);
      expect(afterClear.coins, AppStrings.defaultCoins);
      expect(afterClear.starsPerLevel, isEmpty);
      for (var id = 1; id <= 15; id++) {
        expect(afterClear.isLevelUnlocked(id), id == 1);
        expect(afterClear.starsForLevel(id), 0);
      }
      expect(afterClear.soundOn, isTrue);
      expect(afterClear.musicOn, isTrue);
    });

    test('LevelInProgress clears only when level layout changed', () {
      LevelData makeLevel({required int schemaVersion, required TileType mid}) {
        return LevelData(
          schemaVersion: schemaVersion,
          id: 2,
          animal: AnimalType.monkey,
          rows: 1,
          cols: 3,
          grid: [
            [
              const TileData(type: TileType.start, rotation: 0),
              TileData(type: mid, rotation: 0),
              const TileData(type: TileType.goal, rotation: 3),
            ],
          ],
        );
      }

      final v1Level = makeLevel(schemaVersion: 1, mid: TileType.straight);
      final v2SameShape = makeLevel(schemaVersion: 2, mid: TileType.straight);
      final v2Different = makeLevel(schemaVersion: 2, mid: TileType.corner);

      // Legacy saved state without layoutHash stays for untouched v1 levels,
      // and clears for migrated v2 levels.
      const legacySaved = LevelInProgress(
        levelId: 2,
        rotations: [
          [0, 1, 3],
        ],
      );
      expect(legacySaved.matchesLevel(v1Level), isTrue);
      expect(legacySaved.matchesLevel(v2SameShape), isFalse);

      // Saved state with layoutHash keeps only matching layoutHash.
      final hashedSaved = LevelInProgress(
        levelId: 2,
        layoutHash: v2SameShape.layoutHash,
        rotations: const [
          [0, 1, 3],
        ],
      );
      expect(hashedSaved.matchesLevel(v2SameShape), isTrue);
      expect(hashedSaved.matchesLevel(v2Different), isFalse);
    });
  });

  group('AudioService', () {
    test('preloads all assets, respects sound/music toggles, and pauses in background', () async {
      final backend = _RecordingSoundBackend();
      final audio = AudioService(backend: backend);

      await audio.init(soundOn: true, musicOn: true);
      expect(backend.preloaded, AudioAssets.all);
      expect(backend.startMusicCalls, 1);
      expect(audio.isMusicPlaying, isTrue);

      audio.playTileTap();
      audio.playWalkStep();
      audio.playStarCollect();
      audio.playSuccess();
      audio.playFail(isSplash: false);
      audio.playFail(isSplash: true);

      expect(backend.sfxPlayed, [
        AudioAssets.tileTap,
        AudioAssets.walkStep,
        AudioAssets.starCollect,
        AudioAssets.winJingle,
        AudioAssets.failBoing,
        AudioAssets.failSplash,
      ]);

      // Background lifecycle pauses music; resume restarts it.
      await audio.handleLifecycleState(AppLifecycleState.paused);
      expect(backend.pauseMusicCalls, 1);
      expect(audio.isMusicPlaying, isFalse);

      await audio.handleLifecycleState(AppLifecycleState.resumed);
      expect(backend.resumeMusicCalls, 1);
      expect(audio.isMusicPlaying, isTrue);

      // Live volume scaling affects both music and SFX.
      audio.setVolume(0.5);
      expect(audio.volume, closeTo(0.5, 0.001));
      expect(backend.musicVolumesSet.last, closeTo(0.125, 0.001));
      audio.playTileTap();
      expect(backend.sfxVolumes.last, closeTo(0.4, 0.001));

      // Turning sound and music off stops music and mutes SFX.
      await audio.updateSettings(soundOn: false, musicOn: false);
      expect(backend.stopMusicCalls, 1);
      expect(audio.isMusicPlaying, isFalse);

      final sfxCountBefore = backend.sfxPlayed.length;
      audio.playTileTap();
      expect(backend.sfxPlayed.length, sfxCountBefore);

      // Returning to foreground with musicOff does not resume music.
      await audio.handleLifecycleState(AppLifecycleState.paused);
      await audio.handleLifecycleState(AppLifecycleState.resumed);
      expect(backend.resumeMusicCalls, 1);

      await audio.dispose();
      expect(backend.disposed, isTrue);
    });

    test('SFX audio context uses AndroidAudioFocus.none so clicks never pause BGM', () {
      expect(
        AudioPlayersBackend.sfxAudioContext.android.audioFocus,
        AndroidAudioFocus.none,
      );
      expect(
        AudioPlayersBackend.bgmAudioContext.android.audioFocus,
        AndroidAudioFocus.gain,
      );
    });
  });
}
