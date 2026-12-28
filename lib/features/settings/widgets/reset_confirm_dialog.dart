import 'package:flutter/material.dart';

import '../../../core/constants/app_sizes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/cartoon_button.dart';
import '../../../core/widgets/wood_banner.dart';

/// Flat cartoon confirmation card shown after passing the Grown-ups gate
/// (thick `#14213D` outlines, hard bottom shadow, zero Material icon look).
class ResetConfirmDialog extends StatelessWidget {
  const ResetConfirmDialog({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => const ResetConfirmDialog(),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        padding: const EdgeInsets.all(AppSizes.spaceMd),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(30),
            bottomRight: Radius.circular(26),
            bottomLeft: Radius.circular(28),
          ),
          border: Border.all(color: AppColors.outline, width: 4),
          boxShadow: const [
            BoxShadow(
              color: AppColors.buttonShadow,
              offset: Offset(0, 8),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const WoodBanner(
              title: AppStrings.resetConfirmTitle,
              fontSize: 26,
              angle: -0.025,
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            ),
            const SizedBox(height: AppSizes.spaceMd),
            Text(
              AppStrings.resetConfirmBody,
              style: textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSizes.spaceMd),
            Row(
              children: [
                Expanded(
                  child: CartoonButton(
                    label: AppStrings.cancelLabel,
                    backgroundColor: AppColors.surface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceSm,
                      vertical: AppSizes.spaceSm,
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: AppSizes.spaceSm),
                Expanded(
                  child: CartoonButton(
                    label: AppStrings.confirmResetLabel,
                    backgroundColor: AppColors.danger,
                    foregroundColor: AppColors.surface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSizes.spaceSm,
                      vertical: AppSizes.spaceSm,
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
