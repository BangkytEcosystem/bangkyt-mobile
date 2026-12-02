part of '_pages.dart';

/// Live exercise screen: camera preview with skeleton, rep counter, the
/// tracked angle, a cue banner and an always-visible stop button.
class SessionPage extends StatelessWidget {
  const SessionPage({
    required this.exercise,
    super.key,
    this.createSource = PoseDetectionService.new,
  });

  static const String routePattern = '/session/:id';

  static String location(String exerciseId) => '/session/$exerciseId';

  final PoseExercise exercise;
  final PoseSource Function() createSource;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          SessionCubit(source: createSource(), exercise: exercise)..start(),
      child: _SessionView(exercise: exercise),
    );
  }
}

class _SessionView extends StatelessWidget {
  const _SessionView({required this.exercise});

  final PoseExercise exercise;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MainAppBar(title: exercise.nameId, showBack: true),
      body: SafeArea(
        child: BlocBuilder<SessionCubit, SessionState>(
          builder: (context, state) => switch (state) {
            SessionInitializing() => const LoadingView(
              message: 'Menyiapkan kamera...',
            ),
            SessionFailed(:final failure) => EmptyState(
              icon: Icons.videocam_off_outlined,
              title: 'Kamera tidak dapat dipakai',
              message: failure.message,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
            SessionRunning() => _RunningView(exercise: exercise, state: state),
          },
        ),
      ),
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({required this.exercise, required this.state});

  final PoseExercise exercise;
  final SessionRunning state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionCubit>();
    final cue = _cueFor(state);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<BodySide>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    minimumSize: const Size(0, AppTheme.minTouchTarget),
                    textStyle: FontTheme.labelLarge,
                  ),
                  segments: const [
                    ButtonSegment(value: BodySide.left, label: Text('Kiri')),
                    ButtonSegment(value: BodySide.right, label: Text('Kanan')),
                  ],
                  selected: {state.side},
                  onSelectionChanged: (sides) => cubit.selectSide(sides.first),
                ),
              ),
              const SizedBox(width: 12),
              StatusChip(
                label: state.frameOk
                    ? 'Tubuh terlihat'
                    : 'Tubuh belum terlihat',
                tone: state.frameOk ? FeedbackTone.good : FeedbackTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: _Preview(
                controller: cubit.source.controller,
                frame: state.frame,
                mirror: cubit.source.isFrontCamera,
                labels: _labels(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Counter(exercise: exercise, state: state),
          const SizedBox(height: 12),
          if (cue != null) FeedbackBanner(message: cue.$1, tone: cue.$2),
          if (cue != null) const SizedBox(height: 12),
          MainButton(
            label: 'Berhenti',
            variant: ButtonVariant.danger,
            leftIcon: Icons.stop_circle_outlined,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Map<PoseLandmarkType, String> _labels() {
    final metric = state.metric;
    final anchor = angleCatalog[exercise.angleName(state.side)]?.mid;
    if (metric == null || anchor == null) return const {};
    return {anchor: '${metric.round()}°'};
  }

  /// One cue at a time, most important first.
  (String, FeedbackTone)? _cueFor(SessionRunning s) {
    if (!s.frameOk) {
      return (
        'Posisikan tubuh bagian atas di dalam bingkai.',
        FeedbackTone.warning,
      );
    }
    if (!s.baselineReady) {
      return ('Duduk tegak dan rileks sebentar.', FeedbackTone.info);
    }
    if (s.compensation.contains(Compensation.shoulderElevation)) {
      return ('Turunkan bahu, rileks.', FeedbackTone.warning);
    }
    if (s.compensation.contains(Compensation.trunkLean)) {
      return ('Tegakkan badan.', FeedbackTone.warning);
    }
    if (s.phase == RepPhase.active) {
      return ('Bagus! Pertahankan.', FeedbackTone.good);
    }
    return null;
  }
}

class _Preview extends StatelessWidget {
  const _Preview({
    required this.controller,
    required this.frame,
    required this.mirror,
    required this.labels,
  });

  final CameraController? controller;
  final PoseFrame? frame;
  final bool mirror;
  final Map<PoseLandmarkType, String> labels;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final pose = frame?.pose;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: controller == null || !controller.value.isInitialized
          ? const AspectRatio(
              aspectRatio: 3 / 4,
              child: ColoredBox(color: Colors.black),
            )
          : AspectRatio(
              aspectRatio: 1 / controller.value.aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(controller),
                  if (pose != null)
                    CustomPaint(
                      painter: PosePainter(
                        pose: pose,
                        imageSize: frame!.imageSize,
                        mirror: mirror,
                        labels: labels,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.exercise, required this.state});

  final PoseExercise exercise;
  final SessionRunning state;

  @override
  Widget build(BuildContext context) {
    final metric = state.metric;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengulangan',
                style: FontTheme.bodySmall.copyWith(
                  color: BaseColors.textSecondary,
                ),
              ),
              Text(
                '${state.repCount} / ${exercise.reps}',
                style: FontTheme.displayLarge.copyWith(
                  color: BaseColors.primary,
                ),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'Sudut',
              style: FontTheme.bodySmall.copyWith(
                color: BaseColors.textSecondary,
              ),
            ),
            Text(
              metric == null ? '-' : '${metric.round()}°',
              style: FontTheme.headlineLarge.copyWith(
                color: BaseColors.textPrimary,
              ),
            ),
            Text(
              'Target ${exercise.targetMin.round()}-${exercise.targetMax.round()}°',
              style: FontTheme.bodySmall.copyWith(
                color: BaseColors.textSecondary,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
