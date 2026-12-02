import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/exercise/presentation/cubit/session_cubit.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pose_fixtures.dart';

final _shoulderFlexion = poseExercises.firstWhere(
  (e) => e.id == 'shoulder_flexion',
);

void main() {
  late FakePoseSource source;
  late SessionCubit cubit;

  setUp(() {
    source = FakePoseSource();
    cubit = SessionCubit(source: source, exercise: _shoulderFlexion);
  });

  tearDown(() => cubit.close());

  SessionRunning running() => cubit.state as SessionRunning;

  Future<void> send(PoseFrame frame) async {
    source.add(frame);
    await pumpEventQueue();
  }

  test('starts in initializing, then runs once the camera is open', () async {
    expect(cubit.state, isA<SessionInitializing>());

    await cubit.start();

    expect(running().repCount, 0);
    expect(running().side, BodySide.left);
  });

  test('reports a camera failure', () async {
    final failing = SessionCubit(
      source: FakePoseSource(failure: const CameraFailure('tidak bisa')),
      exercise: _shoulderFlexion,
    );
    addTearDown(failing.close);

    await failing.start();

    final state = failing.state as SessionFailed;
    expect(state.failure.message, 'tidak bisa');
  });

  test('reads the joint angle and counts a full rep', () async {
    await cubit.start();

    await send(poseFrame(leftDegrees: 10));
    expect(running().angle, closeTo(10, 1e-6));
    expect(running().frameOk, isTrue);

    await send(poseFrame(leftDegrees: 90));
    expect(running().phase, RepPhase.active);
    await send(poseFrame(leftDegrees: 10));

    expect(running().repCount, 1);
    expect(running().phase, RepPhase.rest);
  });

  test('tracks the selected side only', () async {
    await cubit.start();

    // Right arm moves while the left is selected: nothing counts.
    for (final d in [10.0, 90.0, 10.0]) {
      await send(poseFrame(rightDegrees: d));
    }
    expect(running().repCount, 0);

    cubit.selectSide(BodySide.right);
    for (final d in [10.0, 90.0, 10.0]) {
      await send(poseFrame(rightDegrees: d));
    }

    expect(running().side, BodySide.right);
    expect(running().repCount, 1);
  });

  test('switching side resets the rep count', () async {
    await cubit.start();
    for (final d in [10.0, 90.0, 10.0]) {
      await send(poseFrame(leftDegrees: d));
    }
    expect(running().repCount, 1);

    cubit.selectSide(BodySide.right);

    expect(running().repCount, 0);
  });

  test('a frame with nobody keeps the count and clears frameOk', () async {
    await cubit.start();
    for (final d in [10.0, 90.0, 10.0]) {
      await send(poseFrame(leftDegrees: d));
    }

    await send(noPersonFrame());

    expect(running().repCount, 1);
    expect(running().frameOk, isFalse);
    expect(running().angle, isNull);
  });

  test('low-confidence landmarks give no angle and frameOk false', () async {
    await cubit.start();

    await send(poseFrame(leftDegrees: 40, elbowLikelihood: 0.1));

    expect(running().angle, isNull);
    expect(running().frameOk, isFalse);
  });

  test('flags trunk lean as compensation', () async {
    await cubit.start();

    await send(poseFrame(leftDegrees: 10));
    expect(running().compensation, isEmpty);

    await send(poseFrame(leftDegrees: 10, leanDegrees: 25));
    expect(running().compensation, {Compensation.trunkLean});
  });

  test('close disposes the source and stops listening', () async {
    await cubit.start();

    await cubit.close();

    expect(source.disposed, isTrue);
  });
}
