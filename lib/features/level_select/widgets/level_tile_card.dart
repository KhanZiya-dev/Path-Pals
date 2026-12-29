import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/trophy_icon.dart';
import '../../../data/models/world_info.dart';
import '../../../game/widgets/cartoon_props.dart';

/// Oval winding-trail map node matching `Map.dc.html` using `lock.svg`,
/// `star_full.svg`/`star_empty.svg`, and flat Master badges on `10, 20..60`.
class LevelTileCard extends StatefulWidget {
  const LevelTileCard({
    super.key,
    required this.levelId,
    required this.unlocked,
    required this.stars,
    required this.isCurrentNext,
    required this.onUnlockedTap,
    this.isMaster = false,
    this.masterTier,
    this.onLockedTap,
  });

  final int levelId;
  final bool unlocked;
  final int stars;
  final bool isCurrentNext;
  final VoidCallback onUnlockedTap;
  final bool isMaster;
  final TrophyTier? masterTier;
  final VoidCallback? onLockedTap;

  @override
  State<LevelTileCard> createState() => _LevelTileCardState();
}

class _LevelTileCardState extends State<LevelTileCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.unlocked) {
      widget.onUnlockedTap();
    } else if (widget.onLockedTap != null) {
      _shakeController.forward(from: 0);
      widget.onLockedTap!();
    } else {
      _shakeController.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.isCurrentNext ? 84.0 : 68.0;
    final h = widget.isCurrentNext ? 76.0 : 60.0;
    final bgColor = !widget.unlocked
        ? AppColors.lockedSurface
        : (widget.isCurrentNext ? AppColors.surface : AppColors.primary);

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final dx = math.sin(_shakeController.value * 4 * math.pi) *
            6.0 *
            (1.0 - _shakeController.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CartoonPressable(
                onTap: _handleTap,
                child: Semantics(
                  button: true,
                  label: 'Level ${widget.levelId}'
                      '${widget.unlocked ? '' : ', locked'}',
                  child: Container(
                    width: w,
                    height: h,
                    decoration: BoxDecoration(
                      color: bgColor,
                      borderRadius: BorderRadius.all(
                        Radius.elliptical(w / 2, h / 2),
                      ),
                      border: Border.all(
                        color: AppColors.outline,
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: AppColors.buttonShadow,
                          offset: Offset(0, 6),
                          blurRadius: 0,
                        ),
                      ],
                    ),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${widget.levelId}',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontSize: 28,
                                color: AppColors.outline,
                              ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.isMaster)
                Positioned(
                  left: -10,
                  top: -12,
                  child: IgnorePointer(
                    child: MasterNodeBadge(
                      tier: widget.masterTier,
                      size: 28,
                    ),
                  ),
                ),
              if (!widget.unlocked)
                const Positioned(
                  right: -10,
                  top: -12,
                  child: IgnorePointer(
                    child: LockSvgIcon(size: 28),
                  ),
                ),
            ],
          ),
          if (widget.unlocked && widget.stars > 0) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return StarSvgIcon(
                  size: 20,
                  filled: index < widget.stars,
                );
              }),
            ),
          ],
        ],
      ),
    );
  }
}
