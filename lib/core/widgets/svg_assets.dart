import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/animal_type.dart';
import '../../data/models/tile_data.dart';
import 'cartoon_animal.dart';

/// Asset paths and preloader for all 48 SVGs bundled from `path_pals_assets.zip`.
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

  // Tiles (10)
  static const String tileStraight = 'assets/images/tiles/straight.svg';
  static const String tileCorner = 'assets/images/tiles/corner.svg';
  static const String tileTJunction = 'assets/images/tiles/t_junction.svg';
  static const String tileCross = 'assets/images/tiles/cross.svg';
  static const String tileEmpty = 'assets/images/tiles/empty.svg';
  static const String tileRock = 'assets/images/tiles/rock.svg';
  static const String tileWaterStraight =
      'assets/images/tiles/water_straight.svg';
  static const String tileWaterCorner = 'assets/images/tiles/water_corner.svg';
  static const String tileWaterTJunction =
      'assets/images/tiles/water_t_junction.svg';
  static const String tileWaterCross = 'assets/images/tiles/water_cross.svg';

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
        TileType.tJunction => tileWaterTJunction,
        TileType.cross => tileWaterCross,
        _ => tileWaterStraight,
      };
    }

    return switch (tile.type) {
      TileType.straight => tileStraight,
      TileType.corner => tileCorner,
      TileType.tJunction => tileTJunction,
      TileType.cross => tileCross,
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

  /// All 48 bundled SVG paths for startup preloading.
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
        tileTJunction,
        tileCross,
        tileEmpty,
        tileRock,
        tileWaterStraight,
        tileWaterCorner,
        tileWaterTJunction,
        tileWaterCross,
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
