import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:bangkyt/features/hand/domain/hand_metrics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/hand_fixtures.dart';

void main() {
  group('jointAngle', () {
    test('measures the included angle at the middle point in 3D', () {
      const a = HandPoint(1, 0, 0);
      const b = HandPoint(0, 0, 0);
      const c = HandPoint(0, 0, 1);

      expect(jointAngle(a, b, c), closeTo(90, 1e-9));
    });

    test('is 180 for a straight chain', () {
      expect(
        jointAngle(
          const HandPoint(-1, 0, 0),
          const HandPoint(0, 0, 0),
          const HandPoint(2, 0, 0),
        ),
        closeTo(180, 1e-9),
      );
    });

    test('is null when two points coincide', () {
      const p = HandPoint(0.1, 0.2, 0.3);
      expect(jointAngle(p, p, const HandPoint(1, 1, 1)), isNull);
    });
  });

  group('fingerFlexion', () {
    test('is about zero for a straight finger', () {
      expect(fingerFlexion(openHand(), Finger.indexFinger), closeTo(0, 1e-6));
    });

    test('averages the knuckle and middle joint bends', () {
      final hand = buildHand(bend: (mcp: 40, pip: 60, dip: 0));

      expect(fingerFlexion(hand, Finger.middleFinger), closeTo(50, 1e-6));
    });

    test('reads a curl towards the camera that a 2D view would miss', () {
      // Curling along z shortens the finger's 2D projection but the 3D angle
      // still reports the full bend.
      final hand = buildHand(bend: (mcp: 60, pip: 60, dip: 0));

      expect(fingerFlexion(hand, Finger.pinkyFinger), closeTo(60, 1e-6));
    });

    test('is null when the landmark list is incomplete', () {
      expect(
        fingerFlexion(openHand().sublist(0, 10), Finger.indexFinger),
        isNull,
      );
    });
  });

  group('openCloseScore', () {
    test('is about zero for an open hand', () {
      expect(openCloseScore(openHand()), closeTo(0, 1e-6));
    });

    test('is high for a fist', () {
      // Mean of (mcp + pip) / 2 = (85 + 95) / 2.
      expect(openCloseScore(fist()), closeTo(90, 1e-6));
    });

    test('lies between the two for a half-closed hand', () {
      final half = buildHand(bend: (mcp: 40, pip: 40, dip: 20));

      expect(openCloseScore(half), closeTo(40, 1e-6));
    });

    test('is the mean over the four fingers', () {
      final hand = buildHand(
        perFinger: {Finger.indexFinger: (mcp: 80, pip: 80, dip: 0)},
      );

      expect(openCloseScore(hand), closeTo(80 / 4, 1e-6));
    });

    test('does not depend on hand size', () {
      expect(
        openCloseScore(fist(scale: 2)),
        closeTo(openCloseScore(fist())!, 1e-9),
      );
    });

    test('is null for an incomplete hand', () {
      expect(openCloseScore(const []), isNull);
    });
  });

  group('palmSize', () {
    test('is the wrist to middle finger knuckle distance', () {
      final hand = openHand();

      expect(
        palmSize(hand),
        closeTo(
          hand[HandIndex.wrist].distanceTo(hand[HandIndex.middleMcp]),
          1e-12,
        ),
      );
    });

    test('scales with the hand', () {
      expect(
        palmSize(openHand(scale: 2))!,
        closeTo(palmSize(openHand())! * 2, 1e-9),
      );
    });
  });

  group('thumbOpposition', () {
    test('finds the fingertip the thumb is touching', () {
      final base = openHand();
      final ring = base[Finger.ringFinger.tip];
      final hand = buildHand(thumbTip: ring);

      final result = thumbOpposition(hand)!;

      expect(result.closest, Finger.ringFinger);
      expect(result.closestDistance, closeTo(0, 1e-9));
    });

    test('is normalised by palm size, so hand size does not matter', () {
      final small = thumbOpposition(openHand())!;
      final big = thumbOpposition(openHand(scale: 3))!;

      expect(big.closestDistance, closeTo(small.closestDistance, 1e-9));
    });

    test('reports every fingertip distance', () {
      final result = thumbOpposition(openHand())!;

      expect(result.distances.keys, containsAll(Finger.values));
      expect(result.closestDistance, result.distances[result.closest]);
    });

    test('is far from every fingertip when the thumb rests at the side', () {
      expect(thumbOpposition(openHand())!.closestDistance, greaterThan(0.4));
    });

    test('is null for an incomplete hand', () {
      expect(thumbOpposition(openHand().sublist(0, 12)), isNull);
    });
  });
}
