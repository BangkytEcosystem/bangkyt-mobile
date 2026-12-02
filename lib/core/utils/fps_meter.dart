import 'dart:collection';

/// Frames per second over a sliding time window. Time is passed in so the
/// meter is deterministic in tests.
class FpsMeter {
  FpsMeter({this.window = const Duration(seconds: 1)});

  final Duration window;
  final Queue<DateTime> _ticks = Queue();

  double get fps {
    if (_ticks.length < 2) return 0;
    final span = _ticks.last.difference(_ticks.first).inMicroseconds;
    if (span <= 0) return 0;
    return (_ticks.length - 1) * Duration.microsecondsPerSecond / span;
  }

  /// Records a frame at [now] and returns the current rate.
  double tick(DateTime now) {
    _ticks.addLast(now);
    while (_ticks.isNotEmpty && now.difference(_ticks.first) > window) {
      _ticks.removeFirst();
    }
    return fps;
  }

  void reset() => _ticks.clear();
}
