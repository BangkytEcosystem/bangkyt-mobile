part of 'hand_session_cubit.dart';

sealed class HandSessionState {
  const HandSessionState();
}

final class HandSessionInitializing extends HandSessionState {
  const HandSessionInitializing();
}

final class HandSessionFailed extends HandSessionState {
  const HandSessionFailed(this.failure);

  final Failure failure;
}

final class HandSessionRunning extends HandSessionState {
  const HandSessionRunning({
    required this.side,
    required this.analysis,
    this.frame,
    this.fps = 0,
    this.droppedFrames = 0,
    this.conversionMs = 0,
  });

  final BodySide side;

  /// Latest frame, for the overlay. Null before the first result.
  final HandFrame? frame;

  final HandAnalysis analysis;

  /// Analysed frames per second, frames the detector skipped, and the last
  /// NV21 to RGB conversion time. Shown as a small diagnostic line while the
  /// hand pipeline is being validated on devices.
  final double fps;
  final int droppedFrames;
  final double conversionMs;

  double? get metric => analysis.metric;
  int get repCount => analysis.repCount;
  RepPhase get phase => analysis.phase;
  bool get frameOk => analysis.frameOk;
}
