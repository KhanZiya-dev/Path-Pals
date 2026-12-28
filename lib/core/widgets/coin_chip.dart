import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';
import 'svg_assets.dart';

/// Coin counter pill rendering `assets/images/items/coin.svg`.
class CoinChip extends StatelessWidget {
  const CoinChip({
    super.key,
    required this.coins,
    this.prefix = '',
    this.suffix = '',
  });

  final int coins;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      label: '$coins coins',
      child: Container(
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.fromLTRB(6, 4, 12, 4),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(20),
            bottomRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
          ),
          border: Border.all(
            color: AppColors.outline,
            width: AppSizes.outlineWidth,
          ),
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
            const CoinIcon(size: 28),
            const SizedBox(width: 6),
            Text(
              '$prefix$coins$suffix',
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bundled SVG coin icon (`items/coin.svg`).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      SvgAssets.coin,
      width: size,
      height: size,
      semanticsLabel: 'Coin',
    );
  }
}
