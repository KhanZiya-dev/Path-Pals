import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app.dart';
import '../../core/config/test_mode.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/cartoon_animal.dart';
import '../../core/widgets/cartoon_button.dart';
import '../../core/widgets/coin_chip.dart';
import '../../core/widgets/key_chip.dart';
import '../../data/models/animal_type.dart';
import '../../data/models/progress.dart';
import '../../data/models/world_info.dart';
import '../../data/repositories/progress_repository.dart';
import '../../data/services/audio_service.dart';
import '../../game/widgets/cartoon_props.dart';
import 'widgets/level_tile_card.dart';

/// Winding jungle trail level map matching `Map.dc.html` across all 60 levels (6 worlds).
class LevelSelectScreen extends ConsumerWidget {
  const LevelSelectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final audio = ref.read(audioServiceProvider);
    final testUnlock = !kReleaseMode && ref.watch(testUnlockProvider);

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) audio.playTileTap();
      },
      child: Scaffold(
        backgroundColor: AppColors.secondary,
        body: SafeArea(
          child: Column(
            children: [
              // Top header on solid green canvas with top-left Back button
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSizes.spaceMd,
                  AppSizes.spaceSm,
                  AppSizes.spaceMd,
                  AppSizes.spaceXs,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Tooltip(
                          message: AppStrings.backTooltip,
                          child: SizedBox(
                            width: 84,
                            child: CartoonButton(
                              label: AppStrings.backTooltip,
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.outline,
                              minHeight: 48,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              textStyle: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.outline,
                                  ),
                              onPressed: () {
                                audio.playTileTap();
                                context.pop();
                              },
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSizes.spaceXs),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              AppStrings.worldJungle,
                              style: Theme.of(context)
                                  .textTheme
                                  .displaySmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.surface,
                                    shadows: const [
                                      Shadow(
                                        color: AppColors.outline,
                                        offset: Offset(0, 4),
                                        blurRadius: 0,
                                      ),
                                    ],
                                  ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: AppSizes.spaceXs),
                  Row(
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _TotalStarsPill(stars: progress.totalStars),
                              const SizedBox(width: 8),
                              CoinChip(coins: progress.coins),
                              const SizedBox(width: 8),
                              KeyChip(
                                keysCount: progress.keys,
                                onTap: () {
                                  audio.playTileTap();
                                  context.push(AppRoutes.treasure);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Winding trail scrolling through all 6 worlds (60 levels)
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.only(bottom: AppSizes.spaceLg),
                itemCount: WorldInfo.allWorlds.length,
                itemBuilder: (context, index) {
                  final world = WorldInfo.allWorlds[index];
                  return _WorldTrailSection(
                    world: world,
                    progress: progress,
                    testUnlock: testUnlock,
                    showHeader: index > 0,
                    onLevelTap: (levelId) {
                      audio.playTileTap();
                      context.push('/game/$levelId');
                    },
                    onLockedWorldTap: (lockedWorld) {
                      audio.playTileTap();
                      _showWorldLockedDialog(context, progress, lockedWorld);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  Future<void> _showWorldLockedDialog(
    BuildContext context,
    Progress progress,
    WorldInfo world,
  ) {
    final needed = progress.starsNeededForWorld(world);
    final prevMasterId = world.previousMasterLevelId;
    final prevMaster =
        prevMasterId == null ? null : WorldInfo.forMasterLevel(prevMasterId);
    final prevMissing =
        prevMasterId != null && progress.starsForLevel(prevMasterId) <= 0;
    final headline = needed > 0
        ? 'Need $needed more stars'
        : (prevMaster != null ? 'Pass ${prevMaster.masterTitle} first!' : world.name);
    final detail = needed > 0 && prevMissing && prevMaster != null
        ? 'Also complete ${prevMaster.masterTitle} (Level ${prevMaster.masterLevelId}).'
        : 'Collect stars in earlier worlds to open ${world.name}.';

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(AppSizes.spaceMd),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.outline, width: 3),
            boxShadow: const [
              BoxShadow(
                color: AppColors.buttonShadow,
                offset: Offset(0, 6),
                blurRadius: 0,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const LockSvgIcon(size: 40),
              const SizedBox(height: AppSizes.spaceXs),
              Text(
                headline,
                textAlign: TextAlign.center,
                style:
                    Theme.of(dialogContext).textTheme.headlineSmall?.copyWith(
                          color: AppColors.outline,
                        ),
              ),
              const SizedBox(height: 6),
              Text(
                detail,
                textAlign: TextAlign.center,
                style: Theme.of(dialogContext).textTheme.bodyMedium?.copyWith(
                      color: AppColors.outline,
                    ),
              ),
              const SizedBox(height: AppSizes.spaceMd),
              CartoonButton(
                label: AppStrings.goBackLabel,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.outline,
                onPressed: () => Navigator.of(dialogContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TotalStarsPill extends StatelessWidget {
  const _TotalStarsPill({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 42),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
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
        mainAxisSize: MainAxisSize.min,
        children: [
          const StarSvgIcon(size: 24, filled: true),
          const SizedBox(width: 6),
          Text(
            '$stars',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.outline,
                ),
          ),
        ],
      ),
    );
  }
}

class _WorldTrailSection extends StatelessWidget {
  const _WorldTrailSection({
    required this.world,
    required this.progress,
    required this.testUnlock,
    required this.showHeader,
    required this.onLevelTap,
    required this.onLockedWorldTap,
  });

  final WorldInfo world;
  final Progress progress;
  final bool testUnlock;
  final bool showHeader;
  final ValueChanged<int> onLevelTap;
  final ValueChanged<WorldInfo> onLockedWorldTap;

  static const double _rowHeight = 104.0;
  // Normalized X centers mimicking Map.dc.html S-curve winding path
  static const List<double> _xPattern = [
    0.24,
    0.72,
    0.50,
    0.22,
    0.62,
    0.74,
    0.34,
    0.22,
    0.62,
    0.50,
  ];

  @override
  Widget build(BuildContext context) {
    final levelIds = world.levelIds;
    final mapHeight = levelIds.length * _rowHeight + 48;
    final worldUnlocked = testUnlock || progress.isWorldUnlocked(world);
    final starsNeeded = progress.starsNeededForWorld(world);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSizes.spaceMd,
              AppSizes.spaceMd,
              AppSizes.spaceMd,
              AppSizes.spaceXs,
            ),
            child: Row(
              children: [
                CartoonAnimal(
                  animal: world.animal,
                  size: 46,
                  equippedItems: progress.outfitFor(world.animal),
                ),
                const SizedBox(width: AppSizes.spaceXs),
                Expanded(
                  child: Text(
                    world.name,
                    style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.surface,
                          shadows: const [
                            Shadow(
                              color: AppColors.outline,
                              offset: Offset(0, 4),
                              blurRadius: 0,
                            ),
                          ],
                        ),
                  ),
                ),
                if (!worldUnlocked)
                  CartoonPressable(
                    onTap: () => onLockedWorldTap(world),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lockedSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.outline, width: 2.5),
                        boxShadow: const [
                          BoxShadow(
                            color: AppColors.buttonShadow,
                            offset: Offset(0, 3),
                            blurRadius: 0,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const LockSvgIcon(size: 18),
                          const SizedBox(width: 4),
                          Text(
                            starsNeeded > 0
                                ? 'Need $starsNeeded more stars'
                                : 'Locked',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.outline,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final nodeCenters = <Offset>[
              for (var i = 0; i < levelIds.length; i++)
                Offset(
                  width * _xPattern[i % _xPattern.length],
                  i * _rowHeight + 56,
                ),
            ];

            return SizedBox(
              height: mapHeight,
              width: width,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _JungleTrailPainter(
                        centers: nodeCenters,
                        showPond: world.animal != AnimalType.monkey,
                      ),
                    ),
                  ),
                  for (var i = 0; i < levelIds.length; i++) ...[
                    Builder(
                      builder: (context) {
                        final id = levelIds[i];
                        final isMaster = WorldInfo.isMasterLevel(id);
                        final unlocked = testUnlock ||
                            (progress.isLevelUnlocked(id) && worldUnlocked);
                        final isCurrent = id == progress.highestUnlocked;
                        final c = nodeCenters[i];
                        final nodeW = isCurrent ? 84.0 : 68.0;

                        return Positioned(
                          left: c.dx - nodeW / 2,
                          top: c.dy - (isCurrent ? 38 : 30),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              LevelTileCard(
                                levelId: id,
                                unlocked: unlocked,
                                stars: progress.starsForLevel(id),
                                isCurrentNext: isCurrent,
                                isMaster: isMaster,
                                masterTier: isMaster
                                    ? progress.trophyForMaster(id)
                                    : null,
                                onUnlockedTap: () => onLevelTap(id),
                                onLockedTap: !worldUnlocked
                                    ? () => onLockedWorldTap(world)
                                    : null,
                              ),
                              if (isCurrent) ...[
                                const SizedBox(width: 4),
                                Transform.translate(
                                  offset: const Offset(0, -18),
                                  child: CartoonAnimal(
                                    animal: world.animal,
                                    size: 56,
                                    equippedItems:
                                        progress.outfitFor(world.animal),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _JungleTrailPainter extends CustomPainter {
  const _JungleTrailPainter({
    required this.centers,
    required this.showPond,
  });

  final List<Offset> centers;
  final bool showPond;

  @override
  void paint(Canvas canvas, Size size) {
    if (centers.isEmpty) return;

    // Decorative jungle bushes (#1F6B43)
    _drawBush(canvas, Offset(size.width * 0.04, 140));
    _drawBush(canvas, Offset(size.width * 0.72, 260));
    _drawBush(canvas, Offset(size.width * 0.05, 520));
    _drawBush(canvas, Offset(size.width * 0.74, 720));

    // Blue pond with white waves (#2F6FDE) matching Map.dc.html
    final pondCenter = Offset(
      showPond ? size.width * 0.76 : size.width * 0.22,
      showPond ? 450 : 620,
    );
    final pondRect = Rect.fromCenter(center: pondCenter, width: 112, height: 60);
    canvas.drawOval(pondRect, Paint()..color = AppColors.waterDeep);
    canvas.drawOval(
      pondRect,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    final wavePaint = Paint()
      ..color = AppColors.surface
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(pondCenter.dx - 18, pondCenter.dy - 6)
        ..quadraticBezierTo(pondCenter.dx - 4, pondCenter.dy - 14, pondCenter.dx + 8, pondCenter.dy - 6),
      wavePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(pondCenter.dx - 2, pondCenter.dy + 10)
        ..quadraticBezierTo(pondCenter.dx + 12, pondCenter.dy + 2, pondCenter.dx + 24, pondCenter.dy + 10),
      wavePaint,
    );

    // Sage-grey decorative rock (#B9C6BC)
    final rock = Path()
      ..moveTo(size.width * 0.80, 96)
      ..lineTo(size.width * 0.85, 64)
      ..lineTo(size.width * 0.92, 72)
      ..lineTo(size.width * 0.95, 96)
      ..close();
    canvas.drawPath(rock, Paint()..color = AppColors.lockedSurface);
    canvas.drawPath(
      rock,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );

    // Smooth winding trail connecting all level nodes
    final path = Path()..moveTo(centers.first.dx, centers.first.dy);
    for (var i = 0; i < centers.length - 1; i++) {
      final p0 = centers[i];
      final p1 = centers[i + 1];
      final midY = (p0.dy + p1.dy) / 2;
      path.cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 48
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.sandPath
        ..style = PaintingStyle.stroke
        ..strokeWidth = 40
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // Dashed brown center line (#B86B35)
    final dashPaint = Paint()
      ..color = AppColors.woodSign
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 22.0) {
        final end = (d + 4.0).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(d, end), dashPaint);
      }
    }
  }

  void _drawBush(Canvas canvas, Offset origin) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    final bush = Path()
      ..moveTo(0, 34)
      ..arcToPoint(const Offset(22, 4), radius: const Radius.circular(22))
      ..arcToPoint(const Offset(74, 0), radius: const Radius.circular(30))
      ..arcToPoint(const Offset(96, 34), radius: const Radius.circular(24))
      ..close();
    canvas.drawPath(bush, Paint()..color = AppColors.forestDark);
    canvas.drawPath(
      bush,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _JungleTrailPainter oldDelegate) =>
      oldDelegate.centers != centers || oldDelegate.showPond != showPond;
}
