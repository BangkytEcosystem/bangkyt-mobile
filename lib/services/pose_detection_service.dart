import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/services/logger_service.dart';
import 'package:camera/camera.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

/// One processed camera frame. Frames themselves are never kept: only the
/// landmarks leave this service, and only in memory.
class PoseFrame {
  const PoseFrame({
    required this.pose,
    required this.imageSize,
    required this.timestamp,
  });

  /// Null when ML Kit found nobody in the frame.
  final Pose? pose;

  /// Size of the upright image the landmark coordinates refer to.
  final Size imageSize;

  final DateTime timestamp;
}

/// Source of pose frames; lets the session logic run against a fake in tests.
abstract interface class PoseSource {
  Stream<PoseFrame> get frames;
  CameraController? get controller;
  bool get isFrontCamera;

  /// Throws [CameraFailure] if the camera cannot be opened.
  Future<void> initialize();
  Future<void> dispose();
}

/// Camera + ML Kit pose detector as a single stream of [PoseFrame]s.
class PoseDetectionService implements PoseSource {
  CameraController? _controller;
  CameraDescription? _camera;
  bool _isDetecting = false;
  bool _disposed = false;

  final PoseDetector _detector = PoseDetector(
    options: PoseDetectorOptions(mode: PoseDetectionMode.stream),
  );
  final StreamController<PoseFrame> _frames =
      StreamController<PoseFrame>.broadcast();

  @override
  CameraController? get controller => _controller;

  @override
  Stream<PoseFrame> get frames => _frames.stream;

  /// Front camera previews are mirrored while landmarks are not, so
  /// overlays must flip x for it.
  @override
  bool get isFrontCamera => _camera?.lensDirection == CameraLensDirection.front;

  @override
  Future<void> initialize({
    CameraLensDirection lensDirection = CameraLensDirection.front,
  }) async {
    try {
      final cameras = await availableCameras();
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == lensDirection,
        orElse: () => cameras.first,
      );
      _camera = camera;

      // NV21 so one conversion path works for ML Kit on Android.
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
      // Codes: CameraAccessDenied, CameraAccessDeniedWithoutPrompt,
      // CameraAccessRestricted.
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
    }
  }

  void _onFrame(CameraImage image) {
    if (_isDetecting || _disposed || _camera == null) return;
    _isDetecting = true;

    final input = _toInputImage(image, _camera!);
    final rotated = _camera!.sensorOrientation % 180 != 0;
    final imageSize = rotated
        ? Size(image.height.toDouble(), image.width.toDouble())
        : Size(image.width.toDouble(), image.height.toDouble());

    _detector
        .processImage(input)
        .then((poses) {
          if (_disposed || _frames.isClosed) return;
          _frames.add(
            PoseFrame(
              pose: poses.isEmpty ? null : poses.first,
              imageSize: imageSize,
              timestamp: DateTime.now(),
            ),
          );
        })
        .catchError((Object error, StackTrace stackTrace) {
          LoggerService.e('Pose detection failed', error, stackTrace);
        })
        .whenComplete(() => _isDetecting = false);
  }

  /// If landmarks look offset or rotated on a device, check here first.
  InputImage _toInputImage(CameraImage image, CameraDescription camera) {
    final rotation =
        InputImageRotationValue.fromRawValue(camera.sensorOrientation) ??
        InputImageRotation.rotation0deg;

    // With ImageFormatGroup.nv21 the camera plugin already delivers the whole
    // frame as one plane, so use it as is. Joining planes through a List<int>
    // copied every frame twice (~6 ms on a desktop, more on a phone).
    final planes = image.planes;
    final Uint8List bytes;
    if (planes.length == 1) {
      bytes = planes.first.bytes;
    } else {
      final builder = BytesBuilder(copy: false);
      for (final plane in planes) {
        builder.add(plane.bytes);
      }
      bytes = builder.toBytes();
    }

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: InputImageFormat.nv21,
        bytesPerRow: image.planes.first.bytesPerRow,
      ),
    );
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    final controller = _controller;
    if (controller != null) {
      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await controller.dispose();
    }
    await _detector.close();
    await _frames.close();
  }
}
