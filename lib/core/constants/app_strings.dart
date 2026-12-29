/// User-facing strings and local persistence keys for Path Pals.
abstract final class AppStrings {
  static const String appName = 'Path Pals';
  static const String tagline =
      'Rotate the tiles, build the path, get your animal friend to its food!';
  static const String appVersion = '1.0.0';

  // Primary labels
  static const String playButton = 'Play';
  static const String shopButton = 'Shop';
  static const String friendsTitle = 'Friends';
  static const String trophiesTitle = 'Trophies';
  static const String goButton = 'Go!';
  static const String levelsTitle = 'Levels';
  static const String settingsTitle = 'Settings';
  static const String backTooltip = 'Back';
  static const String backHomeLabel = 'Back home';
  static const String chooseFriendLabel = 'Choose friend';
  static const String settingsTooltip = 'Settings';
  static const String collectLabel = 'Collect';
  static const String treasureTitle = 'Treasure!';

  // Friend names (`Path Pals screens.html`)
  static const String nameMomo = 'Momo';
  static const String nameFinny = 'Finny';
  static const String nameTilo = 'Tilo';
  static const String nameLeo = 'Leo';

  // World names (Game Design 3.5 - 60 levels, 6 worlds)
  static const String worldJungle = 'Jungle';
  static const String worldGarden = 'Garden';
  static const String worldRiver = 'River';
  static const String worldCanyon = 'Canyon';
  static const String worldLionHills = 'Lion Hills';
  static const String worldChampionIsland = 'Champion Island';

  // Settings labels
  static const String soundLabel = 'Sound';
  static const String musicLabel = 'Music';
  static const String volumeLabel = 'Volume';
  static const String startOverLabel = 'Start over';
  static const String resetProgress = 'Reset';
  static const String versionLabel = 'Version';

  // Grown-ups gate & reset confirmation
  static const String parentalGateTitle = 'Grown-ups';
  static const String parentalGatePrompt = 'Solve to unlock reset:';
  static const String goBackLabel = 'Go back';
  static const String resetConfirmTitle = 'Reset Progress?';
  static const String resetConfirmBody =
      'This will clear all stars, coins, keys, outfits, and unlocked levels.';
  static const String cancelLabel = 'Cancel';
  static const String confirmResetLabel = 'Reset';

  // Economy, levels & audio defaults
  static const int totalLevels = 60;
  static const int defaultCoins = 0;
  static const int masterBonusCoins = 500;
  static const int hintCoinCost = 150;
  static const int treasureKeyCost = 1;
  static const int treasureRewardCoins = 150;
  static const double defaultVolume = 1.0;

  /// PRD 3.8 free hints per level: 2 on levels 1..10, 3 on levels 11..60.
  static int freeHintsForLevel(int levelId) => levelId <= 10 ? 2 : 3;

  // Encouraging win/fail/hint copy
  static const String winTitle = 'You did it!';
  static const String nextLevelLabel = 'Next level';
  static const String playAgainLabel = 'Play again';
  static const String tryAgain = 'Try again';
  static const String almostThere = 'Almost there!';
  static const String splashTitle = 'Splash!';
  static const String splashSubtitle = 'The trail stopped too soon.';
  static const String showHintButton = 'Show a hint';
  static const String undoTooltip = 'Undo';
  static const String hintTooltip = 'Hint';
  static const String milestoneBonusLabel = '+20 Bonus!';

  // Persistence keys (TRD 4.8 + Screens HTML extensions)
  static const String keyProgressStars = 'progress_stars';
  static const String keyHighestUnlocked = 'highest_unlocked';
  static const String keyCoins = 'coins';
  static const String keyKeys = 'keys';
  static const String keyOwnedItems = 'owned_items';
  static const String keyAnimalOutfits = 'animal_outfits';
  static const String keySoundOn = 'sound_on';
  static const String keyMusicOn = 'music_on';
  static const String keyVolume = 'volume';
  static const String keyLevelInProgress = 'level_in_progress';
  static const String keyMasterRewardsClaimed = 'master_rewards_claimed';
  static const String keyKeyLevelsClaimed = 'key_levels_claimed';
  static const String keyUnlockedWorlds = 'unlocked_worlds';
  static const String keyTrophies = 'trophies';
  static const String keyHintsUsed = 'hints_used';

  // Asset paths
  static const String levelsAssetPath = 'assets/levels/levels.json';
}
