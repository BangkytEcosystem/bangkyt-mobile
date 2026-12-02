part of '_pages.dart';

/// Hidden study screen (long-press the wordmark on Hari ini): live readings,
/// a manual ground-truth angle, and CSV export. Available in release builds.
class TestModePage extends StatelessWidget {
  const TestModePage({
    super.key,
    this.createSource = PoseDetectionService.new,
    this.createExporter = ShareCsvExporter.new,
  });

  static const String route = '/test-mode';

  final PoseSource Function() createSource;
  final CsvExporter Function() createExporter;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          TestModeCubit(source: createSource(), exporter: createExporter())
            ..start(),
      child: Scaffold(
        appBar: const MainAppBar(title: 'Mode Uji', showBack: true),
        body: SafeArea(
          child: BlocBuilder<TestModeCubit, TestModeState>(
            builder: (context, state) => switch (state) {
              TestModeInitializing() => const LoadingView(
                message: 'Menyiapkan kamera...',
              ),
              TestModeFailed(:final failure) => EmptyState(
                icon: Icons.videocam_off_outlined,
                title: 'Kamera tidak dapat dipakai',
                message: failure.message,
                actionLabel: 'Kembali',
                onAction: () => Navigator.of(context).maybePop(),
              ),
              TestModeRunning() => _TestModeBody(state: state),
            },
          ),
        ),
      ),
    );
  }
}

class _TestModeBody extends StatefulWidget {
  const _TestModeBody({required this.state});

  final TestModeRunning state;

  @override
  State<_TestModeBody> createState() => _TestModeBodyState();
}

class _TestModeBodyState extends State<_TestModeBody> {
  final _groundTruth = TextEditingController();

  @override
  void dispose() {
    _groundTruth.dispose();
    super.dispose();
  }

  void _applyGroundTruth() {
    final value = double.tryParse(
      _groundTruth.text.trim().replaceAll(',', '.'),
    );
    if (value == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan angka yang valid.')),
      );
      return;
    }
    context.read<TestModeCubit>().setGroundTruth(value);
  }

  void _clearGroundTruth() {
    _groundTruth.clear();
    context.read<TestModeCubit>().setGroundTruth(null);
  }

  Future<void> _export() async {
    final failure = await context.read<TestModeCubit>().exportCsv();
    if (!mounted || failure == null) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(failure.message)));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<TestModeCubit>();
    final analysis = state.analysis;
    final locked = state.recording;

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
          MainTextField(
            label: 'Sudut ukur manual (derajat)',
            hintText: 'Contoh: 90',
            controller: _groundTruth,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const SizedBox(height: 8),
          Text(
            state.groundTruthAngle == null
                ? 'Label aktif: belum ada'
                : 'Label aktif: ${_plain(state.groundTruthAngle!)}°',
            style: FontTheme.bodySmall.copyWith(
              color: BaseColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: MainButton(
                  label: 'Terapkan',
                  onPressed: _applyGroundTruth,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MainButton(
                  label: 'Hapus',
                  styleType: ButtonStyleType.outlined,
                  onPressed: _clearGroundTruth,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (state.recording)
            MainButton(
              label: 'Berhenti rekam',
              variant: ButtonVariant.danger,
              leftIcon: Icons.stop_circle_outlined,
              onPressed: cubit.stopRecording,
            )
          else
            MainButton(
              label: 'Mulai rekam',
              leftIcon: Icons.fiber_manual_record,
              onPressed: cubit.startRecording,
            ),
          const SizedBox(height: 8),
          Text(
            'Baris terekam: ${state.recordedRows}'
            '${state.sessionId == null ? '' : '  (sesi ${state.sessionId})'}',
            style: FontTheme.bodySmall.copyWith(
              color: BaseColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          MainButton(
            label: 'Ekspor CSV',
            styleType: ButtonStyleType.outlined,
            leftIcon: Icons.ios_share,
            onPressed: state.recording || state.recordedRows == 0
                ? null
                : _export,
          ),
          const SizedBox(height: 16),
          Text(
            'Mode uji hanya merekam angka (sudut, fps, keyakinan). '
            'Tidak ada gambar atau koordinat yang disimpan.',
            style: FontTheme.bodySmall.copyWith(
              color: BaseColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  static String _number(double? value, int decimals) =>
      value == null ? '-' : value.toStringAsFixed(decimals);

  static String _plain(double value) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 160,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BaseColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: BaseColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: FontTheme.labelSmall.copyWith(
              color: BaseColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: FontTheme.titleMedium.copyWith(
              color: BaseColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
