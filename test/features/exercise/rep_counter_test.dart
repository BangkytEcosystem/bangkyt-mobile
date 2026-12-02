import 'package:bangkyt/features/exercise/domain/rep_counter.dart';
import 'package:flutter_test/flutter_test.dart';

RepCounter _counter() => RepCounter(restBelow: 30, activeAbove: 60);

void feed(RepCounter counter, Iterable<double?> values) {
  for (final value in values) {
    counter.update(value);
  }
}

void main() {
  test('counts a rep when the metric goes up and returns to rest', () {
    final counter = _counter();

    feed(counter, [10, 20, 40, 70, 90, 70, 40, 20, 10]);

    expect(counter.repCount, 1);
    expect(counter.peaks, [90]);
    expect(counter.phase, RepPhase.rest);
  });

  test('counts several reps and records each peak', () {
    final counter = _counter();

    feed(counter, [10, 80, 10, 10, 100, 10, 10, 70, 10]);

    expect(counter.repCount, 3);
    expect(counter.peaks, [80, 100, 70]);
  });

  test('a half rep that never reaches the active threshold is not counted', () {
    final counter = _counter();

    feed(counter, [10, 30.1, 45, 55, 59, 45, 20, 10]);

    expect(counter.repCount, 0);
    expect(counter.phase, RepPhase.rest);
  });

  test('jitter inside the neutral band does not create extra reps', () {
    final counter = _counter();

    feed(counter, [
      10, 28, 35, 29, 40, 33, // wobbling while still at rest
      55, 62, 58, 64, 61, 90, 88, 92, // reaching the top, wobbling there
      70, 62, 66, 45, 50, 40, // coming down, wobbling in the band
      25, 31, 28, // back at rest, noise around the rest line
    ]);

    expect(counter.repCount, 1);
    expect(counter.peaks, [92]);
  });

  test('missing frames are ignored and do not end or start a rep', () {
    final counter = _counter();

    feed(counter, [10, 70, null, null, 80, null, 10]);

    expect(counter.repCount, 1);
    expect(counter.peaks, [80]);
  });

  test('starting already raised does not count until rest was seen', () {
    final counter = _counter();

    feed(counter, [90, 85, 70, 50]);
    expect(counter.repCount, 0);
    expect(counter.phase, RepPhase.unknown);

    feed(counter, [20, 80, 15]);
    expect(counter.repCount, 1);
  });

  test('update reports the peak only on the frame a rep completes', () {
    final counter = _counter();

    expect(counter.update(10), isNull);
    expect(counter.update(75), isNull);
    expect(counter.update(20), 75);
    expect(counter.update(10), isNull);
  });

  test('reset clears counts and phase', () {
    final counter = _counter();
    feed(counter, [10, 80, 10]);

    counter.reset();

    expect(counter.repCount, 0);
    expect(counter.peaks, isEmpty);
    expect(counter.phase, RepPhase.unknown);
  });

  test('rejects thresholds that leave no gap', () {
    expect(
      () => RepCounter(restBelow: 60, activeAbove: 60),
      throwsAssertionError,
    );
  });
}
