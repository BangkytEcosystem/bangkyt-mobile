part of '_widgets.dart';

/// Large on-screen cue shown alongside spoken feedback: color, icon and
/// big text, so it works for users who cannot hear the voice.
class FeedbackBanner extends StatelessWidget {
  const FeedbackBanner({
    required this.message,
    super.key,
    this.tone = FeedbackTone.info,
  });

  final String message;
  final FeedbackTone tone;

  @override
  Widget build(BuildContext context) {
    final style = _toneStyle(tone);

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: style.background,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Icon(style.icon, size: 32, color: style.foreground),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: FontTheme.titleMedium.copyWith(color: style.foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
