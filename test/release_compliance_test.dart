import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TRD 4.12 & 4.13 release compliance checks', () {
    test('Android main manifest has zero permissions, portrait lock, and auto-backup enabled', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();

      expect(
        manifest.contains('<uses-permission'),
        isFalse,
        reason: 'TRD 4.13 requires zero permissions in v1.0 release manifest',
      );
      expect(
        manifest.contains('android:screenOrientation="portrait"'),
        isTrue,
        reason: 'TRD 4.2 requires portrait lock',
      );
      expect(
        manifest.contains('android:label="@string/app_name"'),
        isTrue,
      );
      expect(
        manifest.contains('android:allowBackup="true"'),
        isTrue,
        reason: 'PRD 2.7 & TRD 4.8 require Android auto-backup enabled',
      );
    });

    test('Android Gradle enables API 23+, dev/prod flavors, and R8 shrinking', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();

      expect(gradle.contains('minSdk = maxOf(flutter.minSdkVersion, 23)'), isTrue);
      expect(gradle.contains('create("dev")'), isTrue);
      expect(gradle.contains('create("prod")'), isTrue);
      expect(gradle.contains('isMinifyEnabled = true'), isTrue);
      expect(gradle.contains('isShrinkResources = true'), isTrue);
    });

    test('All offline font, license, SVG, and audio assets exist and stay lightweight', () {
      const requiredFonts = [
        'assets/fonts/Gluten-Variable.ttf',
        'assets/fonts/Gluten-OFL.txt',
        'assets/fonts/Andika-Regular.ttf',
        'assets/fonts/Andika-Bold.ttf',
        'assets/fonts/Andika-OFL.txt',
      ];
      for (final path in requiredFonts) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      }

      const requiredAudio = [
        'assets/audio/tile_tap.wav',
        'assets/audio/star_collect.wav',
        'assets/audio/walk_step.wav',
        'assets/audio/win_jingle.wav',
        'assets/audio/fail_boing.wav',
        'assets/audio/fail_splash.wav',
        'assets/audio/key_unlock.wav',
        'assets/audio/chest_shake.wav',
        'assets/audio/lid_open.wav',
        'assets/audio/coins.wav',
        'assets/audio/trophy.wav',
        'assets/audio/bgm_loop.wav',
      ];
      for (final path in requiredAudio) {
        expect(File(path).existsSync(), isTrue, reason: 'Missing $path');
      }

      final svgCount = Directory('assets/images')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.svg'))
          .length;
      expect(svgCount, 54);

      // Sum only APK-bundled assets (excludes unbundled source app_icon.png / Fredoka).
      const bundledDirs = [
        'assets/images/characters',
        'assets/images/items',
        'assets/images/tiles',
        'assets/images/chest',
        'assets/images/trophies',
        'assets/images/accessories/momo',
        'assets/images/accessories/finny',
        'assets/images/accessories/tilo',
        'assets/audio',
        'assets/fonts',
        'assets/levels',
      ];
      var bundledBytes = 0;
      for (final dir in bundledDirs) {
        for (final entity in Directory(dir).listSync(recursive: true)) {
          if (entity is File) {
            bundledBytes += entity.lengthSync();
          }
        }
      }
      // Keep bundled raw assets well below the 30 MB APK budget (~2 MB).
      expect(bundledBytes, lessThan(3 * 1024 * 1024));
    });
  });
}
