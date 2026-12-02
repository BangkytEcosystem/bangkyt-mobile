part of '_pages.dart';

/// Test Mode for the body engine: exercise and side pickers, camera with
/// skeleton, live readings and the recording panel.
class _PoseTestBody extends StatelessWidget {
  const _PoseTestBody({required this.state});

  final TestModeRunning state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TestModeCubit>();
    final analysis = state.analysis;
    final locked = state.recording;
    final label = state.groundTruthAngle;

    // A fixed, short list: build everything instead of lazily.
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final exercise in poseExercises)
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
          // SegmentedButton ignores a minimumSize style, so the height comes
          // from the box.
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
              child: PosePreview(
                controller: cubit.source.controller,
                frame: state.frame,
                mirror: cubit.source.isFrontCamera,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Stat('Sudut mentah', _number(analysis.angle, 1)),
              _Stat('Metrik', _number(analysis.metric, 1)),
              _Stat('Fase', analysis.phase.name),
              _Stat('Rep', '${analysis.repCount}'),
              _Stat('FPS', state.fps.toStringAsFixed(1)),
              _Stat('Keyakinan min', _number(analysis.minLikelihood, 2)),
              _Stat('Kompensasi', compensationLabel(analysis.compensation)),
              _Stat('Bingkai', analysis.frameOk ? 'ok' : 'belum'),
            ],
          ),
          const SizedBox(height: 24),
          _RecordingPanel(
            label: 'Sudut ukur manual (derajat)',
            hint: 'Contoh: 90',
            activeLabel: label == null
                ? 'Label aktif: belum ada'
                : 'Label aktif: ${_plain(label)}°',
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
}
