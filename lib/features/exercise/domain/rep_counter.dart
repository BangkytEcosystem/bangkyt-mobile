enum RepPhase { unknown, rest, active }

/// Counts reps of any scalar movement metric using two thresholds.
///
/// A rep is one trip from rest (`<= restBelow`) up to active
/// (`>= activeAbove`) and back to rest. The gap between the thresholds is
/// a neutral band, so jitter near either line cannot flip the phase and
/// double count. The counter stays `unknown` until rest has been seen, so a
/// patient who starts with the arm already raised is not credited a rep.
///
/// Metrics that shrink during the movement (such as an elbow bend) should be
/// flipped by the caller first, for example `180 - angle`.
class RepCounter {
  RepCounter({required this.restBelow, required this.activeAbove})
    : assert(restBelow < activeAbove, 'thresholds need a gap between them');

  final double restBelow;
  final double activeAbove;

  RepPhase _phase = RepPhase.unknown;
  int _repCount = 0;
  double _currentPeak = 0;
  final List<double> _peaks = [];

  RepPhase get phase => _phase;
  int get repCount => _repCount;

  /// Highest metric value reached in each completed rep.
  List<double> get peaks => List.unmodifiable(_peaks);

  /// Feeds one frame. A null [value] (landmark missing) is ignored.
  /// Returns the rep's peak on the frame that completes a rep, else null.
  double? update(double? value) {
    if (value == null) return null;

    if (value <= restBelow) {
      final completedPeak = _phase == RepPhase.active ? _currentPeak : null;
      _phase = RepPhase.rest;
      if (completedPeak != null) {
        _repCount++;
        _peaks.add(completedPeak);
      }
      return completedPeak;
    }

    if (_phase == RepPhase.rest && value >= activeAbove) {
      _phase = RepPhase.active;
      _currentPeak = value;
    } else if (_phase == RepPhase.active && value > _currentPeak) {
      _currentPeak = value;
    }
    return null;
  }

  void reset() {
    _phase = RepPhase.unknown;
    _repCount = 0;
    _currentPeak = 0;
    _peaks.clear();
  }
}
