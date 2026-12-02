import 'dart:async';
import 'dart:ui';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/detected_hand.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/services/hand_detection_service.dart';
import 'package:camera/camera.dart';

/// A [HandSource] driven by hand: push frames with [add].
class FakeHandSource implements HandSource {
  FakeHandSource({this.failure});

  final Failure? failure;
  final _frames = StreamController<HandFrame>.broadcast();
  bool disposed = false;

  @override
  int droppedFrames = 0;

  @override
  double conversionMs = 0;

  @override
  Stream<HandFrame> get frames => _frames.stream;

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

  void add(HandFrame frame) => _frames.add(frame);
}

/// One hand frame. [points] are used for both the metric and the overlay.
HandFrame handFrame(
  List<HandPoint>? points, {
  BodySide side = BodySide.left,
  double score = 0.9,
  DateTime? timestamp,
}) => HandFrame(
  hands: [
    if (points != null)
      DetectedHand(
        worldPoints: points,
        imagePoints: points,
        side: side,
        score: score,
        rawLabel: side == BodySide.left ? 'Right' : 'Left',
      ),
  ],
  imageSize: const Size(240, 360),
  timestamp: timestamp ?? DateTime(2026),
);
