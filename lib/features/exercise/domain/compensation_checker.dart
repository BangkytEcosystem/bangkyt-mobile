import 'dart:math';

import 'package:bangkyt/core/utils/angle_calculator.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

enum Compensation { shoulderElevation, trunkLean }

/// Limits beyond which a movement counts as compensating.
///
/// PLACEHOLDER values: conservative on purpose (they flag only clear
/// compensation) and not clinically reviewed. A clinician must confirm them.
class CompensationThresholds {
  const CompensationThresholds({
    this.shoulderElevation = 0.12,
    this.trunkLeanDegrees = 15,
  });

  /// Shoulder rise above baseline, as a fraction of torso length.
  final double shoulderElevation;

  /// Angle of the shoulder-hip line from vertical.
  final double trunkLeanDegrees;
}

class CompensationResult {
  const CompensationResult({
    this.flags = const {},
    this.shoulderElevation,
    this.trunkLeanDegrees,
    this.baselineReady = false,
  });

  final Set<Compensation> flags;

  /// Highest rise of either shoulder above baseline, as a fraction of torso
  /// length (negative = lowered). Null until the baseline exists.
  final double? shoulderElevation;

  /// Null when the torso landmarks are unusable this frame.
  final double? trunkLeanDegrees;

  final bool baselineReady;
}

/// Detects shoulder elevation and trunk lean from a front-facing view.
///
/// Shoulder elevation compares each shoulder's height above its hip with a
/// resting baseline, so camera translation cancels out. The baseline is
/// the median of the first [baselineFrames] usable frames, which the patient
/// spends sitting relaxed. Rise is divided by the baseline torso length, not
/// the current one, because raising a shoulder changes the current torso
/// length. Distance changes are corrected with the shoulder-width ratio.
///
/// Trunk lean only sees sideways lean: forward lean is hidden in a 2D front
/// view.
class CompensationChecker {
  CompensationChecker({
    this.thresholds = const CompensationThresholds(),
    this.baselineFrames = 15,
    this.minLikelihood = defaultMinLikelihood,
  });

  final CompensationThresholds thresholds;
  final int baselineFrames;
  final double minLikelihood;

  final List<_Measure> _samples = [];
  _Measure? _baseline;

  bool get baselineReady => _baseline != null;

  void recalibrate() {
    _samples.clear();
    _baseline = null;
  }

  CompensationResult check(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    final measure = _measure(landmarks);
    if (measure == null) {
      return CompensationResult(baselineReady: _baseline != null);
    }

    if (_baseline == null) {
      _samples.add(measure);
      if (_samples.length >= baselineFrames) {
        _baseline = _median(_samples);
      }
    }

    final baseline = _baseline;
    double? elevation;
    if (baseline != null) {
      final scale = measure.shoulderWidth / baseline.shoulderWidth;
      final left =
          (measure.leftHeight / scale - baseline.leftHeight) /
          baseline.torsoLength;
      final right =
          (measure.rightHeight / scale - baseline.rightHeight) /
          baseline.torsoLength;
      elevation = max(left, right);
    }

    return CompensationResult(
      flags: {
        if (elevation != null && elevation > thresholds.shoulderElevation)
          Compensation.shoulderElevation,
        if (measure.leanDegrees > thresholds.trunkLeanDegrees)
          Compensation.trunkLean,
      },
      shoulderElevation: elevation,
      trunkLeanDegrees: measure.leanDegrees,
      baselineReady: baseline != null,
    );
  }

  _Measure? _measure(Map<PoseLandmarkType, PoseLandmark> landmarks) {
    PoseLandmark? usable(PoseLandmarkType type) {
      final landmark = landmarks[type];
      if (landmark == null || landmark.likelihood < minLikelihood) return null;
      return landmark;
    }

    final ls = usable(PoseLandmarkType.leftShoulder);
    final rs = usable(PoseLandmarkType.rightShoulder);
    final lh = usable(PoseLandmarkType.leftHip);
    final rh = usable(PoseLandmarkType.rightHip);
    if (ls == null || rs == null || lh == null || rh == null) return null;

    final shoulderMid = Point2D((ls.x + rs.x) / 2, (ls.y + rs.y) / 2);
    final hipMid = Point2D((lh.x + rh.x) / 2, (lh.y + rh.y) / 2);
    final dx = shoulderMid.x - hipMid.x;
    final dy = shoulderMid.y - hipMid.y;
    final torsoLength = sqrt(dx * dx + dy * dy);
    // Horizontal only: lifting one shoulder changes dy, and must not be
    // mistaken for the patient moving closer to the camera.
    final shoulderWidth = (ls.x - rs.x).abs();
    if (torsoLength < 1e-6 || shoulderWidth < 1e-6) return null;

    return _Measure(
      leftHeight: lh.y - ls.y,
      rightHeight: rh.y - rs.y,
      torsoLength: torsoLength,
      shoulderWidth: shoulderWidth,
      leanDegrees: atan2(dx.abs(), dy.abs()) * 180 / pi,
    );
  }

  _Measure _median(List<_Measure> samples) {
    double median(double Function(_Measure) pick) {
      final values = samples.map(pick).toList()..sort();
      final mid = values.length ~/ 2;
      return values.length.isOdd
          ? values[mid]
          : (values[mid - 1] + values[mid]) / 2;
    }

    return _Measure(
      leftHeight: median((m) => m.leftHeight),
      rightHeight: median((m) => m.rightHeight),
      torsoLength: median((m) => m.torsoLength),
      shoulderWidth: median((m) => m.shoulderWidth),
      leanDegrees: median((m) => m.leanDegrees),
    );
  }
}

class _Measure {
  const _Measure({
    required this.leftHeight,
    required this.rightHeight,
    required this.torsoLength,
    required this.shoulderWidth,
    required this.leanDegrees,
  });

  /// Pixels from shoulder up to hip on each side.
  final double leftHeight;
  final double rightHeight;
  final double torsoLength;
  final double shoulderWidth;
  final double leanDegrees;
}
