import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import 'animal_type.dart';
import 'world_info.dart';

/// Persisted player progress, keys, trophies, world unlocks, outfits, and audio settings.
@immutable
class Progress {
  Progress({
    this.highestUnlocked = 1,
    Map<int, int> starsPerLevel = const {},
    this.coins = AppStrings.defaultCoins,
    this.keys = 0,
    Set<String> ownedItems = const {},
    Map<AnimalType, List<String>> outfits = const {},
    Set<int> masterRewardsClaimed = const {},
    Set<int> keyLevelsClaimed = const {},
    Set<int> unlockedWorlds = const {0},
    Map<int, int> trophies = const {},
    Map<int, int> hintsUsed = const {},
    this.soundOn = true,
    this.musicOn = true,
    double volume = AppStrings.defaultVolume,
  })  : starsPerLevel = Map<int, int>.unmodifiable(starsPerLevel),
        ownedItems = Set<String>.unmodifiable(ownedItems),
        outfits = Map<AnimalType, List<String>>.unmodifiable({
          for (final animal in AnimalType.values)
            animal: List<String>.unmodifiable(
              outfits[animal] ?? const <String>[],
            ),
        }),
        masterRewardsClaimed = Set<int>.unmodifiable(masterRewardsClaimed),
        keyLevelsClaimed = Set<int>.unmodifiable(keyLevelsClaimed),
        unlockedWorlds = Set<int>.unmodifiable({0, ...unlockedWorlds}),
        trophies = Map<int, int>.unmodifiable(trophies),
        hintsUsed = Map<int, int>.unmodifiable(hintsUsed),
        volume = volume.clamp(0.0, 1.0).toDouble();

  final int highestUnlocked;
  final Map<int, int> starsPerLevel;
  final int coins;
  final int keys;
  final Set<String> ownedItems;
  final Map<AnimalType, List<String>> outfits;
  final Set<int> masterRewardsClaimed;
  final Set<int> keyLevelsClaimed;
  final Set<int> unlockedWorlds;
  final Map<int, int> trophies;
  final Map<int, int> hintsUsed;
  final bool soundOn;
  final bool musicOn;
  final double volume;

  bool hasClaimedKeyLevel(int levelId) => keyLevelsClaimed.contains(levelId);

  int hintsUsedForLevel(int levelId) => hintsUsed[levelId] ?? 0;

  int freeHintsLeftForLevel(int levelId) => math.max(
        0,
        AppStrings.freeHintsForLevel(levelId) - hintsUsedForLevel(levelId),
      );

  int starsForLevel(int levelId) => starsPerLevel[levelId] ?? 0;

  bool isLevelUnlocked(int levelId) => levelId <= highestUnlocked;

  /// Returns upgrade-only trophy rank (`1..3`) earned on a Master Level (`10, 20..60`).
  TrophyTier? trophyForMaster(int masterLevelId) {
    final stored = trophies[masterLevelId] ?? 0;
    final fromStars = starsForLevel(masterLevelId);
    return TrophyTier.fromStars(math.max(stored, fromStars));
  }

  /// Overall Home title averaged across won trophies (`2.5+ Gold`, `1.5+ Silver`, else `Bronze`).
  /// Returns `null` before the first trophy.
  TrophyTier? get overallTitle {
    final ranks = <int>[];
    for (final world in WorldInfo.allWorlds) {
      final tier = trophyForMaster(world.masterLevelId);
      if (tier != null) ranks.add(tier.rank);
    }
    return TrophyTier.overallFromRanks(ranks);
  }

  /// Checks whether [world] is unlocked (persisted in [unlockedWorlds] so it never re-locks).
  bool isWorldUnlocked(WorldInfo world) {
    if (world.index == 0 || unlockedWorlds.contains(world.index)) return true;
    final prevMaster = world.previousMasterLevelId;
    final prevPassed = prevMaster == null || starsForLevel(prevMaster) > 0;
    return prevPassed && totalStars >= world.starsRequired;
  }

  int starsNeededForWorld(WorldInfo world) {
    if (isWorldUnlocked(world)) return 0;
    return math.max(0, world.starsRequired - totalStars);
  }

  bool isLevelPlayable(int levelId) =>
      isLevelUnlocked(levelId) && isWorldUnlocked(WorldInfo.forLevel(levelId));

  List<String> outfitFor(AnimalType animal) =>
      outfits[animal] ?? const <String>[];

  int get totalStars =>
      starsPerLevel.values.fold<int>(0, (sum, value) => sum + value);

  Progress copyWith({
    int? highestUnlocked,
    Map<int, int>? starsPerLevel,
    int? coins,
    int? keys,
    Set<String>? ownedItems,
    Map<AnimalType, List<String>>? outfits,
    Set<int>? masterRewardsClaimed,
    Set<int>? keyLevelsClaimed,
    Set<int>? unlockedWorlds,
    Map<int, int>? trophies,
    Map<int, int>? hintsUsed,
    bool? soundOn,
    bool? musicOn,
    double? volume,
  }) {
    return Progress(
      highestUnlocked: highestUnlocked ?? this.highestUnlocked,
      starsPerLevel: starsPerLevel ?? this.starsPerLevel,
      coins: coins ?? this.coins,
      keys: keys ?? this.keys,
      ownedItems: ownedItems ?? this.ownedItems,
      outfits: outfits ?? this.outfits,
      masterRewardsClaimed: masterRewardsClaimed ?? this.masterRewardsClaimed,
      keyLevelsClaimed: keyLevelsClaimed ?? this.keyLevelsClaimed,
      unlockedWorlds: unlockedWorlds ?? this.unlockedWorlds,
      trophies: trophies ?? this.trophies,
      hintsUsed: hintsUsed ?? this.hintsUsed,
      soundOn: soundOn ?? this.soundOn,
      musicOn: musicOn ?? this.musicOn,
      volume: volume ?? this.volume,
    );
  }

  /// Clears stars, coins, keys, hint counts, trophies, claimed rewards, world locks,
  /// outfits, and unlocked levels while preserving audio settings.
  Progress resetProgressOnly() {
    return Progress(
      highestUnlocked: 1,
      starsPerLevel: const {},
      coins: AppStrings.defaultCoins,
      keys: 0,
      ownedItems: const {},
      outfits: const {},
      masterRewardsClaimed: const {},
      keyLevelsClaimed: const {},
      unlockedWorlds: const {0},
      trophies: const {},
      hintsUsed: const {},
      soundOn: soundOn,
      musicOn: musicOn,
      volume: volume,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Progress &&
          highestUnlocked == other.highestUnlocked &&
          mapEquals(starsPerLevel, other.starsPerLevel) &&
          coins == other.coins &&
          keys == other.keys &&
          setEquals(ownedItems, other.ownedItems) &&
          _outfitsEqual(outfits, other.outfits) &&
          setEquals(masterRewardsClaimed, other.masterRewardsClaimed) &&
          setEquals(keyLevelsClaimed, other.keyLevelsClaimed) &&
          setEquals(unlockedWorlds, other.unlockedWorlds) &&
          mapEquals(trophies, other.trophies) &&
          mapEquals(hintsUsed, other.hintsUsed) &&
          soundOn == other.soundOn &&
          musicOn == other.musicOn &&
          volume == other.volume;

  @override
  int get hashCode => Object.hash(
        highestUnlocked,
        Object.hashAllUnordered(
          starsPerLevel.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        coins,
        keys,
        Object.hashAllUnordered(ownedItems),
        Object.hashAll(
          AnimalType.values.map(
            (a) => Object.hash(a, Object.hashAll(outfitFor(a))),
          ),
        ),
        Object.hashAllUnordered(masterRewardsClaimed),
        Object.hashAllUnordered(keyLevelsClaimed),
        Object.hashAllUnordered(unlockedWorlds),
        Object.hashAllUnordered(
          trophies.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        Object.hashAllUnordered(
          hintsUsed.entries.map((e) => Object.hash(e.key, e.value)),
        ),
        soundOn,
        musicOn,
        volume,
      );

  static bool _outfitsEqual(
    Map<AnimalType, List<String>> a,
    Map<AnimalType, List<String>> b,
  ) {
    for (final animal in AnimalType.values) {
      if (!listEquals(a[animal] ?? const [], b[animal] ?? const [])) {
        return false;
      }
    }
    return true;
  }
}
