/// Layout, spacing, radius, and touch-target constants from UI Spec 5.1 & 5.4.
abstract final class AppSizes {
  // Spacing scale (8 / 16 / 24 / 32 dp)
  static const double spaceXs = 8.0;
  static const double spaceSm = 16.0;
  static const double spaceMd = 24.0;
  static const double spaceLg = 32.0;

  // Corner radii
  static const double radiusButton = 20.0;
  static const double radiusCard = 20.0;
  static const double radiusTile = 16.0;
  static const double radiusPill = 999.0;

  // Borders & shadows
  static const double outlineWidth = 3.0;
  static const double buttonShadowOffset = 4.0;

  // Touch targets & tiles
  static const double minTouchTarget = 56.0;
  static const double iconButtonSize = 56.0;
  static const double idealTileSize = 72.0;
  static const double minTileSize = 48.0;

  // Screen sizing
  static const double minScreenWidth = 360.0;
  static const double minScreenHeight = 640.0;
  static const double gridHorizontalMargin = 16.0;

  // Accessibility font scaling upper bound (UX 6.6)
  static const double maxFontScale = 1.3;
}
