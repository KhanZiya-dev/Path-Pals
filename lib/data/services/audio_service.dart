import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Relative asset paths inside `assets/` used by `audioplayers`.
abstract final class AudioAssets {
  static const String tileTap = 'audio/tile_tap.wav';
  static const String starCollect = 'audio/star_collect.wav';
  static const String walkStep = 'audio/walk_step.wav';
  static const String winJingle = 'audio/win_jingle.wav';
  static const String failBoing = 'audio/fail_boing.wav';
  static const String failSplash = 'audio/fail_splash.wav';
  static const String keyUnlock = 'audio/key_unlock.wav';
  static const String chestShake = 'audio/chest_shake.wav';
  static const String lidOpen = 'audio/lid_open.wav';
  static const String coins = 'audio/coins.wav';
  static const String trophy = 'audio/trophy.wav';
  static const String bgmLoop = 'audio/bgm_loop.wav';

  static const List<String> rewardSfx = [
    keyUnlock,
    chestShake,
    lidOpen,
    coins,
    trophy,
  ];

  static const List<String> sfx = [
    tileTap,
    starCollect,
    walkStep,
    winJingle,
    failBoing,
    failSplash,
    ...rewardSfx,
  ];

  static const List<String> all = [
    ...sfx,
    bgmLoop,
  ];
}

/// Abstract audio backend so unit/widget tests can verify playback cleanly
/// without platform channel dependencies.
abstract class SoundBackend {
  Future<void> preload(List<String> assets);
  Future<void> playSfx(String asset, {double volume = 1.0});
  Future<void> stopSfx(String asset);
  Future<bool> startMusic(String asset, {double volume = 0.25});
  Future<void> setMusicVolume(double volume);
  Future<void> pauseMusic();
  Future<void> resumeMusic();
  Future<void> stopMusic();
  Future<void> dispose();
}

/// Production `audioplayers` backend using pre-warmed, reused low-latency
/// players (one per SFX asset) so rapid tile taps never stall on channel setup.
class AudioPlayersBackend implements SoundBackend {
  AudioPlayersBackend() : _bgmPlayer = AudioPlayer();

  /// Music keeps standard gain focus so phone calls/other media apps pause it cleanly.
  static final AudioContext bgmAudioContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.music,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.gain,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  /// SFX players request NO audio focus so taps/chimes/rewards never pause BGM
  /// (Android defaults every AudioPlayer to AUDIOFOCUS_GAIN otherwise).
  static final AudioContext sfxAudioContext = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.game,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(
      category: AVAudioSessionCategory.ambient,
    ),
  );

  final Map<String, AudioPlayer> _sfxPlayers = <String, AudioPlayer>{};
  final Map<String, double> _lastSfxVolumes = <String, double>{};
  final AudioPlayer _bgmPlayer;
  bool _bgmStarted = false;

  @override
  Future<void> preload(List<String> assets) async {
    try {
      await AudioCache.instance.loadAll(assets);
    } catch (_) {
      // UX 6.8: Audio fails to load -> game continues silently.
    }

    try {
      await _bgmPlayer.setAudioContext(bgmAudioContext);
    } catch (_) {}

    for (final asset in assets) {
      if (asset == AudioAssets.bgmLoop) continue;
      if (_sfxPlayers.containsKey(asset)) continue;
      try {
        final player = AudioPlayer();
        await player.setAudioContext(sfxAudioContext);
        await player.setPlayerMode(PlayerMode.lowLatency);
        await player.setReleaseMode(ReleaseMode.stop);
        await player.setSourceAsset(asset);
        _sfxPlayers[asset] = player;
      } catch (_) {
        // Ignore individual preload failures and keep playing silently.
      }
    }
  }

  Future<AudioPlayer?> _getOrCreateSfxPlayer(String asset) async {
    final existing = _sfxPlayers[asset];
    if (existing != null) return existing;
    try {
      final player = AudioPlayer();
      await player.setAudioContext(sfxAudioContext);
      await player.setPlayerMode(PlayerMode.lowLatency);
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSourceAsset(asset);
      _sfxPlayers[asset] = player;
      return player;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> playSfx(String asset, {double volume = 1.0}) async {
    try {
      final player = await _getOrCreateSfxPlayer(asset);
      if (player == null) return;
      final clamped = volume.clamp(0.0, 1.0);
      if (_lastSfxVolumes[asset] != clamped) {
        _lastSfxVolumes[asset] = clamped;
        await player.setVolume(clamped);
      }
      await player.stop();
      await player.resume();
    } catch (_) {}
  }

  @override
  Future<void> stopSfx(String asset) async {
    try {
      final player = _sfxPlayers[asset];
      if (player != null) {
        await player.stop();
      }
    } catch (_) {}
  }

  @override
  Future<bool> startMusic(String asset, {double volume = 0.25}) async {
    try {
      await _bgmPlayer.setAudioContext(bgmAudioContext);
      await _bgmPlayer.setReleaseMode(ReleaseMode.loop);
      await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
      await _bgmPlayer.play(AssetSource(asset));
      _bgmStarted = true;
      return true;
    } catch (_) {
      _bgmStarted = false;
      return false;
    }
  }

  @override
  Future<void> setMusicVolume(double volume) async {
    try {
      if (_bgmStarted) {
        await _bgmPlayer.setVolume(volume.clamp(0.0, 1.0));
      }
    } catch (_) {}
  }

  @override
  Future<void> pauseMusic() async {
    try {
      if (_bgmStarted) {
        await _bgmPlayer.pause();
      }
    } catch (_) {}
  }

  @override
  Future<void> resumeMusic() async {
    try {
      if (_bgmStarted) {
        await _bgmPlayer.resume();
      } else {
        await startMusic(AudioAssets.bgmLoop);
      }
    } catch (_) {}
  }

  @override
  Future<void> stopMusic() async {
    try {
      _bgmStarted = false;
      await _bgmPlayer.stop();
    } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    for (final player in _sfxPlayers.values) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    _sfxPlayers.clear();
    _lastSfxVolumes.clear();
    try {
      await _bgmPlayer.dispose();
    } catch (_) {}
  }
}

/// Silent no-op backend safe for headless tests.
class NoopSoundBackend implements SoundBackend {
  @override
  Future<void> preload(List<String> assets) async {}

  @override
  Future<void> playSfx(String asset, {double volume = 1.0}) async {}

  @override
  Future<void> stopSfx(String asset) async {}

  @override
  Future<bool> startMusic(String asset, {double volume = 0.25}) async => true;

  @override
  Future<void> setMusicVolume(double volume) async {}

  @override
  Future<void> pauseMusic() async {}

  @override
  Future<void> resumeMusic() async {}

  @override
  Future<void> stopMusic() async {}

  @override
  Future<void> dispose() async {}
}

/// Coordinates SFX, background music, settings toggles, and app lifecycle
/// pausing (TRD 4.9 & UX 6.8).
class AudioService {
  AudioService({SoundBackend? backend})
      : _backend = backend ?? AudioPlayersBackend();

  final SoundBackend _backend;

  static const double _baseBgmVolume = 0.25;

  bool _soundOn = true;
  bool _musicOn = true;
  double _volume = 1.0;
  bool _musicPlaying = false;
  bool _isBackgrounded = false;
  bool _preloaded = false;

  bool get soundOn => _soundOn;
  bool get musicOn => _musicOn;
  double get volume => _volume;
  bool get isMusicPlaying => _musicPlaying;

  double get _effectiveMusicVolume =>
      (_baseBgmVolume * _volume).clamp(0.0, 1.0);

  Future<void> init({
    required bool soundOn,
    required bool musicOn,
    double volume = 1.0,
  }) async {
    _soundOn = soundOn;
    _musicOn = musicOn;
    _volume = volume.clamp(0.0, 1.0);
    if (!_preloaded) {
      _preloaded = true;
      await _backend.preload(AudioAssets.all);
    }
    if (_musicOn && !_isBackgrounded) {
      await startOrResumeMusic();
    }
  }

  Future<void> updateSettings({
    required bool soundOn,
    required bool musicOn,
    double? volume,
  }) async {
    _soundOn = soundOn;
    final musicChanged = _musicOn != musicOn;
    _musicOn = musicOn;
    final nextVolume = volume?.clamp(0.0, 1.0);
    final volumeChanged = nextVolume != null && nextVolume != _volume;
    if (nextVolume != null) {
      _volume = nextVolume;
    }

    if (musicChanged) {
      if (_musicOn && !_isBackgrounded) {
        await startOrResumeMusic();
      } else if (!_musicOn) {
        _musicPlaying = false;
        await _backend.stopMusic();
      }
      return;
    }

    if (volumeChanged && _musicPlaying && _musicOn && !_isBackgrounded) {
      await _backend.setMusicVolume(_effectiveMusicVolume);
    }
  }

  /// Updates master volume live during continuous slider drags without queueing waits.
  void setVolume(double value) {
    final clamped = value.clamp(0.0, 1.0);
    if (clamped == _volume) return;
    _volume = clamped;
    if (_musicPlaying && _musicOn && !_isBackgrounded) {
      unawaited(_backend.setMusicVolume(_effectiveMusicVolume));
    }
  }

  Future<void> startOrResumeMusic() async {
    if (!_musicOn || _isBackgrounded) return;
    if (_musicPlaying) return;
    _musicPlaying = await _backend.startMusic(
      AudioAssets.bgmLoop,
      volume: _effectiveMusicVolume,
    );
  }

  Future<void> handleLifecycleState(AppLifecycleState state) async {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _isBackgrounded = true;
        unawaited(stopRewardSfx());
        if (_musicPlaying) {
          _musicPlaying = false;
          await _backend.pauseMusic();
        }
      case AppLifecycleState.resumed:
        _isBackgrounded = false;
        if (_musicOn) {
          _musicPlaying = true;
          await _backend.resumeMusic();
          await _backend.setMusicVolume(_effectiveMusicVolume);
        }
    }
  }

  void _playSfx(String asset, double baseVolume) {
    if (!_soundOn || _volume <= 0.0 || _isBackgrounded) return;
    unawaited(
      _backend.playSfx(asset, volume: (baseVolume * _volume).clamp(0.0, 1.0)),
    );
  }

  void playTileTap() => _playSfx(AudioAssets.tileTap, 0.8);

  void playStarCollect() => _playSfx(AudioAssets.starCollect, 0.9);

  void playWalkStep() => _playSfx(AudioAssets.walkStep, 0.65);

  void playSuccess() => _playSfx(AudioAssets.winJingle, 0.9);

  void playKeyUnlock() => _playSfx(AudioAssets.keyUnlock, 0.9);

  void playChestShake() => _playSfx(AudioAssets.chestShake, 0.85);

  void playLidOpen() => _playSfx(AudioAssets.lidOpen, 0.9);

  void playCoins() => _playSfx(AudioAssets.coins, 0.9);

  void playTrophy() => _playSfx(AudioAssets.trophy, 0.9);

  Future<void> stopRewardSfx() async {
    for (final asset in AudioAssets.rewardSfx) {
      await _backend.stopSfx(asset);
    }
  }

  void playFail({bool isSplash = false}) {
    final asset = isSplash ? AudioAssets.failSplash : AudioAssets.failBoing;
    _playSfx(asset, 0.85);
  }

  Future<void> dispose() => _backend.dispose();
}

final audioServiceProvider = Provider<AudioService>((ref) {
  final service = AudioService();
  ref.onDispose(() {
    unawaited(service.dispose());
  });
  return service;
});
