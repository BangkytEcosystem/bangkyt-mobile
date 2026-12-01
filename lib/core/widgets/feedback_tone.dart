part of '_widgets.dart';

/// Shared look for status chips and feedback banners. Every tone pairs
/// color with an icon so meaning never relies on color alone.
enum FeedbackTone { good, warning, error, info }

class _ToneStyle {
  const _ToneStyle({
    required this.background,
    required this.foreground,
    required this.icon,
  });

  final Color background;
  final Color foreground;
  final IconData icon;
}

_ToneStyle _toneStyle(FeedbackTone tone) => switch (tone) {
  FeedbackTone.good => const _ToneStyle(
    background: BaseColors.successLight,
    foreground: BaseColors.success,
    icon: Icons.check_circle,
  ),
  FeedbackTone.warning => const _ToneStyle(
    background: BaseColors.warningLight,
    foreground: BaseColors.secondary900,
    icon: Icons.info,
  ),
  FeedbackTone.error => const _ToneStyle(
    background: BaseColors.errorLight,
    foreground: BaseColors.error,
    icon: Icons.error,
  ),
  FeedbackTone.info => const _ToneStyle(
    background: BaseColors.infoLight,
    foreground: BaseColors.primary800,
    icon: Icons.info_outline,
  ),
};
