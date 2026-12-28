import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app.dart';
import 'core/widgets/svg_assets.dart';
import 'data/repositories/progress_repository.dart';
import 'data/services/audio_service.dart';
import 'data/services/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  // Lock to portrait orientation as specified in TRD 4.2.
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final storage = await StorageService.create();
  final progressRepo = ProgressRepository(storage);
  final initialProgress = await progressRepo.loadProgress();

  final audioService = AudioService();
  await Future.wait([
    SvgAssets.preloadAll(),
    audioService.init(
      soundOn: initialProgress.soundOn,
      musicOn: initialProgress.musicOn,
      volume: initialProgress.volume,
    ),
  ]);

  runApp(
    ProviderScope(
      overrides: [
        storageServiceProvider.overrideWithValue(storage),
        initialProgressProvider.overrideWithValue(initialProgress),
        audioServiceProvider.overrideWithValue(audioService),
      ],
      child: const PathPalsApp(),
    ),
  );
}
