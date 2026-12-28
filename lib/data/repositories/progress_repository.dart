import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../models/animal_type.dart';
import '../models/dress_up_item.dart';
import '../models/progress.dart';
import '../services/storage_service.dart';

/// Saved mid-level grid state for resuming after the app closes (F16 & TRD 4.8).
class LevelInProgress {
  const LevelInProgress({
    required this.levelId,
    required this.rotations,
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
    return LevelInProgress(levelId: levelId, rotations: rotations);
  }

  final int levelId;
  final List<List<int>> rotations;

  Map<String, dynamic> toJson() => {
        'levelId': levelId,
        'rotations': [
          for (final row in rotations) [for (final rot in row) rot],
        ],
      };
}

/// Persists player progress, keys, dress-up items/outfits, and audio settings.
class ProgressRepository {
  ProgressRepository(this._storage);

  final StorageService _storage;

  Future<Progress> loadProgress() async {
    final starsJson = await _storage.getString(AppStrings.keyProgressStars);
    final highest = await _storage.getInt(AppStrings.keyHighestUnlocked);
    final coins = await _storage.getInt(AppStrings.keyCoins);
    final keys = await _storage.getInt(AppStrings.keyKeys);
    final ownedJson = await _storage.getString(AppStrings.keyOwnedItems);
    final outfitsJson = await _storage.getString(AppStrings.keyAnimalOutfits);
    final soundOn = await _storage.getBool(AppStrings.keySoundOn);
    final musicOn = await _storage.getBool(AppStrings.keyMusicOn);
    final volume = await _storage.getDouble(AppStrings.keyVolume);

    return Progress(
      highestUnlocked: (highest ?? 1).clamp(1, AppStrings.totalLevels),
      starsPerLevel: _decodeStarsMap(starsJson),
      coins: math.max(0, coins ?? AppStrings.defaultCoins),
      keys: math.max(0, keys ?? 0),
      ownedItems: _decodeOwnedItems(ownedJson),
      outfits: _decodeOutfits(outfitsJson),
      soundOn: soundOn ?? true,
      musicOn: musicOn ?? true,
      volume: (volume ?? AppStrings.defaultVolume).clamp(0.0, 1.0),
    );
  }

  Future<void> saveProgress(Progress progress) async {
    final encodedStars = jsonEncode({
      for (final entry in progress.starsPerLevel.entries)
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
    state = loaded;
  }

  Future<void> _ensureHydrated() async {
    final pending = _hydrationFuture;
    if (pending != null) {
      await pending;
    }
  }

  Future<void> completeLevel({
    required int levelId,
    required int starsEarned,
    required int coinsEarned,
    int keysEarned = 1,
  }) async {
    await _ensureHydrated();
    final prevStars = state.starsPerLevel[levelId] ?? 0;
    final nextStars = math.max(prevStars, starsEarned.clamp(1, 3));
    final updatedMap = Map<int, int>.from(state.starsPerLevel)
      ..[levelId] = nextStars;
    final nextUnlocked =
        levelId + 1 > state.highestUnlocked && levelId < AppStrings.totalLevels
            ? levelId + 1
            : state.highestUnlocked;

    state = state.copyWith(
      highestUnlocked: nextUnlocked,
      starsPerLevel: updatedMap,
      coins: state.coins + coinsEarned,
      keys: state.keys + math.max(0, keysEarned),
    );
    await ref.read(progressRepositoryProvider).saveProgress(state);
    await ref.read(progressRepositoryProvider).clearLevelInProgress();
  }

  Future<bool> spendCoins(int amount) async {
    await _ensureHydrated();
    if (amount <= 0) return true;
    if (state.coins < amount) return false;
    state = state.copyWith(coins: state.coins - amount);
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
