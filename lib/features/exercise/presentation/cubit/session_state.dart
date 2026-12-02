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
    this.frame,
    this.angle,
    this.metric,
    this.repCount = 0,
    this.phase = RepPhase.unknown,
    this.frameOk = false,
    this.compensation = const {},
    this.baselineReady = false,
  });

  final BodySide side;

  /// Latest frame, for the skeleton overlay. Null before the first frame.
  final PoseFrame? frame;

  /// Raw joint angle in degrees; null when its landmarks are unusable.
  final double? angle;

  /// The angle as the rep counter sees it (flipped for some exercises).
  final double? metric;

  final int repCount;
  final RepPhase phase;

  /// True when the tracked joint and the torso are visible enough.
  final bool frameOk;

  final Set<Compensation> compensation;
  final bool baselineReady;
}
