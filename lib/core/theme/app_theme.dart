import 'package:flutter/material.dart';

import '../constants/app_sizes.dart';
import 'app_colors.dart';
import 'app_typography.dart';

/// Global Material theme matching Path Pals cartoon design system.
abstract final class AppTheme {
  static ThemeData get light {
    final colorScheme = const ColorScheme.light(
      primary: AppColors.primary,
      onPrimary: AppColors.textDark,
      secondary: AppColors.secondary,
      onSecondary: AppColors.surface,
      tertiary: AppColors.accent,
      onTertiary: AppColors.textDark,
      error: AppColors.danger,
      onError: AppColors.surface,
      surface: AppColors.surface,
      onSurface: AppColors.textDark,
      outline: AppColors.outline,
    );

    final shape20 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusCard),
      side: const BorderSide(
        color: AppColors.outline,
        width: AppSizes.outlineWidth,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.skyBackground,
      textTheme: AppTypography.textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: AppTypography.heading,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        shape: shape20,
        margin: EdgeInsets.zero,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.surface,
        elevation: 0,
        shape: shape20,
        titleTextStyle: AppTypography.heading,
        contentTextStyle: AppTypography.body,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: AppColors.textDark,
          minimumSize: const Size(
            AppSizes.minTouchTarget,
            AppSizes.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.spaceMd,
            vertical: AppSizes.spaceSm,
          ),
          textStyle: AppTypography.button,
          elevation: 4,
          shadowColor: AppColors.buttonShadow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusButton),
            side: const BorderSide(
              color: AppColors.outline,
              width: AppSizes.outlineWidth,
            ),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            AppSizes.iconButtonSize,
            AppSizes.iconButtonSize,
          ),
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textDark,
          shape: const CircleBorder(
            side: BorderSide(
              color: AppColors.outline,
              width: AppSizes.outlineWidth,
            ),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(AppColors.surface),
        trackColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? AppColors.secondary
              : AppColors.lockedSurface;
        }),
        trackOutlineColor: WidgetStateProperty.all(AppColors.outline),
        trackOutlineWidth: WidgetStateProperty.all(AppSizes.outlineWidth),
      ),
    );
  }
}
