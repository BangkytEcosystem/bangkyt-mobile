import 'package:bangkyt/core/themes/base_colors.dart';
import 'package:bangkyt/core/themes/font_theme.dart';
import 'package:flutter/material.dart';

abstract final class AppTheme {
  /// Minimum touch target height (CLAUDE.md section 7).
  static const double minTouchTarget = 56;

  static const Size _buttonMinimumSize = Size(64, minTouchTarget);

  static const _buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(16)),
  );

  static ThemeData get light {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: BaseColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: BaseColors.primary,
          onPrimary: BaseColors.onPrimary,
          secondary: BaseColors.secondary,
          onSecondary: BaseColors.textPrimary,
          error: BaseColors.error,
          surface: BaseColors.surface,
          onSurface: BaseColors.textPrimary,
          // `outline` also colors the thumb of an off Switch, so it must stay
          // dark; the light hairline color goes in `outlineVariant`.
          outline: BaseColors.textSecondary,
          outlineVariant: BaseColors.border,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: FontTheme.fontFamily,
      scaffoldBackgroundColor: BaseColors.background,
      colorScheme: colorScheme,
      textTheme: FontTheme.textTheme.apply(
        bodyColor: BaseColors.textPrimary,
        displayColor: BaseColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: BaseColors.background,
        foregroundColor: BaseColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: FontTheme.titleLarge.copyWith(
          color: BaseColors.textPrimary,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BaseColors.onPrimary
              : BaseColors.textSecondary,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? BaseColors.primary
              : BaseColors.border,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.transparent
              : BaseColors.textSecondary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: _buttonMinimumSize,
          shape: _buttonShape,
          textStyle: FontTheme.labelLarge,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: _buttonMinimumSize,
          shape: _buttonShape,
          textStyle: FontTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: _buttonMinimumSize,
          shape: _buttonShape,
          textStyle: FontTheme.labelLarge,
          side: const BorderSide(color: BaseColors.primary, width: 2),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: _buttonMinimumSize,
          shape: _buttonShape,
          textStyle: FontTheme.labelLarge,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BaseColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: BaseColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: BaseColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: BaseColors.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: BaseColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: BaseColors.error, width: 2),
        ),
        labelStyle: FontTheme.bodyMedium.copyWith(
          color: BaseColors.textSecondary,
        ),
        hintStyle: FontTheme.bodyMedium.copyWith(
          color: BaseColors.textDisabled,
        ),
      ),
    );
  }
}
