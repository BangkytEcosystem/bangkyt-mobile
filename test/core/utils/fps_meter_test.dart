import 'package:bangkyt/core/utils/fps_meter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 12, 2);

  test('is zero until two frames have arrived', () {
    final meter = FpsMeter();

    expect(meter.fps, 0);
    expect(meter.tick(start), 0);
  });

  test('measures a steady rate', () {
    final meter = FpsMeter();

    double fps = 0;
    for (var i = 0; i <= 20; i++) {
      fps = meter.tick(start.add(Duration(milliseconds: i * 100)));
    }

    expect(fps, closeTo(10, 1e-9));
  });

  test('only looks at frames inside the window', () {
    final meter = FpsMeter(window: const Duration(seconds: 1));

    // 2 s at 10 fps, then 1 s at 30 fps.
    for (var i = 0; i < 20; i++) {
      meter.tick(start.add(Duration(milliseconds: i * 100)));
    }
    double fps = 0;
    for (var i = 1; i <= 30; i++) {
      fps = meter.tick(
        start.add(Duration(milliseconds: 2000 + i * 1000 ~/ 30)),
      );
    }

    expect(fps, closeTo(30, 1));
  });

  test('reset forgets earlier frames', () {
    final meter = FpsMeter();
    meter.tick(start);
    meter.tick(start.add(const Duration(milliseconds: 100)));

    meter.reset();

    expect(meter.fps, 0);
  });
}
