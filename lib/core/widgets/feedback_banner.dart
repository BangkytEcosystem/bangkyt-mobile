part of '_widgets.dart';

/// Large on-screen cue shown alongside spoken feedback: color, icon and
/// big text, so it works for users who cannot hear the voice.
class FeedbackBanner extends StatelessWidget {
  const FeedbackBanner({
    required this.message,
    super.key,
    this.tone = FeedbackTone.info,
    this.compact = false,
    this.opacity = 1,
  });

  /// A smaller, see-through banner to draw over the camera preview.
  const FeedbackBanner.overlay({
    required this.message,
    super.key,
    this.tone = FeedbackTone.info,
  }) : compact = true,
       opacity = overlayOpacity;

  /// How opaque the overlay's background is. Text and icon stay fully opaque.
  /// Lower values let more of the camera through but make the tinted text
  /// harder to read on a dark picture: at 0.85 the lowest contrast over pure
  /// black is about 3.1:1 (green tone); at 0.8 it falls below 3:1.
  static const double overlayOpacity = 0.85;

  final String message;
  final FeedbackTone tone;

  /// Smaller padding, icon and text for tight spaces.
  final bool compact;

  /// Opacity of the background only, 0-1.
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final style = _toneStyle(tone);

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: compact ? 40 : 56),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 8 : 14,
        ),
        decoration: BoxDecoration(
          color: style.background.withValues(alpha: opacity),
          borderRadius: BorderRadius.circular(compact ? 12 : 16),
        ),
        child: Row(
          children: [
            Icon(style.icon, size: compact ? 24 : 32, color: style.foreground),
            SizedBox(width: compact ? 8 : 12),
            Expanded(
              child: Text(
                message,
                style: (compact ? FontTheme.labelLarge : FontTheme.titleMedium)
                    .copyWith(color: style.foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
