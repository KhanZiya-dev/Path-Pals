import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/app_durations.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/haptic_utils.dart';
import '../../core/widgets/svg_assets.dart';
import '../../data/models/animal_type.dart';
import '../../data/models/tile_data.dart';
import '../engine/game_controller.dart';
import 'cartoon_props.dart';

/// Performance-optimized SVG tile widget:
/// - Rebuilds only when its own [tile] / [visualTurns] / flags change.
/// - Wraps the rotating path SVG in a [RepaintBoundary] + [AnimatedRotation] (~160 ms).
/// - Shadow, border, lock, star, food, and lion stay completely still.
/// - Flat thick mango (`#FFB000`) hint highlight (zero blur glow, zero emojis).
class TileWidget extends StatefulWidget {
  const TileWidget({
    super.key,
    required this.tile,
    required this.animal,
    required this.size,
    required this.isInteractive,
    required this.onTap,
    this.visualTurns,
    this.isHinted = false,
    this.showTutorialHand = false,
    this.showLockBubble = false,
    this.starCollected = false,
    this.resetEpoch = 0,
  });

  final TileData tile;
  final AnimalType animal;
  final double size;
  final bool isInteractive;
  final VoidCallback onTap;

  /// Optional externally-tracked cumulative turns from [GameController]
  /// (tap `+0.25`, undo `-0.25`, reset/solution shortest path).
  final double? visualTurns;

  final bool isHinted;
  final bool showTutorialHand;
  final bool showLockBubble;
  final bool starCollected;
  final int resetEpoch;

  @override
  State<TileWidget> createState() => _TileWidgetState();
}

class _TileWidgetState extends State<TileWidget> with TickerProviderStateMixin {
  late double _localTurns;
  late final AnimationController _wiggleController;
  late final AnimationController _starCollectController;

  @override
  void initState() {
    super.initState();
    _localTurns = widget.visualTurns ?? (widget.tile.rotation * 0.25);
    _wiggleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _starCollectController = AnimationController(
      vsync: this,
      duration: AppDurations.starCollect,
    );
    if (widget.starCollected) {
      _starCollectController.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant TileWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.visualTurns != null) {
      _localTurns = widget.visualTurns!;
    } else if (widget.resetEpoch != oldWidget.resetEpoch) {
      final delta = GameController.shortestTurnDelta(
        oldWidget.tile.rotation,
        widget.tile.rotation,
      );
      _localTurns += delta;
    } else if (widget.tile.rotation != oldWidget.tile.rotation) {
      final delta = GameController.shortestTurnDelta(
        oldWidget.tile.rotation,
        widget.tile.rotation,
      );
      _localTurns += delta;
    }

    if (widget.starCollected && !oldWidget.starCollected) {
      _starCollectController.forward(from: 0);
    } else if (!widget.starCollected && oldWidget.starCollected) {
      _starCollectController.value = 0;
    }
  }

  @override
  void dispose() {
    _wiggleController.dispose();
    _starCollectController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (!widget.isInteractive) return;
    if (!widget.tile.isRotatable) {
      if (widget.tile.locked) {
        HapticUtils.mediumPop();
        _wiggleController.forward(from: 0);
      }
      widget.onTap();
      return;
    }
    HapticUtils.lightTap();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final tile = widget.tile;
    final highlighted =
        widget.isHinted || widget.showTutorialHand || widget.showLockBubble;
    final shadowHeight = widget.size < 54 ? 3.0 : 5.0;
    final svgPath = SvgAssets.tileSvgPath(tile);
    final isStartOrGoal =
        tile.type == TileType.start || tile.type == TileType.goal;
    final bgColor = isStartOrGoal
        ? AppColors.primary
        : (tile.isWater ? AppColors.waterDeep : AppColors.secondary);

    return RepaintBoundary(
      child: Semantics(
        button: tile.isRotatable,
        label: '${tile.type.name} tile',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleTap,
          child: AnimatedBuilder(
            animation: _wiggleController,
            builder: (context, child) {
              final wiggle = _wiggleController.value;
              final offsetX = wiggle == 0
                  ? 0.0
                  : math.sin(wiggle * 4 * math.pi) * 5.0 * (1.0 - wiggle);
              return Transform.translate(
                offset: Offset(offsetX, 0),
                child: child,
              );
            },
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(AppSizes.radiusTile),
                border: Border.all(
                  color: highlighted ? AppColors.primary : AppColors.outline,
                  width: highlighted ? 5.0 : 3.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.buttonShadow,
                    offset: Offset(0, shadowHeight),
                    blurRadius: 0,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // ONLY the path SVG rotates (shadow, border, lock, star, animal stay still).
                  if (svgPath != null)
                    RepaintBoundary(
                      child: AnimatedRotation(
                        turns: _localTurns,
                        duration: AppDurations.tileRotate,
                        curve: Curves.easeOutCubic,
                        child: SvgPicture.asset(
                          svgPath,
                          fit: BoxFit.cover,
                        ),
                      ),
                    )
                  else
                    // Start / Goal have no tile SVG -> flat mango tile + static rotated arm.
                    CustomPaint(
                      painter: _StartGoalArmPainter(
                        openings: tile.openings,
                        isWater: tile.isWater,
                      ),
                    ),

                  // Non-rotating overlays
                  if (tile.type == TileType.goal)
                    Center(
                      child: CartoonGoalFood(
                        animal: widget.animal,
                        size: widget.size * 0.62,
                      ),
                    ),
                  if (tile.type == TileType.lion)
                    Center(
                      child: CartoonLion(size: widget.size * 0.78),
                    ),
                  if (tile.hasStar)
                    AnimatedBuilder(
                      animation: _starCollectController,
                      builder: (context, child) {
                        final t = _starCollectController.value;
                        if (t >= 1.0) return const SizedBox.shrink();
                        final scale = t == 0
                            ? 1.0
                            : (t < 0.4 ? 1.0 + t : (1.4 - t) / 0.6)
                                .clamp(0.0, 1.5);
                        final dy = -t * widget.size * 0.55;
                        return Transform.translate(
                          offset: Offset(0, dy),
                          child: Transform.scale(
                            scale: scale,
                            child: Opacity(
                              opacity: (1.0 - t).clamp(0.0, 1.0),
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: Center(
                        child: StarSvgIcon(
                          size: widget.size * 0.44,
                          filled: true,
                        ),
                      ),
                    ),
                  if (tile.locked)
                    Positioned(
                      right: 4,
                      top: 4,
                      child: LockSvgIcon(size: widget.size * 0.24),
                    ),
                  if (widget.showLockBubble)
                    Positioned(
                      top: 3,
                      left: 3,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: AppColors.outline, width: 2),
                        ),
                        child: LockSvgIcon(size: widget.size * 0.20),
                      ),
                    ),
                  if (widget.showTutorialHand)
                    Positioned(
                      right: 4,
                      bottom: 4,
                      child: Semantics(
                        label: 'Tap to rotate',
                        child: _FlatTapPointer(
                          key: const ValueKey('tutorial_pointer'),
                          size: widget.size * 0.30,
                        ),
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

/// Draws the single connecting path arm on `start` and `goal` mango tiles
/// (which do not have standalone tile SVGs in `path_pals_assets.zip`).
class _StartGoalArmPainter extends CustomPainter {
  const _StartGoalArmPainter({
    required this.openings,
    required this.isWater,
  });

  final int openings;
  final bool isWater;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final roadColor =
        isWater ? const Color(0xFFA9DCF5) : AppColors.sandPath;
    final paint = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.34
      ..strokeCap = StrokeCap.butt;

    if ((openings & DirectionMask.north) != 0) {
      canvas.drawLine(center, Offset(center.dx, 0), paint);
    }
    if ((openings & DirectionMask.east) != 0) {
      canvas.drawLine(center, Offset(size.width, center.dy), paint);
    }
    if ((openings & DirectionMask.south) != 0) {
      canvas.drawLine(center, Offset(center.dx, size.height), paint);
    }
    if ((openings & DirectionMask.west) != 0) {
      canvas.drawLine(center, Offset(0, center.dy), paint);
    }
    canvas.drawCircle(
      center,
      size.width * 0.17,
      Paint()..color = roadColor,
    );
  }

  @override
  bool shouldRepaint(covariant _StartGoalArmPainter oldDelegate) =>
      oldDelegate.openings != openings || oldDelegate.isWater != isWater;
}

/// Flat geometric tap pointer (replaces hand emoji).
class _FlatTapPointer extends StatelessWidget {
  const _FlatTapPointer({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _FlatTapPointerPainter()),
    );
  }
}

class _FlatTapPointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final arrow = Path()
      ..moveTo(s * 0.18, s * 0.12)
      ..lineTo(s * 0.88, s * 0.45)
      ..lineTo(s * 0.56, s * 0.56)
      ..lineTo(s * 0.45, s * 0.88)
      ..close();
    canvas.drawPath(arrow, Paint()..color = AppColors.surface);
    canvas.drawPath(
      arrow,
      Paint()
        ..color = AppColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = (s * 0.11).clamp(1.6, 2.8)
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
