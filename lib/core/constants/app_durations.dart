/// Animation durations tuned for snappy kid-friendly responsiveness.
abstract final class AppDurations {
  /// Tile 90-degree rotation (~160 ms, crisp forward/backward animation).
  static const Duration tileRotate = Duration(milliseconds: 160);

  /// Button press-down feedback.
  static const Duration buttonPress = Duration(milliseconds: 80);

  /// Standard animal hop per tile (monkey, fish).
  static const Duration animalWalk = Duration(milliseconds: 400);

  /// Slow animal hop per tile (tortoise).
  static const Duration tortoiseWalk = Duration(milliseconds: 700);

  /// Star collection pop and fly animation.
  static const Duration starCollect = Duration(milliseconds: 500);

  /// Win celebration confetti & star reveal duration.
  static const Duration winCelebration = Duration(milliseconds: 1500);

  /// Route slide and fade screen transition.
  static const Duration screenTransition = Duration(milliseconds: 250);
}
