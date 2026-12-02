import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/detected_hand.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/features/hand/presentation/widgets/_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/hand_fixtures.dart';

void main() {
  group('mapNormalizedToCanvas', () {
    const canvas = Size(200, 400);

    test('scales 0-1 coordinates to the canvas', () {
      expect(
        mapNormalizedToCanvas(
          x: 0.25,
          y: 0.5,
          canvasSize: canvas,
          mirror: false,
        ),
        const Offset(50, 200),
      );
    });

    test('flips x for a mirrored preview but not y', () {
      expect(
        mapNormalizedToCanvas(
          x: 0.25,
          y: 0.5,
          canvasSize: canvas,
          mirror: true,
        ),
        const Offset(150, 200),
      );
    });
  });

  test('every bone joins two valid landmarks', () {
    for (final (a, b) in HandPainter.bones) {
      expect(a, inInclusiveRange(0, 20));
      expect(b, inInclusiveRange(0, 20));
      expect(a, isNot(b));
    }
  });

  testWidgets('shows a black placeholder until the camera is ready', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 300,
            child: HandPreview(
              controller: null,
              frame: null,
              selectedSide: BodySide.left,
              mirror: true,
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(HandPreview)), const Size(300, 400));
  });

  testWidgets('the painter draws a hand and a dimmed second hand', (
    tester,
  ) async {
    // The overlay expects landmarks normalised to 0-1.
    DetectedHand normalised(List<HandPoint> points, BodySide side) {
      final scaled = [
        for (final p in points) HandPoint(p.x * 5 + 0.5, 1 - p.y * 5),
      ];
      return DetectedHand(
        worldPoints: points,
        imagePoints: scaled,
        side: side,
        score: 0.9,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 300,
          height: 400,
          child: CustomPaint(
            painter: HandPainter(
              hands: [
                normalised(openHand(), BodySide.left),
                normalised(fist(), BodySide.right),
              ],
              selectedSide: BodySide.left,
              mirror: true,
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
