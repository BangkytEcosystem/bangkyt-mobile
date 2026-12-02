import 'dart:math';

import 'package:bangkyt/core/utils/angle_calculator.dart';
import 'package:bangkyt/core/utils/angle_catalog.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Everything derived from one frame for one exercise and side.
class PoseAnalysis {
  const PoseAnalysis({
    required this.repCount,
    required this.phase,
    required this.frameOk,
    required this.baselineReady,
    this.angle,
    this.metric,
    this.inTarget,
    this.minLikelihood,
    this.compensation = const {},
  });

  /// Raw joint angle in degrees; null when its landmarks are unusable.
  final double? angle;

  /// The angle as the rep counter sees it (flipped for some exercises).
  final double? metric;

  /// Whether [metric] is inside the exercise's target range right now.
  final bool? inTarget;

  /// Lowest likelihood among the joint's three landmarks; null if any is
  /// missing.
  final double? minLikelihood;

  final int repCount;
  final RepPhase phase;

  /// True when the tracked joint and the torso are visible enough.
  final bool frameOk;

  final Set<Compensation> compensation;
  final bool baselineReady;
}

/// Turns pose landmarks into angle, reps and compensation for one exercise.
/// Shared by the session screen and Test Mode so both measure identically.
class PoseAnalyzer {
  PoseAnalyzer({
    required this.exercise,
    BodySide side = BodySide.left,
    CompensationChecker? compensationChecker,
  }) : _checker = compensationChecker ?? CompensationChecker(),
       _counter = RepCounter(
         restBelow: exercise.restBelow,
         activeAbove: exercise.activeAbove,
       ) {
    _side = side;
  }

  final PoseExercise exercise;
  final CompensationChecker _checker;
  final RepCounter _counter;
  late BodySide _side;

  BodySide get side => _side;
  int get repCount => _counter.repCount;
  RepPhase get phase => _counter.phase;
  bool get baselineReady => _checker.baselineReady;

  /// Switching side starts a fresh rep count.
  void selectSide(BodySide side) {
    if (side == _side) return;
    _side = side;
    _counter.reset();
  }

  /// Analyzes one frame. A null [pose] (nobody found) keeps the counters
  /// and clears the readings.
  PoseAnalysis analyze(Pose? pose) {
    if (pose == null) {
      return PoseAnalysis(
        repCount: _counter.repCount,
        phase: _counter.phase,
        frameOk: false,
        baselineReady: _checker.baselineReady,
      );
    }

    final landmarks = pose.landmarks;
    final angleName = exercise.angleName(_side);
    final angle = computeAllCatalogAngles(landmarks)[angleName];
    final metric = angle == null ? null : exercise.metricFrom(angle);
    _counter.update(metric);
    final compensation = _checker.check(landmarks);

    return PoseAnalysis(
      angle: angle,
      metric: metric,
      inTarget: metric == null
          ? null
          : metric >= exercise.targetMin && metric <= exercise.targetMax,
      minLikelihood: _minLikelihood(landmarks, angleName),
      repCount: _counter.repCount,
      phase: _counter.phase,
      frameOk: angle != null && compensation.trunkLeanDegrees != null,
      compensation: compensation.flags,
      baselineReady: compensation.baselineReady,
    );
  }

  double? _minLikelihood(
    Map<PoseLandmarkType, PoseLandmark> landmarks,
    String angleName,
  ) {
    final definition = angleCatalog[angleName];
    if (definition == null) return null;

    final values = [
      landmarks[definition.start]?.likelihood,
      landmarks[definition.mid]?.likelihood,
      landmarks[definition.end]?.likelihood,
    ];
    if (values.any((v) => v == null)) return null;
    return values.whereType<double>().reduce(min);
  }
}
