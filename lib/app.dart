import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/test_mode.dart';
import 'core/constants/app_durations.dart';
import 'core/constants/app_sizes.dart';
import 'core/constants/app_strings.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/cartoon_button.dart';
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
import 'features/trophies/trophies_screen.dart';

/// Named route paths for Path Pals navigation.
abstract final class AppRoutes {
  static const String home = '/';
  static const String levels = '/levels';
  static const String game = '/game/:levelId';
  static const String settings = '/settings';
  static const String shop = '/shop';
  static const String friends = '/friends';
  static const String treasure = '/treasure';
  static const String trophies = '/trophies';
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
        path: AppRoutes.trophies,
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          child: const TrophiesScreen(),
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
  bool _storageWarningDismissed = false;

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
    final showTestBadge = !kReleaseMode && ref.watch(testUnlockProvider);
    final showStorageWarning =
        !_storageWarningDismissed && ref.watch(storageReadFailedProvider);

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
        final overlays = <Widget>[
          if (showTestBadge) const TestModeBadge(),
          if (showStorageWarning)
            _StorageReadWarningBanner(
              topOffset: showTestBadge ? 38 : 8,
              onDismiss: () => setState(() => _storageWarningDismissed = true),
            ),
        ];
        final appChild = overlays.isNotEmpty
            ? Stack(
                fit: StackFit.expand,
                children: [
                  child ?? const SizedBox.shrink(),
                  ...overlays,
                ],
              )
            : (child ?? const SizedBox.shrink());
        final content = MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedScaler),
          child: appChild,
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

class _StorageReadWarningBanner extends StatelessWidget {
  const _StorageReadWarningBanner({
    required this.topOffset,
    required this.onDismiss,
  });

  final double topOffset;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, topOffset, 12, 0),
          child: Material(
            type: MaterialType.transparency,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.outline, width: 3),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.buttonShadow,
                    offset: Offset(0, 4),
                    blurRadius: 0,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Could not load saved progress. Your save was kept safe.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.outline,
                          ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 64,
                    child: CartoonButton(
                      label: 'OK',
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.outline,
                      minHeight: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      textStyle:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.outline,
                              ),
                      onPressed: onDismiss,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
