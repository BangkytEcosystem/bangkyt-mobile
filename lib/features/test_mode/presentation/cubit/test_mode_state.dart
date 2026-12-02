part of 'test_mode_cubit.dart';

sealed class TestModeState {
  const TestModeState();
}

final class TestModeInitializing extends TestModeState {
  const TestModeInitializing();
}

final class TestModeFailed extends TestModeState {
  const TestModeFailed(this.failure);

  final Failure failure;
}

final class TestModeRunning extends TestModeState {
  const TestModeRunning({
    required this.exercise,
    required this.side,
    required this.analysis,
    required this.fps,
    required this.recording,
    required this.recordedRows,
    this.frame,
    this.groundTruthAngle,
    this.sessionId,
  });

  final PoseExercise exercise;
  final BodySide side;
  final PoseAnalysis analysis;
  final PoseFrame? frame;
  final double fps;

  final bool recording;
  final int recordedRows;

  /// Value the tester typed; stamped on every recorded row until changed.
  final double? groundTruthAngle;

  /// Id of the latest recording; null before the first one.
  final String? sessionId;
}
