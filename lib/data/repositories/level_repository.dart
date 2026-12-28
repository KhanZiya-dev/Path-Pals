import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../models/level_data.dart';

/// Loads and caches the 15 puzzle levels from `assets/levels/levels.json`.
class LevelRepository {
  LevelRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  List<LevelData>? _cachedLevels;

  /// Parses raw JSON array string into [LevelData] models.
  static List<LevelData> parseLevelsJson(String rawJson) {
    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map((item) => LevelData.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
  }

  Future<List<LevelData>> loadLevels() async {
    if (_cachedLevels != null) return _cachedLevels!;
    final raw = await _bundle.loadString(
      AppStrings.levelsAssetPath,
      cache: false,
    );
    _cachedLevels = List.unmodifiable(parseLevelsJson(raw));
    return _cachedLevels!;
  }

  Future<LevelData> getLevel(int id) async {
    final levels = await loadLevels();
    return levels.firstWhere(
      (level) => level.id == id,
      orElse: () => throw RangeError('Level $id not found'),
    );
  }
}

final levelRepositoryProvider = Provider<LevelRepository>((ref) {
  return LevelRepository();
});

final levelsProvider = FutureProvider<List<LevelData>>((ref) {
  return ref.watch(levelRepositoryProvider).loadLevels();
});

final levelByIdProvider = FutureProvider.family<LevelData, int>((ref, id) {
  return ref.watch(levelRepositoryProvider).getLevel(id);
});
