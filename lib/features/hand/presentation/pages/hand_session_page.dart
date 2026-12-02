part of '_pages.dart';

/// Live hand exercise screen: camera preview with the hand overlay, rep
/// counter, the tracked value, a cue banner and an always-visible stop button.
class HandSessionPage extends StatelessWidget {
  const HandSessionPage({
    required this.exercise,
    super.key,
    this.createSource = HandDetectionService.new,
  });

  final HandExercise exercise;
  final HandSource Function() createSource;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          HandSessionCubit(source: createSource(), exercise: exercise)..start(),
      child: _HandSessionView(exercise: exercise),
    );
  }
}

class _HandSessionView extends StatelessWidget {
  const _HandSessionView({required this.exercise});

  final HandExercise exercise;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MainAppBar(title: exercise.nameId, showBack: true),
      body: SafeArea(
        child: BlocBuilder<HandSessionCubit, HandSessionState>(
          builder: (context, state) => switch (state) {
            HandSessionInitializing() => const LoadingView(
              message: 'Menyiapkan kamera...',
            ),
            HandSessionFailed(:final failure) => EmptyState(
              icon: Icons.videocam_off_outlined,
              title: 'Pengenal tangan tidak dapat dipakai',
              message: failure.message,
              actionLabel: 'Kembali',
              onAction: () => Navigator.of(context).maybePop(),
            ),
            HandSessionRunning() => _RunningView(
              exercise: exercise,
              state: state,
            ),
          },
        ),
      ),
    );
  }
}

class _RunningView extends StatelessWidget {
  const _RunningView({required this.exercise, required this.state});

  final HandExercise exercise;
  final HandSessionRunning state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HandSessionCubit>();
    final cue = _cueFor(state);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        children: [
          // SegmentedButton ignores a minimumSize style, so the height comes
          // from the box.
          SizedBox(
            width: double.infinity,
            height: AppTheme.minTouchTarget,
            child: SegmentedButton<BodySide>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(textStyle: FontTheme.labelLarge),
              segments: const [
                ButtonSegment(value: BodySide.left, label: Text('Kiri')),
                ButtonSegment(value: BodySide.right, label: Text('Kanan')),
              ],
              selected: {state.side},
              onSelectionChanged: (sides) => cubit.selectSide(sides.first),
            ),
          ),
          const SizedBox(height: 8),
          StatusChip(
            label: state.frameOk ? 'Tangan terlihat' : 'Tangan belum terlihat',
            tone: state.frameOk ? FeedbackTone.good : FeedbackTone.warning,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Center(
              child: HandPreview(
                controller: cubit.source.controller,
                frame: state.frame,
                selectedSide: state.side,
                mirror: cubit.source.isFrontCamera,
                overlay: cue == null
                    ? null
                    : FeedbackBanner.overlay(message: cue.$1, tone: cue.$2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _Counter(exercise: exercise, state: state),
          const SizedBox(height: 8),
          _Diagnostics(state: state),
          const SizedBox(height: 8),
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

  /// One cue at a time, most important first.
  (String, FeedbackTone)? _cueFor(HandSessionRunning s) {
    if (!s.frameOk) {
      final seen = s.analysis.detectedSides;
      if (seen.isNotEmpty && !seen.contains(s.side)) {
        final label = seen.contains(BodySide.left) ? 'kiri' : 'kanan';
        return (
          'Yang terlihat tangan $label. Ganti pilihan Kiri atau Kanan.',
          FeedbackTone.warning,
        );
      }
      return (
        'Dekatkan tangan ke kamera, sekitar 30-50 cm.',
        FeedbackTone.warning,
      );
    }
    if (s.phase == RepPhase.active) {
      return ('Bagus! Pertahankan.', FeedbackTone.good);
    }
    return null;
  }
}

class _Counter extends StatelessWidget {
  const _Counter({required this.exercise, required this.state});

  final HandExercise exercise;
  final HandSessionRunning state;

  @override
  Widget build(BuildContext context) {
    final metric = state.metric;
    final unit = exercise.metric.unit;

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
              exercise.metric.labelId,
              style: FontTheme.bodySmall.copyWith(
                color: BaseColors.textSecondary,
              ),
            ),
            Text(
              metric == null ? '-' : '${metric.round()}$unit',
              style: FontTheme.headlineLarge.copyWith(
                color: BaseColors.textPrimary,
              ),
            ),
            Text(
              'Target ${exercise.targetMin.round()}-'
              '${exercise.targetMax.round()}$unit',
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

/// A small line of numbers for checking the hand pipeline on a device: which
/// hands the model sees (and the raw label), analysed frames per second,
/// skipped frames and the RGB conversion time. Temporary, until hand
/// exercises move into Test Mode.
class _Diagnostics extends StatelessWidget {
  const _Diagnostics({required this.state});

  final HandSessionRunning state;

  @override
  Widget build(BuildContext context) {
    final seen = state.analysis.detectedSides;
    final sides = seen.isEmpty
        ? 'tidak ada'
        : seen.map((s) => s == BodySide.left ? 'kiri' : 'kanan').join(', ');
    final score = state.analysis.handednessScore;

    return Text(
      'Terdeteksi: $sides'
      '${score == null ? '' : ' (${score.toStringAsFixed(2)})'}'
      '  |  ${state.fps.toStringAsFixed(0)} fps'
      '  |  lewat ${state.droppedFrames}'
      '  |  konversi ${state.conversionMs.toStringAsFixed(1)} ms',
      textAlign: TextAlign.center,
      style: FontTheme.labelSmall.copyWith(color: BaseColors.textSecondary),
    );
  }
}
