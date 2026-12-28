import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../constants/app_sizes.dart';
import '../theme/app_colors.dart';
import 'cartoon_button.dart';
import 'svg_assets.dart';

/// Key counter pill rendering `assets/images/items/key.svg`.
class KeyChip extends StatelessWidget {
  const KeyChip({
    super.key,
    required this.keysCount,
    this.onTap,
    this.prefix = '',
    this.suffix = '',
  });

  final int keysCount;
  final VoidCallback? onTap;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final chip = Semantics(
      label: '$keysCount keys',
      button: onTap != null,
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
            const KeyIcon(size: 28),
            const SizedBox(width: 6),
            Text(
              '$prefix$keysCount$suffix',
              style: textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
      ),
    );

    if (onTap == null) return chip;
    return CartoonPressable(onTap: onTap, pressOffset: 3.0, child: chip);
  }
}

/// Bundled SVG sky-blue key icon (`items/key.svg`).
class KeyIcon extends StatelessWidget {
  const KeyIcon({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      SvgAssets.key,
      width: size,
      height: size,
      semanticsLabel: 'Key',
    );
  }
}
