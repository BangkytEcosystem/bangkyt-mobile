/// One row of the Test Mode CSV. Holds measured values only: no landmark
/// coordinates and no image data.
class TestFrameRecord {
  const TestFrameRecord({
    required this.timestampMs,
    required this.sessionId,
    required this.exerciseId,
    required this.engine,
    required this.side,
    required this.metricName,
    required this.phase,
    required this.repIndex,
    required this.compensationFlag,
    required this.fps,
    this.metricValue,
    this.inTarget,
    this.minLandmarkConfidence,
    this.groundTruthAngle,
  });

  /// Milliseconds since the recording started.
  final int timestampMs;
  final String sessionId;
  final String exerciseId;

  /// `pose` or `hand`.
  final String engine;

  /// `left` or `right`.
  final String side;
  final String metricName;
  final double? metricValue;

  /// `unknown`, `rest` or `active`.
  final String phase;

  /// 1-based index of the rep in progress (completed reps + 1).
  final int repIndex;
  final bool? inTarget;

  /// Pipe-joined compensation names, or `none`.
  final String compensationFlag;

  /// Lowest likelihood among the landmarks the metric uses.
  final double? minLandmarkConfidence;
  final double fps;

  /// Angle the tester measured by hand, applied to every row until changed.
  final double? groundTruthAngle;
}
