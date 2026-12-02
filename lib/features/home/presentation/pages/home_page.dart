part of '_pages.dart';

/// "Hari ini": the exercises to do today. Still the in-code pose exercises;
/// a real schedule comes with the summary and local storage step.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  /// Pose exercises first, then hand exercises: (id, name, reps).
  static final List<(String, String, int)> _today = [
    for (final e in poseExercises) (e.id, e.nameId, e.reps),
    for (final e in handExercises) (e.id, e.nameId, e.reps),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: MainAppBar(
        title: 'Hari ini',
        onTitleLongPress: () => context.push(TestModePage.route),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Text(
            'Latihan hari ini',
            style: textTheme.headlineLarge?.copyWith(
              color: BaseColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          for (final (id, name, reps) in _today)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ExerciseCard(
                title: name,
                subtitle: '$reps pengulangan',
                onTap: () => context.push(SessionPage.location(id)),
              ),
            ),
          if (kDebugMode) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: MainButton(
                label: 'Galeri widget (debug)',
                styleType: ButtonStyleType.outlined,
                expand: false,
                leftIcon: Icons.widgets_outlined,
                onPressed: () => context.push(WidgetShowcasePage.route),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
