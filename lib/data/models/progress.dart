import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import 'animal_type.dart';

/// Persisted player progress, keys, outfits, and audio settings model.
@immutable
class Progress {
  Progress({
    this.highestUnlocked = 1,
    Map<int, int> starsPerLevel = const {},
    this.coins = AppStrings.defaultCoins,
    this.keys = 0,
    Set<String> ownedItems = const {},
    Map<AnimalType, List<String>> outfits = const {},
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
        volume = volume.clamp(0.0, 1.0).toDouble();

  final int highestUnlocked;
  final Map<int, int> starsPerLevel;
  final int coins;
  final int keys;
  final Set<String> ownedItems;
  final Map<AnimalType, List<String>> outfits;
  final bool soundOn;
  final bool musicOn;
  final double volume;

  int starsForLevel(int levelId) => starsPerLevel[levelId] ?? 0;

  bool isLevelUnlocked(int levelId) => levelId <= highestUnlocked;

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
      soundOn: soundOn ?? this.soundOn,
      musicOn: musicOn ?? this.musicOn,
      volume: volume ?? this.volume,
    );
  }

  /// Clears stars, coins, keys, outfits, and unlocked levels while preserving audio settings.
  Progress resetProgressOnly() {
    return Progress(
      highestUnlocked: 1,
      starsPerLevel: const {},
      coins: AppStrings.defaultCoins,
      keys: 0,
      ownedItems: const {},
      outfits: const {},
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
