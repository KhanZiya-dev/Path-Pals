import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/test_mode.dart';
import '../../core/constants/app_strings.dart';
import '../../game/engine/path_finder.dart';
import '../models/animal_type.dart';
import '../models/dress_up_item.dart';
import '../models/level_data.dart';
import '../models/progress.dart';
import '../models/tile_data.dart';
import '../models/world_info.dart';
import '../services/storage_service.dart';

/// Saved mid-level grid state for resuming after the app closes (F16 & TRD 4.8).
class LevelInProgress {
  const LevelInProgress({
    required this.levelId,
    required this.rotations,
    this.layoutHash,
    this.hintedRotations = const {},
    this.elapsedSeconds = 0,
  });

  factory LevelInProgress.fromJson(Map<String, dynamic> json) {
    final levelId = json['levelId'] as int;
    final rawRows = json['rotations'] as List<dynamic>;
    final rotations = rawRows
        .map(
          (row) => (row as List<dynamic>)
              .map((v) => ((v as int) % 4 + 4) % 4)
              .toList(growable: false),
        )
        .toList(growable: false);
    final layoutHash = json['layoutHash'] as String?;
    final rawHints = json['hintedRotations'];
    final hinted = <String, int>{};
    if (rawHints is Map) {
      for (final entry in rawHints.entries) {
        final rot = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (rot != null) {
          hinted[entry.key.toString()] = ((rot % 4) + 4) % 4;
        }
      }
    }
    final elapsedSeconds = math.max(0, (json['elapsedSeconds'] as int?) ?? 0);
    return LevelInProgress(
      levelId: levelId,
      rotations: rotations,
      layoutHash: layoutHash,
      hintedRotations: hinted,
      elapsedSeconds: elapsedSeconds,
    );
  }

  final int levelId;
  final List<List<int>> rotations;
  final String? layoutHash;
  final Map<String, int> hintedRotations;
  final int elapsedSeconds;

  /// Parses [hintedRotations] (`"row,col" -> rot`) into typed [GridPos] keys.
  Map<GridPos, int> get parsedHintedRotations {
    final result = <GridPos, int>{};
    for (final entry in hintedRotations.entries) {
      final parts = entry.key.split(',');
      if (parts.length != 2) continue;
      final r = int.tryParse(parts[0]);
      final c = int.tryParse(parts[1]);
      if (r != null && c != null) {
        result[GridPos(r, c)] = ((entry.value % 4) + 4) % 4;
      }
    }
    return result;
  }

  /// Returns true only if this saved mid-level state matches [level]'s current
  /// layout (so unchanged v1.1 levels keep their in-progress state while
  /// redesigned v2.0 levels clear theirs cleanly).
  bool matchesLevel(LevelData level) {
    if (levelId != level.id) return false;
    if (rotations.length != level.rows) return false;
    for (var r = 0; r < level.rows; r++) {
      if (rotations[r].length != level.cols) return false;
    }
    if (layoutHash != null) {
      return layoutHash == level.layoutHash;
    }
    // Pre-v2.0 saved state without layoutHash: keep only for untouched v1.1 levels.
    return level.schemaVersion == 1;
  }

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        if (layoutHash != null) 'layoutHash': layoutHash,
        'rotations': [
          for (final row in rotations) [for (final rot in row) rot],
        ],
        if (hintedRotations.isNotEmpty) 'hintedRotations': hintedRotations,
        if (elapsedSeconds > 0) 'elapsedSeconds': elapsedSeconds,
      };
}

/// Persists player progress, keys, dress-up items/outfits, and audio settings.
class ProgressRepository {
  ProgressRepository(this._storage);

  final StorageService _storage;

  /// True when underlying storage failed to initialize or read.
  bool get storageReadFailed => _storage.readFailed;

  Future<Progress> loadProgress() async {
    final starsJson = await _storage.getString(AppStrings.keyProgressStars);
    final highest = await _storage.getInt(AppStrings.keyHighestUnlocked);
    final coins = await _storage.getInt(AppStrings.keyCoins);
    final keys = await _storage.getInt(AppStrings.keyKeys);
    final ownedJson = await _storage.getString(AppStrings.keyOwnedItems);
    final outfitsJson = await _storage.getString(AppStrings.keyAnimalOutfits);
    final claimedJson =
        await _storage.getString(AppStrings.keyMasterRewardsClaimed);
    final keyLevelsClaimedJson =
        await _storage.getString(AppStrings.keyKeyLevelsClaimed);
    final unlockedWorldsJson =
        await _storage.getString(AppStrings.keyUnlockedWorlds);
    final trophiesJson = await _storage.getString(AppStrings.keyTrophies);
    final hintsUsedJson = await _storage.getString(AppStrings.keyHintsUsed);
    final soundOn = await _storage.getBool(AppStrings.keySoundOn);
    final musicOn = await _storage.getBool(AppStrings.keyMusicOn);
    final volume = await _storage.getDouble(AppStrings.keyVolume);

    final starsPerLevel = _decodeStarsMap(starsJson);
    final claimed = _decodeIntSet(claimedJson);
    final unlockedWorlds = <int>{0, ..._decodeIntSet(unlockedWorldsJson)};
    final trophies = Map<int, int>.from(_decodeStarsMap(trophiesJson));
    var nextCoins = math.max(0, coins ?? AppStrings.defaultCoins);
    var migrated = false;

    // One-time v2.0 migration: players who already passed a Master Level receive
    // its 500 coins and upgrade-only trophy once.
    for (final world in WorldInfo.allWorlds) {
      final mId = world.masterLevelId;
      final best = starsPerLevel[mId] ?? 0;
      if (best > 0) {
        final prevTrophy = trophies[mId] ?? 0;
        if (best > prevTrophy) {
          trophies[mId] = best;
          migrated = true;
        }
        if (claimed.add(mId)) {
          nextCoins += AppStrings.masterBonusCoins;
          migrated = true;
        }
      }
    }

    // Persist newly unlocked worlds so they never re-lock.
    final totalStars =
        starsPerLevel.values.fold<int>(0, (sum, value) => sum + value);
    for (final world in WorldInfo.allWorlds) {
      if (world.index == 0) continue;
      final prevMaster = world.previousMasterLevelId!;
      if (!unlockedWorlds.contains(world.index) &&
          (starsPerLevel[prevMaster] ?? 0) > 0 &&
          totalStars >= world.starsRequired) {
        unlockedWorlds.add(world.index);
        migrated = true;
      }
    }

    final loaded = Progress(
      highestUnlocked: (highest ?? 1).clamp(1, AppStrings.totalLevels),
      starsPerLevel: starsPerLevel,
      coins: nextCoins,
      keys: math.max(0, keys ?? 0),
      ownedItems: _decodeOwnedItems(ownedJson),
      outfits: _decodeOutfits(outfitsJson),
      masterRewardsClaimed: claimed,
      keyLevelsClaimed: _decodeIntSet(keyLevelsClaimedJson),
      unlockedWorlds: unlockedWorlds,
      trophies: trophies,
      hintsUsed: _decodeCountMap(hintsUsedJson),
      soundOn: soundOn ?? true,
      musicOn: musicOn ?? true,
      volume: (volume ?? AppStrings.defaultVolume).clamp(0.0, 1.0),
    );

    if (migrated && !_storage.readFailed) {
      await saveProgress(loaded);
    }
    return loaded;
  }

  Future<void> saveProgress(Progress progress) async {
    final encodedStars = jsonEncode({
      for (final entry in progress.starsPerLevel.entries)
        entry.key.toString(): entry.value,
    });
    final encodedTrophies = jsonEncode({
      for (final entry in progress.trophies.entries)
        entry.key.toString(): entry.value,
    });
    final encodedHintsUsed = jsonEncode({
      for (final entry in progress.hintsUsed.entries)
        entry.key.toString(): entry.value,
    });
    final encodedOutfits = jsonEncode({
      for (final animal in AnimalType.values)
        animal.name: progress.outfitFor(animal),
    });

    await _storage.setString(AppStrings.keyProgressStars, encodedStars);
    await _storage.setInt(
      AppStrings.keyHighestUnlocked,
      progress.highestUnlocked.clamp(1, AppStrings.totalLevels),
    );
    await _storage.setInt(AppStrings.keyCoins, math.max(0, progress.coins));
    await _storage.setInt(AppStrings.keyKeys, math.max(0, progress.keys));
    await _storage.setString(
      AppStrings.keyOwnedItems,
      jsonEncode(progress.ownedItems.toList(growable: false)),
    );
    await _storage.setString(AppStrings.keyAnimalOutfits, encodedOutfits);
    await _storage.setString(
      AppStrings.keyMasterRewardsClaimed,
      jsonEncode(progress.masterRewardsClaimed.toList(growable: false)),
    );
    await _storage.setString(
      AppStrings.keyKeyLevelsClaimed,
      jsonEncode(progress.keyLevelsClaimed.toList(growable: false)),
    );
    await _storage.setString(
      AppStrings.keyUnlockedWorlds,
      jsonEncode(progress.unlockedWorlds.toList(growable: false)),
    );
    await _storage.setString(AppStrings.keyTrophies, encodedTrophies);
    await _storage.setString(AppStrings.keyHintsUsed, encodedHintsUsed);
    await _storage.setBool(AppStrings.keySoundOn, progress.soundOn);
    await _storage.setBool(AppStrings.keyMusicOn, progress.musicOn);
    await _storage.setDouble(AppStrings.keyVolume, progress.volume.clamp(0.0, 1.0));
  }

  Future<void> saveSoundOn(bool value) =>
      _storage.setBool(AppStrings.keySoundOn, value);

  Future<void> saveMusicOn(bool value) =>
      _storage.setBool(AppStrings.keyMusicOn, value);

  Future<void> saveVolume(double value) =>
      _storage.setDouble(AppStrings.keyVolume, value.clamp(0.0, 1.0));

  /// Clears progress keys (`progress_stars`, `highest_unlocked`, `coins`, `keys`,
  /// `owned_items`, `animal_outfits`, `level_in_progress`) while preserving audio settings.
  Future<void> resetProgressOnly() async {
    await _storage.remove(AppStrings.keyProgressStars);
    await _storage.remove(AppStrings.keyHighestUnlocked);
    await _storage.remove(AppStrings.keyCoins);
    await _storage.remove(AppStrings.keyKeys);
    await _storage.remove(AppStrings.keyOwnedItems);
    await _storage.remove(AppStrings.keyAnimalOutfits);
    await _storage.remove(AppStrings.keyMasterRewardsClaimed);
    await _storage.remove(AppStrings.keyKeyLevelsClaimed);
    await _storage.remove(AppStrings.keyUnlockedWorlds);
    await _storage.remove(AppStrings.keyTrophies);
    await _storage.remove(AppStrings.keyHintsUsed);
    await _storage.remove(AppStrings.keyLevelInProgress);
  }

  Future<void> saveLevelInProgress(LevelInProgress data) => _storage.setString(
        AppStrings.keyLevelInProgress,
        jsonEncode(data.toJson()),
      );

  Future<LevelInProgress?> loadLevelInProgress() async {
    final raw = await _storage.getString(AppStrings.keyLevelInProgress);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return LevelInProgress.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearLevelInProgress() =>
      _storage.remove(AppStrings.keyLevelInProgress);

  static Map<int, int> _decodeStarsMap(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) return const {};
      final result = <int, int>{};
      for (final entry in decoded.entries) {
        final key = int.tryParse(entry.key.toString());
        final value = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (key != null && value != null) {
          result[key] = value.clamp(0, 3);
        }
      }
      return result;
    } catch (_) {
      return const {};
    }
  }

  static Map<int, int> _decodeCountMap(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return <int, int>{};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) return <int, int>{};
      final result = <int, int>{};
      for (final entry in decoded.entries) {
        final key = int.tryParse(entry.key.toString());
        final value = entry.value is int
            ? entry.value as int
            : int.tryParse(entry.value.toString());
        if (key != null && value != null && value >= 0) {
          result[key] = value;
        }
      }
      return result;
    } catch (_) {
      return <int, int>{};
    }
  }

  static Set<int> _decodeIntSet(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return <int>{};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return <int>{};
      final result = <int>{};
      for (final item in decoded) {
        final parsed = item is int ? item : int.tryParse(item.toString());
        if (parsed != null) result.add(parsed);
      }
      return result;
    } catch (_) {
      return <int>{};
    }
  }

  static Set<String> _decodeOwnedItems(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! List) return const {};
      return decoded.map((e) => e.toString()).toSet();
    } catch (_) {
      return const {};
    }
  }

  static Map<AnimalType, List<String>> _decodeOutfits(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return const {};
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map) return const {};
      final result = <AnimalType, List<String>>{};
      for (final animal in AnimalType.values) {
        final rawList = decoded[animal.name];
        if (rawList is List) {
          result[animal] = rawList.map((e) => e.toString()).toList();
        }
      }
      return result;
    } catch (_) {
      return const {};
    }
  }
}

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService();
});

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(ref.watch(storageServiceProvider));
});

/// Optional preloaded progress supplied at startup in `main.dart`.
final initialProgressProvider = Provider<Progress?>((ref) => null);

class StorageReadFailedNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(progressRepositoryProvider).storageReadFailed;

  void setFailed(bool value) {
    if (state != value) state = value;
  }
}

/// True when loading saved progress from device storage failed (UX 6.4).
final storageReadFailedProvider =
    NotifierProvider<StorageReadFailedNotifier, bool>(
  StorageReadFailedNotifier.new,
);

class ProgressNotifier extends Notifier<Progress> {
  Future<void>? _hydrationFuture;
  bool _hydrated = false;

  @override
  Progress build() {
    final preloaded = ref.watch(initialProgressProvider);
    if (preloaded != null) {
      _hydrated = true;
      _hydrationFuture = null;
      return preloaded;
    }
    if (!_hydrated) {
      _hydrated = true;
      _hydrationFuture = _hydrateFromStorage();
    }
    return Progress();
  }

  Future<void> _hydrateFromStorage() async {
    final repo = ref.read(progressRepositoryProvider);
    final loaded = await repo.loadProgress();
    if (!ref.mounted) return;
    if (repo.storageReadFailed) {
      ref.read(storageReadFailedProvider.notifier).setFailed(true);
    }
    state = loaded;
  }

  Future<void> _ensureHydrated() async {
    final pending = _hydrationFuture;
    if (pending != null) {
      await pending;
    }
  }

  /// Completes [levelId], awarding PRD 3.10 coins (20/new star, +40 first 3★,
  /// +500 first Master clear) and timed keys once per key level.
  /// Returns the number of keys awarded on this completion.
  Future<int> completeLevel({
    required int levelId,
    required int starsEarned,
    int? coinsEarned,
    int? elapsedSeconds,
    int keysEarned = 0,
  }) async {
    await _ensureHydrated();
    // Playing in test-unlock mode must never mutate saved progress or clear
    // the player's real in-progress level.
    if (!kReleaseMode && ref.read(testUnlockProvider)) return 0;
    final prevStars = state.starsPerLevel[levelId] ?? 0;
    final clampedEarned = starsEarned.clamp(0, 3);
    final nextStars = math.max(prevStars, clampedEarned);
    final starCoins = PathFinder.computeNewStarCoins(
      previousBestStars: prevStars,
      starsEarned: clampedEarned,
    );
    final updatedMap = Map<int, int>.from(state.starsPerLevel)
      ..[levelId] = nextStars;
    final nextUnlocked =
        levelId + 1 > state.highestUnlocked && levelId < AppStrings.totalLevels
            ? levelId + 1
            : state.highestUnlocked;

    final nextClaimed = Set<int>.from(state.masterRewardsClaimed);
    final nextTrophies = Map<int, int>.from(state.trophies);
    var bonusCoins = 0;

    if (WorldInfo.isMasterLevel(levelId)) {
      final prevRank = nextTrophies[levelId] ?? 0;
      nextTrophies[levelId] = math.max(prevRank, nextStars);
      if (nextClaimed.add(levelId)) {
        bonusCoins = AppStrings.masterBonusCoins;
      }
    }

    // PRD 3.9: keys ONLY on levels 5, 10, ..., 60, once per level, within time limit.
    final nextKeyClaimed = Set<int>.from(state.keyLevelsClaimed);
    var awardedKeys = 0;
    final keyRule = KeyLevelRule.forLevel(levelId);
    if (keyRule != null &&
        !nextKeyClaimed.contains(levelId) &&
        elapsedSeconds != null &&
        elapsedSeconds <= keyRule.timeLimitSeconds) {
      awardedKeys = keyRule.keys;
      nextKeyClaimed.add(levelId);
    }

    final totalStars =
        updatedMap.values.fold<int>(0, (sum, value) => sum + value);
    final nextUnlockedWorlds = Set<int>.from(state.unlockedWorlds);
    for (final world in WorldInfo.allWorlds) {
      if (world.index == 0) continue;
      final prevMaster = world.previousMasterLevelId!;
      if ((updatedMap[prevMaster] ?? 0) > 0 &&
          totalStars >= world.starsRequired) {
        nextUnlockedWorlds.add(world.index);
      }
    }

    state = state.copyWith(
      highestUnlocked: nextUnlocked,
      starsPerLevel: updatedMap,
      coins: state.coins + starCoins + bonusCoins,
      keys: state.keys + awardedKeys,
      masterRewardsClaimed: nextClaimed,
      keyLevelsClaimed: nextKeyClaimed,
      unlockedWorlds: nextUnlockedWorlds,
      trophies: nextTrophies,
    );
    await ref.read(progressRepositoryProvider).saveProgress(state);
    await ref.read(progressRepositoryProvider).clearLevelInProgress();
    return awardedKeys;
  }

  Future<bool> spendCoins(int amount) async {
    await _ensureHydrated();
    if (amount <= 0) return true;
    if (state.coins < amount) return false;
    state = state.copyWith(coins: state.coins - amount);
    await ref.read(progressRepositoryProvider).saveProgress(state);
    return true;
  }

  /// Records a hint usage (spec 3.8) and deducts [coinCost] if paid.
  /// Saves `coins` and `hintsUsed` immediately; never mutates real progress
  /// when `TEST_UNLOCK` mode is active.
  Future<bool> recordHintUsed({
    required int levelId,
    int coinCost = 0,
  }) async {
    await _ensureHydrated();
    if (!kReleaseMode && ref.read(testUnlockProvider)) return true;
    if (coinCost > 0 && state.coins < coinCost) return false;
    final nextHints = Map<int, int>.from(state.hintsUsed);
    nextHints[levelId] = (nextHints[levelId] ?? 0) + 1;
    state = state.copyWith(
      coins: state.coins - math.max(0, coinCost),
      hintsUsed: nextHints,
    );
    await ref.read(progressRepositoryProvider).saveProgress(state);
    return true;
  }

  /// Opens a treasure chest (`3 keys -> +20 coins`).
  Future<bool> openTreasureChest() async {
    await _ensureHydrated();
    if (state.keys < AppStrings.treasureKeyCost) return false;
    state = state.copyWith(
      keys: state.keys - AppStrings.treasureKeyCost,
      coins: state.coins + AppStrings.treasureRewardCoins,
    );
    await ref.read(progressRepositoryProvider).saveProgress(state);
    return true;
  }

  /// Buys (if unowned), wears, or removes an accessory item per Screen 09 rules.
  /// Returns `false` if unowned and player has fewer coins than `item.price`.
  Future<bool> buyOrToggleOutfitItem({
    required AnimalType animal,
    required DressUpItem item,
  }) async {
    await _ensureHydrated();
    final owned = Set<String>.from(state.ownedItems);
    final isOwned = owned.contains(item.name);
    var nextCoins = state.coins;

    if (!isOwned) {
      if (nextCoins < item.price) return false;
      nextCoins -= item.price;
      owned.add(item.name);
    }

    final currentWorn = List<String>.from(state.outfitFor(animal));
    final isWorn = currentWorn.contains(item.name);
    final updatedWorn = currentWorn.where((name) {
      if (name == item.name) return false;
      if (item.isHeadwear) {
        final existing = DressUpItem.byName(name);
        if (existing != null && existing.isHeadwear) return false;
      }
      return true;
    }).toList();

    if (!isWorn) {
      updatedWorn.add(item.name);
    }

    final nextOutfits = Map<AnimalType, List<String>>.from(state.outfits)
      ..[animal] = updatedWorn;

    state = state.copyWith(
      coins: nextCoins,
      ownedItems: owned,
      outfits: nextOutfits,
    );
    await ref.read(progressRepositoryProvider).saveProgress(state);
    return true;
  }

  Future<void> toggleSound(bool value) async {
    await _ensureHydrated();
    state = state.copyWith(soundOn: value);
    await ref.read(progressRepositoryProvider).saveSoundOn(value);
  }

  Future<void> toggleMusic(bool value) async {
    await _ensureHydrated();
    state = state.copyWith(musicOn: value);
    await ref.read(progressRepositoryProvider).saveMusicOn(value);
  }

  Future<void> setVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0).toDouble();
    await _ensureHydrated();
    state = state.copyWith(volume: clamped);
    await ref.read(progressRepositoryProvider).saveVolume(clamped);
  }

  Future<void> resetProgress() async {
    await _ensureHydrated();
    state = state.resetProgressOnly();
    await ref.read(progressRepositoryProvider).resetProgressOnly();
  }
}

final progressProvider = NotifierProvider<ProgressNotifier, Progress>(
  ProgressNotifier.new,
);
