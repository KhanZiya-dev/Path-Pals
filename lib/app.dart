import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/constants/app_durations.dart';
import 'core/constants/app_sizes.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'data/models/progress.dart';
import 'data/repositories/progress_repository.dart';
import 'data/services/audio_service.dart';
import 'features/friends/friends_screen.dart';
import 'features/game/game_screen.dart';
import 'features/home/home_screen.dart';
import 'features/level_select/level_select_screen.dart';
import 'features/settings/settings_screen.dart';
import 'features/shop/shop_screen.dart';
import 'features/treasure/treasure_screen.dart';

/// Named route paths for Path Pals navigation.
abstract final class AppRoutes {
  static const String home = '/';
  static const String levels = '/levels';
  static const String game = '/game/:levelId';
  static const String settings = '/settings';
  static const String shop = '/shop';
  static const String friends = '/friends';
  static const String treasure = '/treasure';
}

/// Root GoRouter configuration for Home, Level Select, Game, and Settings.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const HomeScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.levels,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const LevelSelectScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.shop,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const ShopScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.friends,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const FriendsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.treasure,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const TreasureScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.game,
        pageBuilder: (context, state) {
          final rawId = state.pathParameters['levelId'] ?? '1';
          final levelId = int.tryParse(rawId) ?? 1;
          return _fadeSlidePage(
            state: state,
            child: GameScreen(levelId: levelId),
          );
        },
      ),
    ],
  );
});

CustomTransitionPage<void> _fadeSlidePage({
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: AppDurations.screenTransition,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final offsetAnimation = Tween<Offset>(
        begin: const Offset(0.05, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut));
      return FadeTransition(
        opacity: animation,
        child: SlideTransition(position: offsetAnimation, child: child),
      );
    },
  );
}

/// Root application widget with theme, router, font scaling clamp,
/// audio settings sync, and background lifecycle music pause/resume.
class PathPalsApp extends ConsumerStatefulWidget {
  const PathPalsApp({super.key});

  @override
  ConsumerState<PathPalsApp> createState() => _PathPalsAppState();
}

class _PathPalsAppState extends ConsumerState<PathPalsApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() {
      if (!mounted) return;
      final progress = ref.read(progressProvider);
      unawaited(
        ref.read(audioServiceProvider).init(
              soundOn: progress.soundOn,
              musicOn: progress.musicOn,
              volume: progress.volume,
            ),
      );
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(ref.read(audioServiceProvider).handleLifecycleState(state));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<Progress>(progressProvider, (previous, next) {
      unawaited(
        ref.read(audioServiceProvider).updateSettings(
              soundOn: next.soundOn,
              musicOn: next.musicOn,
              volume: next.volume,
            ),
      );
    });

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        final clampedScaler = mediaQuery.textScaler.clamp(
          minScaleFactor: 1.0,
          maxScaleFactor: AppSizes.maxFontScale,
        );
        final content = MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedScaler),
          child: child ?? const SizedBox.shrink(),
        );
        if (kIsWeb && mediaQuery.size.width > 560) {
          return ColoredBox(
            color: const Color(0xFF2B2320),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: 430,
                  maxHeight: 880,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: content,
                ),
              ),
            ),
          );
        }
        return content;
      },
    );
  }
}
