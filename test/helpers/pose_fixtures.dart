import 'dart:async';
import 'dart:math';
import 'dart:ui';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/services/pose_detection_service.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// A [PoseSource] driven by hand: push frames with [add].
class FakePoseSource implements PoseSource {
  FakePoseSource({this.failure});

  final Failure? failure;
  final _frames = StreamController<PoseFrame>.broadcast();
  bool disposed = false;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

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

  void add(PoseFrame frame) => _frames.add(frame);
}

PoseLandmark _lm(
  PoseLandmarkType type,
  double x,
  double y, [
  double likelihood = 0.9,
]) {
  return PoseLandmark(type: type, x: x, y: y, z: 0, likelihood: likelihood);
}

/// Upright front view with both arms. Each arm's shoulder angle
/// (elbow-shoulder-hip) is the given number of degrees; the torso is 100 px
/// long and [leanDegrees] tilts the shoulders sideways.
PoseFrame poseFrame({
  double leftDegrees = 0,
  double rightDegrees = 0,
  double leanDegrees = 0,
  double elbowLikelihood = 0.9,
  DateTime? timestamp,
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
    timestamp: timestamp ?? DateTime(2026),
  );
}

PoseFrame noPersonFrame({DateTime? timestamp}) => PoseFrame(
  pose: null,
  imageSize: const Size(480, 640),
  timestamp: timestamp ?? DateTime(2026),
);
