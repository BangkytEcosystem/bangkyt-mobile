import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/compensation_checker.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/exercise/presentation/cubit/session_cubit.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:camera/camera.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class FakePoseSource implements PoseSource {
  FakePoseSource({this.failure});

  final Failure? failure;
  final controllerStream = StreamController<PoseFrame>.broadcast();
  bool disposed = false;

  @override
  Stream<PoseFrame> get frames => controllerStream.stream;

  @override
  CameraController? get controller => null;

  @override
  bool get isFrontCamera => true;

  @override
  Future<void> initialize() async {
    if (failure != null) throw failure!;
  }

  @override
  Future<void> dispose() async => disposed = true;

  void add(PoseFrame frame) => controllerStream.add(frame);
}

PoseLandmark _lm(
  PoseLandmarkType type,
  double x,
  double y, [
  double likelihood = 0.9,
]) {
  return PoseLandmark(type: type, x: x, y: y, z: 0, likelihood: likelihood);
}

/// Upright torso with both arms; each arm's shoulder angle (elbow-shoulder-hip)
/// is the given number of degrees.
PoseFrame _frame({
  double leftDegrees = 0,
  double rightDegrees = 0,
  double leanDegrees = 0,
  double elbowLikelihood = 0.9,
}) {
  final lean = 100 * tan(leanDegrees * pi / 180);
  final ls = Offset(80 + lean, 100);
  final rs = Offset(120 + lean, 100);
  const lh = Offset(85, 200);
  const rh = Offset(115, 200);

  Offset elbow(Offset shoulder, Offset hip, double degrees, int turn) {
    final towardHip = atan2(hip.dy - shoulder.dy, hip.dx - shoulder.dx);
    final a = towardHip + turn * degrees * pi / 180;
    return shoulder + Offset(cos(a), sin(a)) * 80;
  }

  final le = elbow(ls, lh, leftDegrees, -1);
  final re = elbow(rs, rh, rightDegrees, 1);

  return PoseFrame(
    pose: Pose(
      landmarks: {
        PoseLandmarkType.leftShoulder: _lm(
          PoseLandmarkType.leftShoulder,
          ls.dx,
          ls.dy,
        ),
        PoseLandmarkType.rightShoulder: _lm(
          PoseLandmarkType.rightShoulder,
          rs.dx,
          rs.dy,
        ),
        PoseLandmarkType.leftHip: _lm(PoseLandmarkType.leftHip, lh.dx, lh.dy),
        PoseLandmarkType.rightHip: _lm(PoseLandmarkType.rightHip, rh.dx, rh.dy),
        PoseLandmarkType.leftElbow: _lm(
          PoseLandmarkType.leftElbow,
          le.dx,
          le.dy,
          elbowLikelihood,
        ),
        PoseLandmarkType.rightElbow: _lm(
          PoseLandmarkType.rightElbow,
          re.dx,
          re.dy,
          elbowLikelihood,
        ),
      },
    ),
    imageSize: const Size(480, 640),
    timestamp: DateTime(2026),
  );
}

PoseFrame _noPerson() => PoseFrame(
  pose: null,
  imageSize: const Size(480, 640),
  timestamp: DateTime(2026),
);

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

    await send(_frame(leftDegrees: 10));
    expect(running().angle, closeTo(10, 1e-6));
    expect(running().frameOk, isTrue);

    await send(_frame(leftDegrees: 90));
    expect(running().phase, RepPhase.active);
    await send(_frame(leftDegrees: 10));

    expect(running().repCount, 1);
    expect(running().phase, RepPhase.rest);
  });

  test('tracks the selected side only', () async {
    await cubit.start();

    // Right arm moves while the left is selected: nothing counts.
    for (final d in [10.0, 90.0, 10.0]) {
      await send(_frame(rightDegrees: d));
    }
    expect(running().repCount, 0);

    cubit.selectSide(BodySide.right);
    for (final d in [10.0, 90.0, 10.0]) {
      await send(_frame(rightDegrees: d));
    }

    expect(running().side, BodySide.right);
    expect(running().repCount, 1);
  });

  test('switching side resets the rep count', () async {
    await cubit.start();
    for (final d in [10.0, 90.0, 10.0]) {
      await send(_frame(leftDegrees: d));
    }
    expect(running().repCount, 1);

    cubit.selectSide(BodySide.right);

    expect(running().repCount, 0);
  });

  test('a frame with nobody keeps the count and clears frameOk', () async {
    await cubit.start();
    for (final d in [10.0, 90.0, 10.0]) {
      await send(_frame(leftDegrees: d));
    }

    await send(_noPerson());

    expect(running().repCount, 1);
    expect(running().frameOk, isFalse);
    expect(running().angle, isNull);
  });

  test('low-confidence landmarks give no angle and frameOk false', () async {
    await cubit.start();

    await send(_frame(leftDegrees: 40, elbowLikelihood: 0.1));

    expect(running().angle, isNull);
    expect(running().frameOk, isFalse);
  });

  test('flags trunk lean as compensation', () async {
    await cubit.start();

    await send(_frame(leftDegrees: 10));
    expect(running().compensation, isEmpty);

    await send(_frame(leftDegrees: 10, leanDegrees: 25));
    expect(running().compensation, {Compensation.trunkLean});
  });

  test('close disposes the source and stops listening', () async {
    await cubit.start();

    await cubit.close();

    expect(source.disposed, isTrue);
  });
}
