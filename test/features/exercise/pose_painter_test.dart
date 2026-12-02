import 'package:bangkyt/features/exercise/presentation/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

void main() {
  group('mapLandmarkToCanvas', () {
    const image = Size(480, 640);
    const canvas = Size(240, 320);

    test('scales image pixels to the canvas', () {
      final offset = mapLandmarkToCanvas(
        x: 120,
        y: 160,
        imageSize: image,
        canvasSize: canvas,
        mirror: false,
      );

      expect(offset, const Offset(60, 80));
    });

    test('mirroring flips x only', () {
      final offset = mapLandmarkToCanvas(
        x: 120,
        y: 160,
        imageSize: image,
        canvasSize: canvas,
        mirror: true,
      );

      expect(offset, const Offset(180, 80));
    });
  });

  testWidgets('paints a pose with labels without errors', (tester) async {
    PoseLandmark lm(PoseLandmarkType t, double x, double y, double p) =>
        PoseLandmark(type: t, x: x, y: y, z: 0, likelihood: p);

    final pose = Pose(
      landmarks: {
        PoseLandmarkType.leftShoulder: lm(
          PoseLandmarkType.leftShoulder,
          100,
          100,
          0.9,
        ),
        PoseLandmarkType.leftElbow: lm(
          PoseLandmarkType.leftElbow,
          120,
          200,
          0.9,
        ),
        PoseLandmarkType.leftWrist: lm(
          PoseLandmarkType.leftWrist,
          160,
          260,
          0.1,
        ),
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 240,
          height: 320,
          child: CustomPaint(
            painter: PosePainter(
              pose: pose,
              imageSize: const Size(480, 640),
              mirror: true,
              labels: const {PoseLandmarkType.leftElbow: '90°'},
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
