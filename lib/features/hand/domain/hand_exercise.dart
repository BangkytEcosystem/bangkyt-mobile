/// What a hand exercise measures.
enum HandMetric {
  /// Mean finger flexion in degrees, 0 open to about 90 fist.
  openClose('openCloseScore', labelId: 'Tekukan jari', unit: '°'),

  /// How close the thumb tip is to its nearest fingertip, 0-100 (100 touching).
  thumbCloseness('thumbCloseness', labelId: 'Kedekatan ibu jari', unit: '%');

  const HandMetric(this.csvName, {required this.labelId, required this.unit});

  /// Name written to the CSV `metric_name` column.
  final String csvName;

  /// Indonesian label and unit shown next to the live value.
  final String labelId;
  final String unit;
}

/// Temporary in-code config for the hand pipeline. Step 6 replaces it with
/// data-driven JSON definitions (CLAUDE.md section 5). All thresholds are
/// placeholders, not clinical advice.
class HandExercise {
  const HandExercise({
    required this.id,
    required this.nameId,
    required this.metric,
    required this.restBelow,
    required this.activeAbove,
    required this.targetMin,
    required this.targetMax,
    required this.reps,
  });

  final String id;

  /// Indonesian display name.
  final String nameId;
  final HandMetric metric;

  /// Rep thresholds on the metric.
  final double restBelow;
  final double activeAbove;

  /// Range the peak of a rep should land in.
  final double targetMin;
  final double targetMax;
  final int reps;
}

const List<HandExercise> handExercises = [
  HandExercise(
    id: 'hand_open_close',
    nameId: 'Buka Tutup Tangan',
    metric: HandMetric.openClose,
    restBelow: 20,
    activeAbove: 55,
    targetMin: 55,
    targetMax: 110,
    reps: 10,
  ),
  HandExercise(
    id: 'thumb_opposition',
    nameId: 'Sentuh Jari dengan Ibu Jari',
    metric: HandMetric.thumbCloseness,
    restBelow: 40,
    activeAbove: 75,
    targetMin: 75,
    targetMax: 100,
    reps: 10,
  ),
];
