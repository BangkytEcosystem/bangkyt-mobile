import 'dart:async';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/core/utils/nv21_converter.dart';
import 'package:bangkyt/features/hand/domain/detected_hand.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/services/logger_service.dart';
import 'package:camera/camera.dart';
import 'package:flutter/painting.dart';
import 'package:mediapipe_vision/mediapipe_vision.dart';

/// Hands found in one analysed frame.
class HandFrame {
  const HandFrame({
    required this.hands,
    required this.imageSize,
    required this.timestamp,
  });

  final List<DetectedHand> hands;

  /// Size of the upright, down-sampled image the normalised landmarks refer to.
  final Size imageSize;
  final DateTime timestamp;
}

/// Source of hand frames, so cubits can be tested with a fake.
abstract interface class HandSource {
  Stream<HandFrame> get frames;
  CameraController? get controller;
  bool get isFrontCamera;

  /// Frames the detector skipped because it was still busy.
  int get droppedFrames;

  /// Time the last NV21 to RGB conversion took, in milliseconds.
  double get conversionMs;

  /// Throws [CameraFailure] or [DetectionFailure] if it cannot start.
  Future<void> initialize();
  Future<void> dispose();
}

/// Camera + MediaPipe Hand Landmarker as a single stream of [HandFrame]s.
///
/// Frames go in unmirrored and turned upright by the sensor orientation (done
/// in the RGB conversion, not by the model), so landmarks are normalised to the
/// upright picture and the model's handedness label is the opposite of the
/// person's real hand (see `sideFromModelLabel`).
class HandDetectionService implements HandSource {
  /// Keep every n-th pixel when converting. The hand model works on a small
  /// crop, so a 720x480 camera frame is sampled down to 360x240.
  static const int downsample = 2;

  CameraController? _controller;
  CameraDescription? _camera;
  HandLandmarker? _landmarker;
  StreamSubscription<HandLandmarkerResult>? _subscription;
  Size _uprightSize = Size.zero;
  bool _disposed = false;
  double _conversionMs = 0;

  final Stopwatch _clock = Stopwatch()..start();
  int _lastTimestamp = -1;

  final StreamController<HandFrame> _frames =
      StreamController<HandFrame>.broadcast();

  @override
  CameraController? get controller => _controller;

  @override
  Stream<HandFrame> get frames => _frames.stream;

  /// Front camera previews are mirrored while landmarks are not, so overlays
  /// must flip x for it.
  @override
  bool get isFrontCamera => _camera?.lensDirection == CameraLensDirection.front;

  @override
  int get droppedFrames => _landmarker?.droppedFrames ?? 0;

  @override
  double get conversionMs => _conversionMs;

  @override
  Future<void> initialize() async {
    try {
      // Model first: no point opening the camera if it cannot be loaded.
      final landmarker = await HandLandmarker.create(
        HandLandmarkerOptions(
          model: VisionModels.handLandmarker,
          runningMode: RunningMode.liveStream,
          numHands: 2,
        ),
      );
      _landmarker = landmarker;
      // Google requires a result listener before the first frame.
      _subscription = landmarker.results.listen(
        _onResult,
        onError: (Object error, StackTrace stackTrace) =>
            LoggerService.e('Hand detection failed', error, stackTrace),
      );

      final cameras = await availableCameras();
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );
      _camera = camera;

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      _controller = controller;
      await controller.initialize();
      await controller.startImageStream(_onFrame);
    } on CameraException catch (error, stackTrace) {
      LoggerService.e('Camera init failed', error, stackTrace);
      final denied = error.code.startsWith('CameraAccess');
      throw CameraFailure(
        denied
            ? 'Izin kamera belum diberikan. Aktifkan di pengaturan.'
            : 'Kamera tidak dapat digunakan.',
      );
    } on StateError catch (error, stackTrace) {
      // firstWhere on an empty camera list.
      LoggerService.e('No camera available', error, stackTrace);
      throw const CameraFailure('Kamera tidak ditemukan.');
    } on MediaPipeException catch (error, stackTrace) {
      LoggerService.e('Hand model failed to start', error, stackTrace);
      throw const DetectionFailure('Pengenal tangan tidak dapat dimulai.');
    }
  }

  void _onFrame(CameraImage image) {
    final landmarker = _landmarker;
    final camera = _camera;
    if (_disposed || landmarker == null || camera == null) return;

    final width = image.width;
    final height = image.height;
    final nv21 = image.planes.first.bytes;
    final rotation = camera.sensorOrientation;

    final outWidth = width ~/ downsample;
    final outHeight = height ~/ downsample;
    _uprightSize = rotation % 180 != 0
        ? Size(outHeight.toDouble(), outWidth.toDouble())
        : Size(outWidth.toDouble(), outHeight.toDouble());

    // A repeated timestamp throws, so move on by a millisecond if needed.
    final now = _clock.elapsedMilliseconds;
    _lastTimestamp = now > _lastTimestamp ? now : _lastTimestamp + 1;

    try {
      landmarker.detectAsync(
        // Deferred: a frame the detector drops is never converted.
        VisionImage.deferred(() {
          final timer = Stopwatch()..start();
          final rgb = nv21ToRgb(
            nv21,
            width: width,
            height: height,
            step: downsample,
            rotation: rotation,
          );
          _conversionMs = timer.elapsedMicroseconds / 1000;
          return VisionImage.fromPixels(
            pixels: rgb.bytes,
            width: rgb.width,
            height: rgb.height,
            format: VisionPixelFormat.rgb,
          );
        }),
        timestampMilliseconds: _lastTimestamp,
        // No rotationDegrees: the picture is already upright, so the
        // landmarks are normalised to exactly what the model was given.
      );
    } on Object catch (error, stackTrace) {
      LoggerService.e('Hand frame rejected', error, stackTrace);
    }
  }

  void _onResult(HandLandmarkerResult result) {
    if (_disposed || _frames.isClosed) return;

    final hands = <DetectedHand>[];
    for (var i = 0; i < result.handLandmarks.length; i++) {
      if (i >= result.handWorldLandmarks.length) break;
      final category =
          i < result.handedness.length && result.handedness[i].isNotEmpty
          ? result.handedness[i].first
          : null;

      hands.add(
        DetectedHand(
          worldPoints: [
            for (final p in result.handWorldLandmarks[i])
              HandPoint(p.x, p.y, p.z),
          ],
          imagePoints: [
            for (final p in result.handLandmarks[i]) HandPoint(p.x, p.y, p.z),
          ],
          side: sideFromModelLabel(
            category?.categoryName,
            inputMirrored: false,
          ),
          score: category?.score ?? 0,
          rawLabel: category?.categoryName,
        ),
      );
    }

    _frames.add(
      HandFrame(
        hands: hands,
        imageSize: _uprightSize,
        timestamp: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;

    final controller = _controller;
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await controller.dispose();
    }
    // Runs the frame in flight, then closes the results stream.
    await _landmarker?.dispose();
    await _subscription?.cancel();
    await _frames.close();
  }
}
