part of 'session_cubit.dart';

sealed class SessionState {
  const SessionState();
}

final class SessionInitializing extends SessionState {
  const SessionInitializing();
}

final class SessionFailed extends SessionState {
  const SessionFailed(this.failure);

  final Failure failure;
}

final class SessionRunning extends SessionState {
  const SessionRunning({
    required this.side,
    required this.analysis,
    this.frame,
  });

  final BodySide side;

  /// Latest frame, for the skeleton overlay. Null before the first frame.
  final PoseFrame? frame;

  final PoseAnalysis analysis;

  double? get angle => analysis.angle;
  double? get metric => analysis.metric;
  int get repCount => analysis.repCount;
  RepPhase get phase => analysis.phase;
  bool get frameOk => analysis.frameOk;
  Set<Compensation> get compensation => analysis.compensation;
  bool get baselineReady => analysis.baselineReady;
}
