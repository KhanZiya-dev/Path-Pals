import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Offline bundled typography matching `Path Pals screens-project.zip`:
/// - `Gluten` (variable weight 700/800) for headings and buttons.
/// - `Andika` (400/700) for body text.
abstract final class AppTypography {
  static const String displayFamily = 'Gluten';
  static const String bodyFamily = 'Andika';

  static TextStyle _gluten({
    required double fontSize,
    required FontWeight fontWeight,
    Color color = AppColors.textDark,
    double? height,
  }) {
    final wght = fontWeight == FontWeight.w800 ? 800.0 : 700.0;
    return TextStyle(
      fontFamily: displayFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      fontVariations: [FontVariation('wght', wght)],
      color: color,
      height: height,
    );
  }

  static TextStyle _andika({
    required double fontSize,
    required FontWeight fontWeight,
    Color color = AppColors.textDark,
    double? height,
  }) {
    return TextStyle(
      fontFamily: bodyFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
    );
  }

  /// Title: 40 sp ExtraBold Gluten.
  static TextStyle get title => _gluten(
        fontSize: 40,
        fontWeight: FontWeight.w800,
        height: 1.08,
      );

  /// Headings: 28 sp ExtraBold Gluten.
  static TextStyle get heading => _gluten(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        height: 1.15,
      );

  /// Buttons: 22 sp ExtraBold Gluten.
  static TextStyle get button => _gluten(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        height: 1.15,
      );

  /// Body: 18 sp Bold Andika.
  static TextStyle get body => _andika(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.3,
      );

  /// Minimum readable text: 16 sp Bold Andika.
  static TextStyle get minimum => _andika(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        height: 1.3,
      );

  static TextTheme get textTheme => TextTheme(
        displayLarge: title,
        displayMedium: title.copyWith(fontSize: 36),
        displaySmall: heading.copyWith(fontSize: 32),
        headlineLarge: heading.copyWith(fontSize: 30),
        headlineMedium: heading,
        headlineSmall: heading.copyWith(fontSize: 24),
        titleLarge: button.copyWith(fontSize: 24),
        titleMedium: button,
        labelLarge: button,
        bodyLarge: body,
        bodyMedium: minimum,
        bodySmall: minimum,
      );
}
