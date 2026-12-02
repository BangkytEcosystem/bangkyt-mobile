import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/hand/domain/detected_hand.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/features/hand/domain/hand_metrics.dart';

export 'package:bangkyt/features/hand/domain/detected_hand.dart';

/// Everything derived from one frame for one hand exercise and side.
class HandAnalysis {
  const HandAnalysis({
    required this.repCount,
    required this.phase,
    required this.frameOk,
    this.metric,
    this.inTarget,
    this.handednessScore,
    this.closestFinger,
    this.detectedSides = const {},
  });

  /// The exercise metric (see [HandMetric]); null when no usable hand.
  final double? metric;
  final bool? inTarget;

  /// The model's handedness confidence for the chosen hand. Hand landmarks
  /// carry no per-point visibility, so this stands in for the CSV
  /// `min_landmark_confidence` column.
  final double? handednessScore;

  /// Thumb opposition only: the fingertip nearest the thumb.
  final Finger? closestFinger;

  final int repCount;
  final RepPhase phase;

  /// True when a hand of the chosen side was found with enough confidence.
  final bool frameOk;

  /// Sides of every hand the model saw, so the screen can tell "no hand" from
  /// "only the other hand" (and show the mirroring check).
  final Set<BodySide> detectedSides;
}

/// Turns detected hands into a metric, reps and a target check for one
/// exercise. The hand counterpart of `PoseAnalyzer`.
class HandAnalyzer {
  HandAnalyzer({required this.exercise, BodySide side = BodySide.left})
    : _counter = RepCounter(
        restBelow: exercise.restBelow,
        activeAbove: exercise.activeAbove,
      ) {
    _side = side;
  }

  /// Below this the model's left/right call is too unsure to trust.
  /// Placeholder; tune on a device.
  static const double minHandednessScore = 0.5;

  final HandExercise exercise;
  final RepCounter _counter;
  late BodySide _side;

  BodySide get side => _side;
  int get repCount => _counter.repCount;
  RepPhase get phase => _counter.phase;

  /// Switching side starts a fresh rep count.
  void selectSide(BodySide side) {
    if (side == _side) return;
    _side = side;
    _counter.reset();
  }

  HandAnalysis analyze(List<DetectedHand> hands) {
    final detectedSides = {
      for (final hand in hands)
        if (hand.side != null) hand.side!,
    };

    DetectedHand? chosen;
    for (final hand in hands) {
      if (hand.side != _side || hand.score < minHandednessScore) continue;
      if (chosen == null || hand.score > chosen.score) chosen = hand;
    }

    if (chosen == null) {
      return HandAnalysis(
        repCount: _counter.repCount,
        phase: _counter.phase,
        frameOk: false,
        detectedSides: detectedSides,
      );
    }

    final measured = _measure(chosen.worldPoints);
    _counter.update(measured.metric);

    return HandAnalysis(
      metric: measured.metric,
      inTarget: measured.metric == null
          ? null
          : measured.metric! >= exercise.targetMin &&
                measured.metric! <= exercise.targetMax,
      handednessScore: chosen.score,
      closestFinger: measured.closest,
      repCount: _counter.repCount,
      phase: _counter.phase,
      frameOk: measured.metric != null,
      detectedSides: detectedSides,
    );
  }

  ({double? metric, Finger? closest}) _measure(List<HandPoint> points) {
    switch (exercise.metric) {
      case HandMetric.openClose:
        return (metric: openCloseScore(points), closest: null);
      case HandMetric.thumbCloseness:
        final opposition = thumbOpposition(points);
        if (opposition == null) return (metric: null, closest: null);
        // 0 palm sizes apart is 100, a full palm size or more is 0.
        final closeness =
            (1 - opposition.closestDistance.clamp(0.0, 1.0)) * 100;
        return (metric: closeness, closest: opposition.closest);
    }
  }
}
