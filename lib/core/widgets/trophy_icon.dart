import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../data/models/world_info.dart';
import '../theme/app_colors.dart';
import 'svg_assets.dart';

/// Flat vector trophy icon rendered from the bundled `assets/images/trophies/` SVGs.
class TrophyIcon extends StatelessWidget {
  const TrophyIcon({
    super.key,
    required this.size,
    this.tier,
  });

  final double size;

  /// When `null`, renders the empty locked trophy SVG.
  final TrophyTier? tier;

  static Color fillFor(TrophyTier? tier) => switch (tier) {
        TrophyTier.gold => AppColors.primary,
        TrophyTier.silver => const Color(0xFFD9E2EC),
        TrophyTier.bronze => const Color(0xFFD18A47),
        null => AppColors.lockedSurface,
      };

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: SvgPicture.asset(
        SvgAssets.trophyPath(tier),
        fit: BoxFit.contain,
      ),
    );
  }
}

/// Small flat badge shown on Master Level map nodes (`10, 20, ..., 60`).
class MasterNodeBadge extends StatelessWidget {
  const MasterNodeBadge({
    super.key,
    required this.tier,
    this.size = 24,
  });

  final TrophyTier? tier;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: tier != null ? TrophyIcon.fillFor(tier) : AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.outline, width: 2),
      ),
      child: TrophyIcon(size: size - 6, tier: tier),
    );
  }
}
