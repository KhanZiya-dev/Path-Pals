import 'animal_type.dart';
import '../../core/constants/app_strings.dart';

/// Trophy tiers earned from Master Levels (PRD 3.7).
enum TrophyTier {
  bronze(1, 'Bronze Player', 'Bronze'),
  silver(2, 'Silver Player', 'Silver'),
  gold(3, 'Gold Player', 'Gold');

  const TrophyTier(this.rank, this.title, this.shortLabel);

  /// Numeric rank used for upgrade comparisons and Home average (1, 2, 3).
  final int rank;
  final String title;
  final String shortLabel;

  /// Maps Master Level best stars (`1..3`) to a trophy tier.
  static TrophyTier? fromStars(int stars) {
    if (stars <= 0) return null;
    if (stars == 1) return bronze;
    if (stars == 2) return silver;
    return gold;
  }

  /// Computes Home overall title from trophy ranks (`2.5+ Gold`, `1.5+ Silver`, else `Bronze`).
  /// Returns `null` before the first trophy is won.
  static TrophyTier? overallFromRanks(Iterable<int> ranks) {
    var count = 0;
    var sum = 0;
    for (final rank in ranks) {
      if (rank <= 0) continue;
      count++;
      sum += rank.clamp(1, 3);
    }
    if (count == 0) return null;
    final avg = sum / count;
    if (avg >= 2.5) return gold;
    if (avg >= 1.5) return silver;
    return bronze;
  }
}

/// World definition matching PRD 3.6 (6 worlds, 10 levels each, 6 Master Levels).
class WorldInfo {
  const WorldInfo({
    required this.index,
    required this.name,
    required this.masterTitle,
    required this.animal,
    required this.startLevel,
    required this.endLevel,
    required this.starsRequired,
  });

  final int index;
  final String name;
  final String masterTitle;
  final AnimalType animal;
  final int startLevel;
  final int endLevel;
  final int starsRequired;

  int get masterLevelId => endLevel;

  List<int> get levelIds =>
      [for (var id = startLevel; id <= endLevel; id++) id];

  /// The previous world's Master Level ID, or `null` for World 0 (`Jungle`).
  int? get previousMasterLevelId =>
      index == 0 ? null : allWorlds[index - 1].masterLevelId;

  static const List<WorldInfo> allWorlds = [
    WorldInfo(
      index: 0,
      name: AppStrings.worldJungle,
      masterTitle: 'Jungle Master',
      animal: AnimalType.monkey,
      startLevel: 1,
      endLevel: 10,
      starsRequired: 0,
    ),
    WorldInfo(
      index: 1,
      name: AppStrings.worldGarden,
      masterTitle: 'Garden Master',
      animal: AnimalType.tortoise,
      startLevel: 11,
      endLevel: 20,
      starsRequired: 16,
    ),
    WorldInfo(
      index: 2,
      name: AppStrings.worldRiver,
      masterTitle: 'River Master',
      animal: AnimalType.fish,
      startLevel: 21,
      endLevel: 30,
      starsRequired: 36,
    ),
    WorldInfo(
      index: 3,
      name: AppStrings.worldCanyon,
      masterTitle: 'Canyon Master',
      animal: AnimalType.monkey,
      startLevel: 31,
      endLevel: 40,
      starsRequired: 58,
    ),
    WorldInfo(
      index: 4,
      name: AppStrings.worldLionHills,
      masterTitle: 'Lion Hills Master',
      animal: AnimalType.tortoise,
      startLevel: 41,
      endLevel: 50,
      starsRequired: 82,
    ),
    WorldInfo(
      index: 5,
      name: AppStrings.worldChampionIsland,
      masterTitle: 'Grand Champion',
      animal: AnimalType.fish,
      startLevel: 51,
      endLevel: 60,
      starsRequired: 108,
    ),
  ];

  static bool isMasterLevel(int levelId) =>
      levelId >= 10 && levelId <= 60 && levelId % 10 == 0;

  static WorldInfo forLevel(int levelId) {
    final idx = ((levelId - 1) ~/ 10).clamp(0, allWorlds.length - 1);
    return allWorlds[idx];
  }

  static WorldInfo? forMasterLevel(int levelId) {
    if (!isMasterLevel(levelId)) return null;
    return forLevel(levelId);
  }
}

/// Key reward schedule for timed key levels (`5, 10, ..., 60`) per PRD 3.9.
class KeyLevelRule {
  const KeyLevelRule({
    required this.levelId,
    required this.timeLimitSeconds,
    required this.keys,
  });

  final int levelId;
  final int timeLimitSeconds;
  final int keys;

  static const Map<int, KeyLevelRule> byLevel = {
    5: KeyLevelRule(levelId: 5, timeLimitSeconds: 60, keys: 1),
    10: KeyLevelRule(levelId: 10, timeLimitSeconds: 90, keys: 2),
    15: KeyLevelRule(levelId: 15, timeLimitSeconds: 90, keys: 1),
    20: KeyLevelRule(levelId: 20, timeLimitSeconds: 120, keys: 2),
    25: KeyLevelRule(levelId: 25, timeLimitSeconds: 150, keys: 1),
    30: KeyLevelRule(levelId: 30, timeLimitSeconds: 180, keys: 2),
    35: KeyLevelRule(levelId: 35, timeLimitSeconds: 150, keys: 1),
    40: KeyLevelRule(levelId: 40, timeLimitSeconds: 180, keys: 2),
    45: KeyLevelRule(levelId: 45, timeLimitSeconds: 210, keys: 1),
    50: KeyLevelRule(levelId: 50, timeLimitSeconds: 240, keys: 2),
    55: KeyLevelRule(levelId: 55, timeLimitSeconds: 210, keys: 1),
    60: KeyLevelRule(levelId: 60, timeLimitSeconds: 240, keys: 2),
  };

  static KeyLevelRule? forLevel(int levelId) => byLevel[levelId];
}
