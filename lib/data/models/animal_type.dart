/// Playable animal characters and their terrain movement rules (Game Design 3.3).
enum AnimalType {
  monkey,
  fish,
  tortoise;

  static AnimalType fromJson(String raw) {
    return AnimalType.values.firstWhere(
      (a) => a.name.toLowerCase() == raw.trim().toLowerCase(),
      orElse: () => throw FormatException('Unknown AnimalType: "$raw"'),
    );
  }

  /// Whether this animal can traverse normal land tiles (`!isWater`).
  bool get canWalkLand => this != AnimalType.fish;

  /// Whether this animal can traverse water tiles (`isWater`).
  bool get canWalkWater => this != AnimalType.monkey;

  String get emoji => switch (this) {
        AnimalType.monkey => '🐒',
        AnimalType.fish => '🐟',
        AnimalType.tortoise => '🐢',
      };
}
