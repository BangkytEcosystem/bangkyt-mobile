import 'package:flutter/material.dart';

/// Brand palette: deep teal `#0F5C63`, amber `#F2A33A`, cream `#FFF6E5`,
/// charcoal `#1E2A2E`. Ramps are hand-picked around those anchors.
abstract final class BaseColors {
  // Teal ramp, anchored on the brand teal at 700.
  static const Color primary50 = Color(0xFFE6F4F5);
  static const Color primary100 = Color(0xFFC2E4E7);
  static const Color primary200 = Color(0xFF98D1D5);
  static const Color primary300 = Color(0xFF6BBBC1);
  static const Color primary400 = Color(0xFF3FA3AA);
  static const Color primary500 = Color(0xFF1E8A92);
  static const Color primary600 = Color(0xFF14727A);
  static const Color primary700 = Color(0xFF0F5C63);
  static const Color primary800 = Color(0xFF0B464C);
  static const Color primary900 = Color(0xFF072F33);
  static const Color primary = primary700;

  // Amber ramp, anchored on the brand amber at 500.
  static const Color secondary50 = Color(0xFFFEF6E7);
  static const Color secondary100 = Color(0xFFFCE8C3);
  static const Color secondary200 = Color(0xFFF9D58F);
  static const Color secondary300 = Color(0xFFF6C062);
  static const Color secondary400 = Color(0xFFF4B04C);
  static const Color secondary500 = Color(0xFFF2A33A);
  static const Color secondary600 = Color(0xFFD9871A);
  static const Color secondary700 = Color(0xFFB16B12);
  static const Color secondary800 = Color(0xFF8A520E);
  static const Color secondary900 = Color(0xFF63390A);
  static const Color secondary = secondary500;

  // Brand cream, kept for accents; page background and surfaces are pure white.
  static const Color cream = Color(0xFFFFF6E5);

  // Neutrals.
  static const Color background = Color(0xFFFFFFFF);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color border = Color(0xFFDDE3E4);
  static const Color textPrimary = Color(0xFF1E2A2E);
  static const Color textSecondary = Color(0xFF4F5E63);
  static const Color textDisabled = Color(0xFF9AA5A8);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Feedback.
  static const Color success = Color(0xFF2E7D32);
  static const Color successLight = Color(0xFFE3F3E4);
  static const Color warning = Color(0xFFB16B12);
  static const Color warningLight = secondary100;
  static const Color error = Color(0xFFB3261E);
  static const Color errorLight = Color(0xFFFBE4E2);
  static const Color info = primary700;
  static const Color infoLight = primary50;
}
