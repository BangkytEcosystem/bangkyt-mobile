part of 'hand_test_mode_cubit.dart';

sealed class HandTestModeState {
  const HandTestModeState();
}

final class HandTestModeInitializing extends HandTestModeState {
  const HandTestModeInitializing();
}

final class HandTestModeFailed extends HandTestModeState {
  const HandTestModeFailed(this.failure);

  final Failure failure;
}

final class HandTestModeRunning extends HandTestModeState {
  const HandTestModeRunning({
    required this.exercise,
    required this.side,
    required this.analysis,
    required this.fps,
    required this.droppedFrames,
    required this.conversionMs,
    required this.recording,
    required this.recordedRows,
    this.frame,
    this.groundTruth,
    this.sessionId,
  });

  final HandExercise exercise;
  final BodySide side;
  final HandAnalysis analysis;
  final HandFrame? frame;
  final double fps;

  /// Frames the detector skipped, and the RGB conversion time per frame, as
  /// reported by the source. They show whether the phone keeps up.
  final int droppedFrames;
  final double conversionMs;

  final bool recording;
  final int recordedRows;

  /// What the tester measured by hand, in the exercise metric's unit
  /// (degrees for finger bend, percent for thumb closeness). Stamped on
  /// every recorded row until changed.
  final double? groundTruth;

  /// Id of the latest recording; null before the first one.
  final String? sessionId;

  double? get metric => analysis.metric;
  int get repCount => analysis.repCount;
}
