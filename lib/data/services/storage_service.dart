import 'package:shared_preferences/shared_preferences.dart';

/// Safe key-value persistence wrapper with in-memory fallback if storage fails
/// (UX 6.8: "Storage read fails -> Start with defaults, no crash").
class StorageService {
  StorageService({
    SharedPreferences? preferences,
    this._readFailed = false,
  })  : _prefs = preferences,
        _simulateFailure = false;

  StorageService.failing()
      : _prefs = null,
        _simulateFailure = true,
        _readFailed = true;

  SharedPreferences? _prefs;
  final bool _simulateFailure;
  bool _readFailed;
  final Map<String, Object> _fallbackStore = {};

  /// True if initializing or reading from persistent storage failed.
  /// When true, writes stay in memory only so existing saved data on disk
  /// is never overwritten (PRD/UX 6.4).
  bool get readFailed => _readFailed;

  /// Initializes [SharedPreferences] safely; never throws.
  static Future<StorageService> create() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return StorageService(preferences: prefs);
    } catch (_) {
      return StorageService(readFailed: true);
    }
  }

  Future<SharedPreferences?> _getPrefs() async {
    if (_simulateFailure) {
      _readFailed = true;
      return null;
    }
    if (_prefs != null) return _prefs;
    try {
      _prefs = await SharedPreferences.getInstance();
      return _prefs;
    } catch (_) {
      _readFailed = true;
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
      _readFailed = true;
    }
    final fallback = _fallbackStore[key];
    return fallback is String ? fallback : null;
  }

  Future<void> setString(String key, String value) async {
    _fallbackStore[key] = value;
    if (_readFailed) return;
    try {
      final prefs = await _getPrefs();
      if (_readFailed) return;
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
    } catch (_) {
      _readFailed = true;
    }
    final fallback = _fallbackStore[key];
    return fallback is int ? fallback : null;
  }

  Future<void> setInt(String key, int value) async {
    _fallbackStore[key] = value;
    if (_readFailed) return;
    try {
      final prefs = await _getPrefs();
      if (_readFailed) return;
      await prefs?.setInt(key, value);
    } catch (_) {}
  }

  Future<bool?> getBool(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getBool(key);
      }
    } catch (_) {
      _readFailed = true;
    }
    final fallback = _fallbackStore[key];
    return fallback is bool ? fallback : null;
  }

  Future<void> setBool(String key, bool value) async {
    _fallbackStore[key] = value;
    if (_readFailed) return;
    try {
      final prefs = await _getPrefs();
      if (_readFailed) return;
      await prefs?.setBool(key, value);
    } catch (_) {}
  }

  Future<double?> getDouble(String key) async {
    try {
      final prefs = await _getPrefs();
      if (prefs != null) {
        return prefs.getDouble(key);
      }
    } catch (_) {
      _readFailed = true;
    }
    final fallback = _fallbackStore[key];
    return fallback is double ? fallback : null;
  }

  Future<void> setDouble(String key, double value) async {
    _fallbackStore[key] = value;
    if (_readFailed) return;
    try {
      final prefs = await _getPrefs();
      if (_readFailed) return;
      await prefs?.setDouble(key, value);
    } catch (_) {}
  }

  Future<void> remove(String key) async {
    _fallbackStore.remove(key);
    if (_readFailed) return;
    try {
      final prefs = await _getPrefs();
      if (_readFailed) return;
      await prefs?.remove(key);
    } catch (_) {}
  }
}
