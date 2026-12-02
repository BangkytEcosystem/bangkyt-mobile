part of '_pages.dart';

/// Which detector Test Mode measures with. One at a time.
enum TestEngine { pose, hand }

/// Hidden study screen (long-press the "Hari ini" title): live readings, a
/// manual ground-truth value, and CSV export, for the body or the hand
/// engine. Available in release builds.
class TestModePage extends StatefulWidget {
  const TestModePage({
    super.key,
    this.createSource = PoseDetectionService.new,
    this.createHandSource = HandDetectionService.new,
    this.createExporter = ShareCsvExporter.new,
  });

  static const String route = '/test-mode';

  final PoseSource Function() createSource;
  final HandSource Function() createHandSource;
  final CsvExporter Function() createExporter;

  @override
  State<TestModePage> createState() => _TestModePageState();
}

class _TestModePageState extends State<TestModePage> {
  TestEngine _engine = TestEngine.pose;
  bool _switching = false;

  // At most one is non-null, so at most one camera is open.
  TestModeCubit? _pose;
  HandTestModeCubit? _hand;

  @override
  void initState() {
    super.initState();
    _pose = _newPose();
  }

  @override
  void dispose() {
    _pose?.close();
    _hand?.close();
    super.dispose();
  }

  TestModeCubit _newPose() => TestModeCubit(
    source: widget.createSource(),
    exporter: widget.createExporter(),
  )..start();

  HandTestModeCubit _newHand() => HandTestModeCubit(
    source: widget.createHandSource(),
    exporter: widget.createExporter(),
  )..start();

  /// Closes the running engine, waits until its camera is released, and only
  /// then opens the other one: two cameras must never be open together.
  Future<void> _selectEngine(TestEngine next) async {
    if (next == _engine || _switching) return;
    final oldPose = _pose;
    final oldHand = _hand;
    setState(() {
      _switching = true;
      _pose = null;
      _hand = null;
    });

    await oldPose?.close();
    await oldHand?.close();
    if (!mounted) return;

    setState(() {
      _engine = next;
      _switching = false;
      switch (next) {
        case TestEngine.pose:
          _pose = _newPose();
        case TestEngine.hand:
          _hand = _newHand();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const MainAppBar(title: 'Mode Uji', showBack: true),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: _selector(),
            ),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  /// Locked while recording (one recording is one engine) and while
  /// switching.
  Widget _selector() {
    Widget selector({required bool locked}) => _EngineSelector(
      engine: _engine,
      locked: locked || _switching,
      onChanged: _selectEngine,
    );

    final pose = _pose;
    final hand = _hand;
    if (pose != null) {
      return BlocBuilder<TestModeCubit, TestModeState>(
        bloc: pose,
        builder: (_, state) =>
            selector(locked: state is TestModeRunning && state.recording),
      );
    }
    if (hand != null) {
      return BlocBuilder<HandTestModeCubit, HandTestModeState>(
        bloc: hand,
        builder: (_, state) =>
            selector(locked: state is HandTestModeRunning && state.recording),
      );
    }
    return selector(locked: true);
  }

  Widget _body() {
    final pose = _pose;
    final hand = _hand;
    if (pose != null) {
      return BlocProvider.value(
        value: pose,
        child: BlocBuilder<TestModeCubit, TestModeState>(
          builder: (context, state) => switch (state) {
            TestModeInitializing() => const _OpeningCamera(),
            TestModeFailed(:final failure) => _CameraProblem(failure),
            TestModeRunning() => _PoseTestBody(state: state),
          },
        ),
      );
    }
    if (hand != null) {
      return BlocProvider.value(
        value: hand,
        child: BlocBuilder<HandTestModeCubit, HandTestModeState>(
          builder: (context, state) => switch (state) {
            HandTestModeInitializing() => const _OpeningCamera(),
            HandTestModeFailed(:final failure) => _CameraProblem(failure),
            HandTestModeRunning() => _HandTestBody(state: state),
          },
        ),
      );
    }
    return const _OpeningCamera();
  }
}

class _EngineSelector extends StatelessWidget {
  const _EngineSelector({
    required this.engine,
    required this.locked,
    required this.onChanged,
  });

  final TestEngine engine;
  final bool locked;
  final ValueChanged<TestEngine> onChanged;

  @override
  Widget build(BuildContext context) {
    // SegmentedButton ignores a minimumSize style, so the height comes from
    // the box.
    return SizedBox(
      height: AppTheme.minTouchTarget,
      child: SegmentedButton<TestEngine>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(textStyle: FontTheme.labelLarge),
        segments: const [
          ButtonSegment(value: TestEngine.pose, label: Text('Tubuh')),
          ButtonSegment(value: TestEngine.hand, label: Text('Tangan')),
        ],
        selected: {engine},
        onSelectionChanged: locked ? null : (value) => onChanged(value.first),
      ),
    );
  }
}

class _OpeningCamera extends StatelessWidget {
  const _OpeningCamera();

  @override
  Widget build(BuildContext context) =>
      const LoadingView(message: 'Menyiapkan kamera...');
}

class _CameraProblem extends StatelessWidget {
  const _CameraProblem(this.failure);

  final Failure failure;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.videocam_off_outlined,
      title: 'Kamera tidak dapat dipakai',
      message: failure.message,
      actionLabel: 'Kembali',
      onAction: () => Navigator.of(context).maybePop(),
    );
  }
}
