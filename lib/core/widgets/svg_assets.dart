import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/animal_type.dart';
import '../../data/models/tile_data.dart';
import '../../data/models/world_info.dart';
import 'cartoon_animal.dart';

/// Asset paths and preloader for all 54 active SVGs bundled from `path_pals_assets.zip`
/// (unused T-junction and cross tile SVGs removed in v2.0; 6 chest + 4 trophy SVGs added).
abstract final class SvgAssets {
  // Characters (12)
  static const String momoIdle = 'assets/images/characters/momo_idle.svg';
  static const String momoHappy = 'assets/images/characters/momo_happy.svg';
  static const String momoOops = 'assets/images/characters/momo_oops.svg';
  static const String finnyIdle = 'assets/images/characters/finny_idle.svg';
  static const String finnyHappy = 'assets/images/characters/finny_happy.svg';
  static const String finnyOops = 'assets/images/characters/finny_oops.svg';
  static const String tiloIdle = 'assets/images/characters/tilo_idle.svg';
  static const String tiloHappy = 'assets/images/characters/tilo_happy.svg';
  static const String tiloOops = 'assets/images/characters/tilo_oops.svg';
  static const String leoIdle = 'assets/images/characters/leo_idle.svg';
  static const String leoHappy = 'assets/images/characters/leo_happy.svg';
  static const String leoOops = 'assets/images/characters/leo_oops.svg';

  // Items (8)
  static const String banana = 'assets/images/items/banana.svg';
  static const String coin = 'assets/images/items/coin.svg';
  static const String key = 'assets/images/items/key.svg';
  static const String lettuce = 'assets/images/items/lettuce.svg';
  static const String lock = 'assets/images/items/lock.svg';
  static const String seaweed = 'assets/images/items/seaweed.svg';
  static const String starEmpty = 'assets/images/items/star_empty.svg';
  static const String starFull = 'assets/images/items/star_full.svg';

  // Tiles (6 active in v2.0: no T-junction or cross)
  static const String tileStraight = 'assets/images/tiles/straight.svg';
  static const String tileCorner = 'assets/images/tiles/corner.svg';
  static const String tileEmpty = 'assets/images/tiles/empty.svg';
  static const String tileRock = 'assets/images/tiles/rock.svg';
  static const String tileWaterStraight =
      'assets/images/tiles/water_straight.svg';
  static const String tileWaterCorner = 'assets/images/tiles/water_corner.svg';

  // Treasure chest (6, shared viewBox "76 228 238 370")
  static const String chestBase = 'assets/images/chest/chest_base.svg';
  static const String chestLid = 'assets/images/chest/chest_lid.svg';
  static const String chestOpenBack = 'assets/images/chest/chest_open_back.svg';
  static const String padlockBody = 'assets/images/chest/padlock_body.svg';
  static const String padlockShackle = 'assets/images/chest/padlock_shackle.svg';
  static const String lockKey = 'assets/images/chest/lock_key.svg';

  // Trophies (4, shared viewBox "0 0 100 120")
  static const String trophyGold = 'assets/images/trophies/gold.svg';
  static const String trophySilver = 'assets/images/trophies/silver.svg';
  static const String trophyBronze = 'assets/images/trophies/bronze.svg';
  static const String trophyEmpty = 'assets/images/trophies/empty.svg';

  static String trophyPath(TrophyTier? tier) => switch (tier) {
        TrophyTier.gold => trophyGold,
        TrophyTier.silver => trophySilver,
        TrophyTier.bronze => trophyBronze,
        null => trophyEmpty,
      };

  static String characterFolder(AnimalType animal) => switch (animal) {
        AnimalType.monkey => 'momo',
        AnimalType.fish => 'finny',
        AnimalType.tortoise => 'tilo',
      };

  static String characterPath(AnimalType animal, AnimalMood mood) {
    final name = characterFolder(animal);
    final suffix = switch (mood) {
      AnimalMood.happy => 'happy',
      AnimalMood.fail => 'oops',
      AnimalMood.idle || AnimalMood.walk => 'idle',
    };
    return 'assets/images/characters/${name}_$suffix.svg';
  }

  static String lionPath(AnimalMood mood) {
    final suffix = switch (mood) {
      AnimalMood.happy => 'happy',
      AnimalMood.fail => 'oops',
      AnimalMood.idle || AnimalMood.walk => 'idle',
    };
    return 'assets/images/characters/leo_$suffix.svg';
  }

  static String accessorySlug(String itemName) => switch (itemName) {
        'Party hat' => 'party_hat',
        'Crown' => 'crown',
        'Cap' => 'cap',
        'Glasses' => 'glasses',
        'Bow tie' => 'bow_tie',
        'Flower' => 'flower',
        _ => itemName.toLowerCase().replaceAll(' ', '_'),
      };

  static String accessoryPath(AnimalType animal, String itemName) =>
      'assets/images/accessories/${characterFolder(animal)}/${accessorySlug(itemName)}.svg';

  static String foodPath(AnimalType animal) => switch (animal) {
        AnimalType.monkey => banana,
        AnimalType.fish => seaweed,
        AnimalType.tortoise => lettuce,
      };

  /// Returns the tile SVG path for rotatable/static tiles that have a dedicated SVG.
  /// `start`, `goal`, and `lion` have no tile SVG (composed from base tile + character/item).
  static String? tileSvgPath(TileData tile) {
    if (tile.type == TileType.rock) return tileRock;
    if (tile.type == TileType.empty) return tileEmpty;
    if (tile.type == TileType.lion) return tileEmpty;
    if (tile.type == TileType.start || tile.type == TileType.goal) return null;

    if (tile.isWater) {
      return switch (tile.type) {
        TileType.straight || TileType.water => tileWaterStraight,
        TileType.corner => tileWaterCorner,
        _ => tileWaterStraight,
      };
    }

    return switch (tile.type) {
      TileType.straight => tileStraight,
      TileType.corner => tileCorner,
      _ => tileEmpty,
    };
  }

  static const List<String> accessoryNames = [
    'Party hat',
    'Crown',
    'Cap',
    'Glasses',
    'Bow tie',
    'Flower',
  ];

  /// All 54 bundled active SVG paths for startup preloading.
  static List<String> get all => [
        momoIdle,
        momoHappy,
        momoOops,
        finnyIdle,
        finnyHappy,
        finnyOops,
        tiloIdle,
        tiloHappy,
        tiloOops,
        leoIdle,
        leoHappy,
        leoOops,
        banana,
        coin,
        key,
        lettuce,
        lock,
        seaweed,
        starEmpty,
        starFull,
        tileStraight,
        tileCorner,
        tileEmpty,
        tileRock,
        tileWaterStraight,
        tileWaterCorner,
        chestBase,
        chestLid,
        chestOpenBack,
        padlockBody,
        padlockShackle,
        lockKey,
        trophyGold,
        trophySilver,
        trophyBronze,
        trophyEmpty,
        for (final animal in AnimalType.values)
          for (final name in accessoryNames) accessoryPath(animal, name),
      ];

  static bool _preloaded = false;

  /// Pre-parses and caches all SVGs into `svg.cache` so first renders & rotations
  /// never stall waiting for XML parsing.
  static Future<void> preloadAll() async {
    if (_preloaded) return;
    _preloaded = true;
    await Future.wait(
      all.map((assetPath) async {
        try {
          final loader = SvgAssetLoader(assetPath);
          await svg.cache.putIfAbsent(
            loader.cacheKey(null),
            () => loader.loadBytes(null),
          );
        } catch (_) {
          // Keep running gracefully if an asset fails to preload.
        }
      }),
    );
  }
}
