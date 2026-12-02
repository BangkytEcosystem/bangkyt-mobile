import 'dart:math';

import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// Upright front view: shoulders 40 px apart at y=100, hips at y=200, so the
/// torso is 100 px long. Image y grows downward.
Map<PoseLandmarkType, PoseLandmark> _pose({
  double scale = 1,
  double dx = 0,
  double dy = 0,
  double leftLift = 0,
  double rightLift = 0,
  double leanDegrees = 0,
  bool mirrored = false,
  double likelihood = 0.9,
  Set<PoseLandmarkType> missing = const {},
}) {
  final lean = 100 * tan(leanDegrees * pi / 180);

  PoseLandmark lm(PoseLandmarkType type, double x, double y) {
    final px = (mirrored ? -x : x) * scale + dx;
    final py = y * scale + dy;
    return PoseLandmark(type: type, x: px, y: py, z: 0, likelihood: likelihood);
  }

  final all = [
    lm(PoseLandmarkType.leftShoulder, 80 + lean, 100 - leftLift * 100),
    lm(PoseLandmarkType.rightShoulder, 120 + lean, 100 - rightLift * 100),
    lm(PoseLandmarkType.leftHip, 85, 200),
    lm(PoseLandmarkType.rightHip, 115, 200),
  ];
  return {
    for (final l in all)
      if (!missing.contains(l.type)) l.type: l,
  };
}

CompensationChecker _readyChecker() {
  final checker = CompensationChecker(baselineFrames: 5);
  for (var i = 0; i < 5; i++) {
    checker.check(_pose());
  }
  return checker;
}

void main() {
  group('trunk lean', () {
    test('upright is 0 degrees', () {
      final result = CompensationChecker().check(_pose());

      expect(result.trunkLeanDegrees, closeTo(0, 1e-6));
      expect(result.flags, isEmpty);
    });

    test('measures the angle of the shoulder-hip line from vertical', () {
      final result = CompensationChecker().check(_pose(leanDegrees: 20));

      expect(result.trunkLeanDegrees, closeTo(20, 1e-6));
    });

    test('is flagged only above the threshold', () {
      final checker = CompensationChecker(
        thresholds: const CompensationThresholds(trunkLeanDegrees: 15),
      );

      expect(checker.check(_pose(leanDegrees: 10)).flags, isEmpty);
      expect(checker.check(_pose(leanDegrees: 20)).flags, {
        Compensation.trunkLean,
      });
    });

    test('is the same leaning left or right (mirrored)', () {
      final left = CompensationChecker().check(_pose(leanDegrees: 20));
      final right = CompensationChecker().check(
        _pose(leanDegrees: 20, mirrored: true),
      );

      expect(right.trunkLeanDegrees, closeTo(left.trunkLeanDegrees!, 1e-6));
    });
  });

  group('shoulder elevation', () {
    test('is unavailable until the baseline is captured', () {
      final checker = CompensationChecker(baselineFrames: 5);

      for (var i = 0; i < 4; i++) {
        final result = checker.check(_pose());
        expect(result.baselineReady, isFalse);
        expect(result.shoulderElevation, isNull);
      }
      expect(checker.baselineReady, isFalse);
      expect(checker.check(_pose()).baselineReady, isTrue);
      expect(checker.baselineReady, isTrue);
    });

    test('is about 0 at rest after the baseline', () {
      final result = _readyChecker().check(_pose());

      expect(result.shoulderElevation, closeTo(0, 1e-6));
      expect(result.flags, isEmpty);
    });

    test('reports a raised shoulder as a fraction of torso length', () {
      final result = _readyChecker().check(_pose(leftLift: 0.2));

      expect(result.shoulderElevation, closeTo(0.2, 1e-6));
    });

    test('is flagged only above the threshold', () {
      final checker = _readyChecker();

      expect(checker.check(_pose(rightLift: 0.05)).flags, isEmpty);
      expect(checker.check(_pose(rightLift: 0.2)).flags, {
        Compensation.shoulderElevation,
      });
    });

    test('lowered shoulders are negative and never flagged', () {
      final result = _readyChecker().check(
        _pose(leftLift: -0.2, rightLift: -0.2),
      );

      expect(result.shoulderElevation, closeTo(-0.2, 1e-6));
      expect(result.flags, isEmpty);
    });

    test('one lowered shoulder is not flagged either', () {
      final result = _readyChecker().check(_pose(leftLift: -0.2));

      expect(result.flags, isEmpty);
    });

    test('is unchanged when the camera moves', () {
      final result = _readyChecker().check(
        _pose(dx: 50, dy: -30, leftLift: 0.2),
      );

      expect(result.shoulderElevation, closeTo(0.2, 1e-6));
    });

    test('is unchanged when the patient moves closer or further', () {
      final result = _readyChecker().check(_pose(scale: 2, leftLift: 0.2));

      expect(result.shoulderElevation, closeTo(0.2, 1e-6));
    });

    test('recalibrate starts a fresh baseline', () {
      final checker = _readyChecker();

      checker.recalibrate();

      expect(checker.check(_pose()).baselineReady, isFalse);
    });
  });

  group('unusable frames', () {
    test('a missing torso landmark gives no measurements', () {
      final result = CompensationChecker().check(
        _pose(missing: {PoseLandmarkType.leftHip}),
      );

      expect(result.trunkLeanDegrees, isNull);
      expect(result.shoulderElevation, isNull);
      expect(result.flags, isEmpty);
    });

    test('low-confidence landmarks give no measurements', () {
      final result = _readyChecker().check(
        _pose(likelihood: 0.2, leftLift: 0.5, leanDegrees: 40),
      );

      expect(result.trunkLeanDegrees, isNull);
      expect(result.shoulderElevation, isNull);
      expect(result.flags, isEmpty);
    });

    test('unusable frames do not count toward the baseline', () {
      final checker = CompensationChecker(baselineFrames: 3);

      for (var i = 0; i < 5; i++) {
        checker.check(_pose(likelihood: 0.1));
      }

      expect(checker.check(_pose()).baselineReady, isFalse);
    });
  });
}
