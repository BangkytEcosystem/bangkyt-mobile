import 'package:bangkyt/core/errors/failure.dart';
import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_exercise.dart';
import 'package:bangkyt/features/hand/presentation/cubit/hand_session_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/hand_fixtures.dart';
import '../../helpers/hand_session_fixtures.dart';

HandSessionCubit _cubit(
  FakeHandSource source, {
  String id = 'hand_open_close',
  BodySide side = BodySide.left,
}) => HandSessionCubit(
  source: source,
  exercise: handExercises.firstWhere((e) => e.id == id),
  side: side,
);

HandSessionRunning _running(HandSessionCubit cubit) =>
    cubit.state as HandSessionRunning;

void main() {
  test('starts initializing, then runs once the source is ready', () async {
    final cubit = _cubit(FakeHandSource());
    expect(cubit.state, isA<HandSessionInitializing>());

    await cubit.start();

    expect(cubit.state, isA<HandSessionRunning>());
    expect(_running(cubit).frameOk, isFalse);
    await cubit.close();
  });

  test('reports a failure when the source cannot start', () async {
    final cubit = _cubit(
      FakeHandSource(failure: const CameraFailure('Izin kamera belum.')),
    );

    await cubit.start();

    final state = cubit.state as HandSessionFailed;
    expect(state.failure.message, 'Izin kamera belum.');
    await cubit.close();
  });

  test('turns frames into a metric and counts reps', () async {
    final source = FakeHandSource();
    final cubit = _cubit(source);
    await cubit.start();

    source.add(handFrame(openHand()));
    await pumpEventQueue();
    source.add(handFrame(fist()));
    await pumpEventQueue();
    expect(_running(cubit).metric, closeTo(90, 1e-6));
    expect(_running(cubit).repCount, 0);

    source.add(handFrame(openHand()));
    await pumpEventQueue();

    expect(_running(cubit).repCount, 1);
    expect(_running(cubit).frameOk, isTrue);
    await cubit.close();
  });

  test('ignores a hand on the other side', () async {
    final source = FakeHandSource();
    final cubit = _cubit(source, side: BodySide.left);
    await cubit.start();

    source.add(handFrame(fist(), side: BodySide.right));
    await pumpEventQueue();

    expect(_running(cubit).frameOk, isFalse);
    expect(_running(cubit).analysis.detectedSides, {BodySide.right});
    await cubit.close();
  });

  test('selecting a side restarts the count and picks that hand', () async {
    final source = FakeHandSource();
    final cubit = _cubit(source);
    await cubit.start();
    source.add(handFrame(openHand()));
    await pumpEventQueue();
    source.add(handFrame(fist()));
    await pumpEventQueue();
    source.add(handFrame(openHand()));
    await pumpEventQueue();
    expect(_running(cubit).repCount, 1);

    cubit.selectSide(BodySide.right);

    expect(_running(cubit).side, BodySide.right);
    expect(_running(cubit).repCount, 0);
    await cubit.close();
  });

  test('passes through the source diagnostics', () async {
    final source = FakeHandSource()
      ..droppedFrames = 7
      ..conversionMs = 4.5;
    final cubit = _cubit(source);
    await cubit.start();

    source.add(handFrame(openHand()));
    await pumpEventQueue();

    expect(_running(cubit).droppedFrames, 7);
    expect(_running(cubit).conversionMs, 4.5);
    await cubit.close();
  });

  test('disposes the source on close', () async {
    final source = FakeHandSource();
    final cubit = _cubit(source);
    await cubit.start();

    await cubit.close();

    expect(source.disposed, isTrue);
  });
}
