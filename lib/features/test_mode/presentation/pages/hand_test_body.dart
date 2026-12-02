part of '_pages.dart';

/// Test Mode for the hand engine: exercise and side pickers, camera with the
/// hand overlay, live readings (including the handedness check and how the
/// detector is keeping up) and the recording panel.
class _HandTestBody extends StatelessWidget {
  const _HandTestBody({required this.state});

  final HandTestModeRunning state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<HandTestModeCubit>();
    final analysis = state.analysis;
    final metric = state.exercise.metric;
    final locked = state.recording;
    final label = state.groundTruth;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final exercise in handExercises)
                ChoiceChip(
                  label: Text(exercise.nameId),
                  selected: exercise.id == state.exercise.id,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  onSelected: locked
                      ? null
                      : (_) => cubit.selectExercise(exercise),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: AppTheme.minTouchTarget,
            child: SegmentedButton<BodySide>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(textStyle: FontTheme.labelLarge),
              segments: const [
                ButtonSegment(value: BodySide.left, label: Text('Kiri')),
                ButtonSegment(value: BodySide.right, label: Text('Kanan')),
              ],
              selected: {state.side},
              onSelectionChanged: locked
                  ? null
                  : (sides) => cubit.selectSide(sides.first),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              height: 300,
              child: HandPreview(
                controller: cubit.source.controller,
                frame: state.frame,
                selectedSide: state.side,
                mirror: cubit.source.isFrontCamera,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Stat(
                metric.labelId,
                '${_number(analysis.metric, 1)}'
                '${analysis.metric == null ? '' : metric.unit}',
              ),
              _Stat('Fase', analysis.phase.name),
              _Stat('Rep', '${analysis.repCount}'),
              _Stat('FPS', state.fps.toStringAsFixed(1)),
              // The handedness check: with the left hand shown and Kiri
              // chosen, this should read kiri.
              _Stat('Sisi terlihat', _sides(analysis.detectedSides)),
              _Stat('Skor sisi', _number(analysis.handednessScore, 2)),
              if (metric == HandMetric.thumbCloseness)
                _Stat('Jari terdekat', _fingerName(analysis.closestFinger)),
              _Stat('Bingkai', analysis.frameOk ? 'ok' : 'belum'),
              _Stat('Frame terlewat', '${state.droppedFrames}'),
              _Stat('Konversi (ms)', state.conversionMs.toStringAsFixed(1)),
            ],
          ),
          const SizedBox(height: 24),
          // Keyed by exercise: the label's unit changes with it.
          _RecordingPanel(
            key: ValueKey(state.exercise.id),
            label: metric == HandMetric.openClose
                ? 'Sudut ukur manual (derajat)'
                : 'Nilai ukur manual (${metric.unit})',
            hint: 'Contoh: 60',
            activeLabel: label == null
                ? 'Label aktif: belum ada'
                : 'Label aktif: ${_plain(label)}${metric.unit}',
            recording: state.recording,
            recordedRows: state.recordedRows,
            sessionId: state.sessionId,
            onGroundTruth: cubit.setGroundTruth,
            onStartRecording: cubit.startRecording,
            onStopRecording: cubit.stopRecording,
            onExport: cubit.exportCsv,
          ),
        ],
      ),
    );
  }

  static String _sides(Set<BodySide> sides) {
    if (sides.isEmpty) return '-';
    final names = [
      for (final side in sides) side == BodySide.left ? 'kiri' : 'kanan',
    ]..sort();
    return names.join(' + ');
  }

  static String _fingerName(Finger? finger) => switch (finger) {
    null => '-',
    Finger.indexFinger => 'telunjuk',
    Finger.middleFinger => 'tengah',
    Finger.ringFinger => 'manis',
    Finger.pinkyFinger => 'kelingking',
  };
}
