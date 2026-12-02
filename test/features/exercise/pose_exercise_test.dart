import 'package:bangkyt/core/utils/angle_catalog.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every exercise maps to real catalog angles on both sides', () {
    for (final exercise in poseExercises) {
      for (final side in BodySide.values) {
        expect(
          angleCatalog.containsKey(exercise.angleName(side)),
          isTrue,
          reason: '${exercise.id} ${side.name}',
        );
      }
    }
  });

  test('thresholds leave a gap and targets sit above the rest line', () {
    for (final exercise in poseExercises) {
      expect(exercise.restBelow, lessThan(exercise.activeAbove));
      expect(exercise.targetMin, greaterThanOrEqualTo(exercise.activeAbove));
      expect(exercise.targetMin, lessThan(exercise.targetMax));
    }
  });

  test('metric names mark flipped metrics', () {
    final elbow = poseExercises.firstWhere((e) => e.id == 'elbow_flexion');

    expect(poseExercises.first.metricName(BodySide.left), 'leftShoulder');
    expect(elbow.metricName(BodySide.right), 'rightElbow_flexion');
  });

  test('inverted metrics grow as the joint bends', () {
    final elbow = poseExercises.firstWhere((e) => e.id == 'elbow_flexion');

    expect(elbow.metricFrom(180), 0);
    expect(elbow.metricFrom(90), 90);
    expect(poseExercises.first.metricFrom(75), 75);
  });
}
