enum BodySide { left, right }

/// Temporary in-code exercise config for the pose pipeline. Step 6 replaces
/// it with data-driven JSON definitions (CLAUDE.md section 5).
///
/// The tracked metric is one joint angle from `angle_catalog.dart`, named
/// `<side><joint>`, optionally flipped (`180 - angle`) so it grows as the
/// movement progresses. All thresholds are placeholders, not clinical advice.
class PoseExercise {
  const PoseExercise({
    required this.id,
    required this.nameId,
    required this.joint,
    required this.restBelow,
    required this.activeAbove,
    required this.targetMin,
    required this.targetMax,
    required this.reps,
    this.invert = false,
  });

  final String id;

  /// Indonesian display name.
  final String nameId;

  /// Catalog joint, for example `Shoulder` or `Elbow`.
  final String joint;
  final bool invert;

  /// Rep thresholds on the (possibly flipped) metric.
  final double restBelow;
  final double activeAbove;

  /// Range the peak of a rep should land in.
  final double targetMin;
  final double targetMax;
  final int reps;

  String angleName(BodySide side) => '${side.name}$joint';

  /// Name written to the CSV `metric_name` column. Flipped metrics are
  /// suffixed so they are not mistaken for the raw included angle.
  String metricName(BodySide side) =>
      invert ? '${angleName(side)}_flexion' : angleName(side);

  double metricFrom(double angle) => invert ? 180 - angle : angle;
}

const List<PoseExercise> poseExercises = [
  PoseExercise(
    id: 'shoulder_flexion',
    nameId: 'Angkat Lengan ke Depan',
    joint: 'Shoulder',
    restBelow: 30,
    activeAbove: 60,
    targetMin: 60,
    targetMax: 120,
    reps: 10,
  ),
  PoseExercise(
    id: 'elbow_flexion',
    nameId: 'Tekuk Siku',
    joint: 'Elbow',
    invert: true,
    restBelow: 30,
    activeAbove: 70,
    targetMin: 70,
    targetMax: 140,
    reps: 10,
  ),
];
