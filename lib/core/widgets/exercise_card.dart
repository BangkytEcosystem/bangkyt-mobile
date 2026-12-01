part of '_widgets.dart';

/// Big tappable card for one exercise on the "Hari ini" screen.
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    super.key,
    this.icon = Icons.accessibility_new,
    this.statusLabel,
    this.statusTone = FeedbackTone.info,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final IconData icon;
  final String? statusLabel;
  final FeedbackTone statusTone;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: BaseColors.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: BaseColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: BaseColors.primary50,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, size: 32, color: BaseColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: FontTheme.titleLarge.copyWith(
                        color: BaseColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: FontTheme.bodyMedium.copyWith(
                        color: BaseColors.textSecondary,
                      ),
                    ),
                    if (statusLabel != null) ...[
                      const SizedBox(height: 8),
                      StatusChip(label: statusLabel!, tone: statusTone),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                size: 32,
                color: BaseColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
