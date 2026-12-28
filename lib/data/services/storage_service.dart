import 'package:shared_preferences/shared_preferences.dart';

/// Safe key-value persistence wrapper with in-memory fallback if storage fails
/// (UX 6.8: "Storage read fails -> Start with defaults, no crash").
class StorageService {
  StorageService({
    SharedPreferences? preferences,
  })  : _prefs = preferences,
        _simulateFailure = false;

  StorageService.failing()
      : _prefs = null,
        _simulateFailure = true;

  SharedPreferences? _prefs;
  final bool _simulateFailure;
  final Map<String, Object> _fallbackStore = {};

  /// Initializes [SharedPreferences] safely; never throws.
  static Future<StorageService> create() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return StorageService(preferences: prefs);
    } catch (_) {
      return StorageService();
    }
  }

  Future<SharedPreferences?> _getPrefs() async {
    if (_simulateFailure) return null;
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
      return _prefs;
    } catch (_) {
      return null;
    }
  }

  Future<String?> getString(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getString(key);
      }
    } catch (_) {
      // Fall back to in-memory defaults below.
    }
    final fallback = _fallbackStore[key];
    return fallback is String ? fallback : null;
  }

  Future<void> setString(String key, String value) async {
    _fallbackStore[key] = value;
    try {
      final prefs = await _getPrefs();
      await prefs?.setString(key, value);
    } catch (_) {
      // Keep running with in-memory value.
    }
  }

  Future<int?> getInt(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getInt(key);
      }
    } catch (_) {}
    final fallback = _fallbackStore[key];
    return fallback is int ? fallback : null;
  }

  Future<void> setInt(String key, int value) async {
    _fallbackStore[key] = value;
    try {
      final prefs = await _getPrefs();
      await prefs?.setInt(key, value);
    } catch (_) {}
  }

  Future<bool?> getBool(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getBool(key);
      }
    } catch (_) {}
    final fallback = _fallbackStore[key];
    return fallback is bool ? fallback : null;
  }

  Future<void> setBool(String key, bool value) async {
    _fallbackStore[key] = value;
    try {
      final prefs = await _getPrefs();
      await prefs?.setBool(key, value);
    } catch (_) {}
  }

  Future<double?> getDouble(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getDouble(key);
      }
    } catch (_) {}
    final fallback = _fallbackStore[key];
    return fallback is double ? fallback : null;
  }

  Future<void> setDouble(String key, double value) async {
    _fallbackStore[key] = value;
    try {
      final prefs = await _getPrefs();
      await prefs?.setDouble(key, value);
    } catch (_) {}
  }

  Future<void> remove(String key) async {
    _fallbackStore.remove(key);
    try {
      final prefs = await _getPrefs();
      await prefs?.remove(key);
    } catch (_) {}
  }
}
