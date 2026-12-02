import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_analyzer.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

import '../../helpers/pose_fixtures.dart';

final _shoulder = poseExercises.firstWhere((e) => e.id == 'shoulder_flexion');
final _elbow = poseExercises.firstWhere((e) => e.id == 'elbow_flexion');

void main() {
  test('reads the angle of the selected side', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);
    final pose = poseFrame(leftDegrees: 40, rightDegrees: 80).pose;

    expect(analyzer.analyze(pose).angle, closeTo(40, 1e-6));

    analyzer.selectSide(BodySide.right);
    expect(analyzer.analyze(pose).angle, closeTo(80, 1e-6));
  });

  test('counts reps and reports the phase', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);

    PoseAnalysis feed(double degrees) =>
        analyzer.analyze(poseFrame(leftDegrees: degrees).pose);

    feed(10);
    expect(feed(90).phase, RepPhase.active);
    final done = feed(10);

    expect(done.repCount, 1);
    expect(done.phase, RepPhase.rest);
  });

  test('flags whether the metric is inside the target range', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);

    bool? inTarget(double d) =>
        analyzer.analyze(poseFrame(leftDegrees: d).pose).inTarget;

    expect(inTarget(30), isFalse);
    expect(inTarget(90), isTrue);
    expect(inTarget(150), isFalse);
  });

  test('reports the lowest confidence among the three joint landmarks', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);

    final analysis = analyzer.analyze(
      poseFrame(leftDegrees: 40, elbowLikelihood: 0.7).pose,
    );

    // Shoulder and hip are 0.9 in the fixture; the elbow is the weakest.
    expect(analysis.minLikelihood, closeTo(0.7, 1e-9));
  });

  test('flips the metric for inverted exercises', () {
    final analyzer = PoseAnalyzer(exercise: _elbow);

    Pose arm(double wristX, double wristY) => Pose(
      landmarks: {
        PoseLandmarkType.leftShoulder: PoseLandmark(
          type: PoseLandmarkType.leftShoulder,
          x: 0,
          y: 0,
          z: 0,
          likelihood: 0.9,
        ),
        PoseLandmarkType.leftElbow: PoseLandmark(
          type: PoseLandmarkType.leftElbow,
          x: 0,
          y: 100,
          z: 0,
          likelihood: 0.9,
        ),
        PoseLandmarkType.leftWrist: PoseLandmark(
          type: PoseLandmarkType.leftWrist,
          x: wristX,
          y: wristY,
          z: 0,
          likelihood: 0.9,
        ),
      },
    );

    final straight = analyzer.analyze(arm(0, 200));
    expect(straight.angle, closeTo(180, 1e-6));
    expect(straight.metric, closeTo(0, 1e-6));

    final bent = analyzer.analyze(arm(100, 100));
    expect(bent.angle, closeTo(90, 1e-6));
    expect(bent.metric, closeTo(90, 1e-6));
  });

  test('no pose keeps the count and clears readings', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);
    for (final d in [10.0, 90.0, 10.0]) {
      analyzer.analyze(poseFrame(leftDegrees: d).pose);
    }

    final analysis = analyzer.analyze(null);

    expect(analysis.repCount, 1);
    expect(analysis.angle, isNull);
    expect(analysis.frameOk, isFalse);
    expect(analysis.minLikelihood, isNull);
    expect(analysis.inTarget, isNull);
  });

  test('switching side resets the counter', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);
    for (final d in [10.0, 90.0, 10.0]) {
      analyzer.analyze(poseFrame(leftDegrees: d).pose);
    }

    analyzer.selectSide(BodySide.right);

    expect(analyzer.repCount, 0);
    expect(analyzer.side, BodySide.right);
  });

  test('carries compensation flags from the checker', () {
    final analyzer = PoseAnalyzer(exercise: _shoulder);

    final analysis = analyzer.analyze(
      poseFrame(leftDegrees: 10, leanDegrees: 25).pose,
    );

    expect(analysis.compensation, {Compensation.trunkLean});
  });
}
