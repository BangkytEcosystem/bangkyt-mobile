import 'package:bangkyt/core/utils/angle_calculator.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

PoseLandmark _lm(
  PoseLandmarkType type,
  double x,
  double y, {
  double likelihood = 0.9,
}) {
  return PoseLandmark(type: type, x: x, y: y, z: 0, likelihood: likelihood);
}

void main() {
  group('calculateAngle', () {
    test('right angle', () {
      final angle = calculateAngle(
        const Point2D(1, 0),
        const Point2D(0, 0),
        const Point2D(0, 1),
      );
      expect(angle, closeTo(90, 1e-9));
    });

    test('straight line is 180', () {
      final angle = calculateAngle(
        const Point2D(-1, 0),
        const Point2D(0, 0),
        const Point2D(1, 0),
      );
      expect(angle, closeTo(180, 1e-9));
    });

    test('folded back on itself is 0', () {
      final angle = calculateAngle(
        const Point2D(1, 0),
        const Point2D(0, 0),
        const Point2D(2, 0),
      );
      expect(angle, closeTo(0, 1e-9));
    });

    test('reflex angles wrap to the inner angle', () {
      // 270 degrees apart measured one way is 90 the other way.
      final angle = calculateAngle(
        const Point2D(1, 0),
        const Point2D(0, 0),
        const Point2D(0, -1),
      );
      expect(angle, closeTo(90, 1e-9));
    });

    test('is unchanged when the picture is mirrored horizontally', () {
      const a = Point2D(3, 1);
      const b = Point2D(1, 2);
      const c = Point2D(2, 5);
      final original = calculateAngle(a, b, c);
      final mirrored = calculateAngle(
        const Point2D(-3, 1),
        const Point2D(-1, 2),
        const Point2D(-2, 5),
      );
      expect(mirrored, closeTo(original, 1e-9));
    });
  });

  group('computeAllCatalogAngles', () {
    final leftArm = {
      PoseLandmarkType.leftShoulder: _lm(PoseLandmarkType.leftShoulder, 0, 0),
      PoseLandmarkType.leftElbow: _lm(PoseLandmarkType.leftElbow, 0, 1),
      PoseLandmarkType.leftWrist: _lm(PoseLandmarkType.leftWrist, 1, 1),
    };

    test('computes angles whose landmarks are present', () {
      final angles = computeAllCatalogAngles(leftArm);

      expect(angles['leftElbow'], closeTo(90, 1e-9));
    });

    test('is null when a landmark is missing', () {
      final angles = computeAllCatalogAngles(leftArm);

      expect(angles['rightElbow'], isNull);
      expect(angles['leftKnee'], isNull);
    });

    test('is null when a landmark is below the likelihood threshold', () {
      final blurry = {
        ...leftArm,
        PoseLandmarkType.leftWrist: _lm(
          PoseLandmarkType.leftWrist,
          1,
          1,
          likelihood: 0.2,
        ),
      };

      expect(computeAllCatalogAngles(blurry)['leftElbow'], isNull);
      expect(
        computeAllCatalogAngles(blurry, minLikelihood: 0.1)['leftElbow'],
        closeTo(90, 1e-9),
      );
    });
  });
}
