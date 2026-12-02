import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:bangkyt/features/hand/domain/hand_analyzer.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/hand_fixtures.dart';

DetectedHand _hand(
  List<HandPoint> points, {
  BodySide side = BodySide.left,
  double score = 0.9,
}) => DetectedHand(
  worldPoints: points,
  imagePoints: points,
  side: side,
  score: score,
);

HandExercise _exercise(String id) =>
    handExercises.firstWhere((e) => e.id == id);

void main() {
  group('sideFromModelLabel', () {
    test('swaps the label for input that is not mirrored', () {
      // MediaPipe assumes a selfie-style mirrored image. Raw camera frames are
      // not mirrored, so its "Left" is the person's right hand.
      expect(sideFromModelLabel('Left', inputMirrored: false), BodySide.right);
      expect(sideFromModelLabel('Right', inputMirrored: false), BodySide.left);
    });

    test('keeps the label for mirrored input', () {
      expect(sideFromModelLabel('Left', inputMirrored: true), BodySide.left);
      expect(sideFromModelLabel('Right', inputMirrored: true), BodySide.right);
    });

    test('ignores case and rejects unknown labels', () {
      expect(sideFromModelLabel('left', inputMirrored: true), BodySide.left);
      expect(sideFromModelLabel('', inputMirrored: true), isNull);
      expect(sideFromModelLabel(null, inputMirrored: true), isNull);
      expect(sideFromModelLabel('Both', inputMirrored: true), isNull);
    });
  });

  group('hand_open_close', () {
    late HandAnalyzer analyzer;

    setUp(() {
      analyzer = HandAnalyzer(exercise: _exercise('hand_open_close'));
    });

    test('counts one rep per open-close-open cycle', () {
      analyzer.analyze([_hand(openHand())]);
      final closed = analyzer.analyze([_hand(fist())]);
      expect(closed.phase, RepPhase.active);
      expect(closed.repCount, 0);

      final reopened = analyzer.analyze([_hand(openHand())]);
      expect(reopened.repCount, 1);
      expect(reopened.phase, RepPhase.rest);
    });

    test('reports the open-close score as the metric', () {
      final analysis = analyzer.analyze([_hand(fist())]);

      expect(analysis.metric, closeTo(90, 1e-6));
      expect(analysis.inTarget, isTrue);
      expect(analysis.frameOk, isTrue);
    });

    test('a half-closed hand is not in the target range', () {
      final half = buildHand(bend: (mcp: 15, pip: 15, dip: 0));

      expect(analyzer.analyze([_hand(half)]).inTarget, isFalse);
    });

    test('does not count a rep while the hand stays open', () {
      for (var i = 0; i < 5; i++) {
        analyzer.analyze([_hand(openHand())]);
      }

      expect(analyzer.repCount, 0);
    });

    test('a missing hand clears the readings but keeps the count', () {
      analyzer.analyze([_hand(openHand())]);
      analyzer.analyze([_hand(fist())]);
      analyzer.analyze([_hand(openHand())]);

      final analysis = analyzer.analyze(const []);

      expect(analysis.frameOk, isFalse);
      expect(analysis.metric, isNull);
      expect(analysis.repCount, 1);
    });
  });

  group('choosing the hand', () {
    test('uses the hand on the selected side', () {
      final analyzer = HandAnalyzer(
        exercise: _exercise('hand_open_close'),
        side: BodySide.right,
      );

      final analysis = analyzer.analyze([
        _hand(openHand(), side: BodySide.left),
        _hand(fist(), side: BodySide.right),
      ]);

      expect(analysis.metric, closeTo(90, 1e-6));
      expect(analysis.detectedSides, {BodySide.left, BodySide.right});
    });

    test('ignores a hand on the other side but reports it', () {
      final analyzer = HandAnalyzer(exercise: _exercise('hand_open_close'));

      final analysis = analyzer.analyze([_hand(fist(), side: BodySide.right)]);

      expect(analysis.frameOk, isFalse);
      expect(analysis.metric, isNull);
      expect(analysis.detectedSides, {BodySide.right});
    });

    test('ignores a hand whose side is uncertain', () {
      final analyzer = HandAnalyzer(exercise: _exercise('hand_open_close'));

      final analysis = analyzer.analyze([
        _hand(fist(), score: HandAnalyzer.minHandednessScore - 0.01),
      ]);

      expect(analysis.frameOk, isFalse);
    });

    test('switching side starts a fresh count', () {
      final analyzer = HandAnalyzer(exercise: _exercise('hand_open_close'));
      analyzer.analyze([_hand(openHand())]);
      analyzer.analyze([_hand(fist())]);
      analyzer.analyze([_hand(openHand())]);
      expect(analyzer.repCount, 1);

      analyzer.selectSide(BodySide.right);

      expect(analyzer.repCount, 0);
      expect(analyzer.phase, RepPhase.unknown);
    });
  });

  group('thumb_opposition', () {
    late HandAnalyzer analyzer;

    setUp(() {
      analyzer = HandAnalyzer(exercise: _exercise('thumb_opposition'));
    });

    List<HandPoint> touching(Finger finger) =>
        buildHand(thumbTip: openHand()[finger.tip]);

    test('counts a rep when the thumb touches a fingertip and lets go', () {
      analyzer.analyze([_hand(openHand())]);
      final touch = analyzer.analyze([_hand(touching(Finger.middleFinger))]);

      expect(touch.phase, RepPhase.active);
      expect(touch.closestFinger, Finger.middleFinger);
      expect(touch.metric, closeTo(100, 1e-6));

      final release = analyzer.analyze([_hand(openHand())]);
      expect(release.repCount, 1);
    });

    test('a thumb resting at the side is not a touch', () {
      final analysis = analyzer.analyze([_hand(openHand())]);

      expect(analysis.metric, lessThan(analyzer.exercise.restBelow));
      expect(analysis.phase, RepPhase.rest);
    });

    test('works regardless of hand size', () {
      final big = buildHand(
        scale: 2,
        thumbTip: openHand(scale: 2)[Finger.ringFinger.tip],
      );

      analyzer.analyze([_hand(openHand(scale: 2))]);
      expect(analyzer.analyze([_hand(big)]).closestFinger, Finger.ringFinger);
    });
  });

  test('the exercise list matches the CLAUDE.md hand exercises', () {
    expect(handExercises.map((e) => e.id), [
      'hand_open_close',
      'thumb_opposition',
    ]);
  });
}
