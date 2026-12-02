import 'package:bangkyt/features/exercise/domain/pose_exercise.dart';
import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';

/// One hand found in a frame, already stripped of the plugin's types.
class DetectedHand {
  const DetectedHand({
    required this.worldPoints,
    required this.imagePoints,
    required this.side,
    required this.score,
    this.rawLabel,
  });

  /// 3D landmarks in metres, used for every angle and distance.
  final List<HandPoint> worldPoints;

  /// Landmarks normalised to the upright image (x and y in 0-1), used only to
  /// draw the overlay.
  final List<HandPoint> imagePoints;

  /// The person's hand after the mirroring correction; null if the model's
  /// label was missing or unknown.
  final BodySide? side;

  /// The model's own handedness confidence, 0-1.
  final double score;

  /// The model's label as received, kept for the on-screen diagnostic.
  final String? rawLabel;
}

/// Turns MediaPipe's handedness label into the person's own hand.
///
/// MediaPipe assumes a mirrored, selfie-style image. Raw camera frames are not
/// mirrored (the front camera preview is mirrored only on screen), so with
/// `inputMirrored: false` the label is the opposite of the person's real hand.
/// This is what the docs say; confirm it with a known hand on a device.
BodySide? sideFromModelLabel(String? label, {required bool inputMirrored}) {
  final BodySide labelled;
  switch (label?.toLowerCase()) {
    case 'left':
      labelled = BodySide.left;
    case 'right':
      labelled = BodySide.right;
    default:
      return null;
  }
  if (inputMirrored) return labelled;
  return labelled == BodySide.left ? BodySide.right : BodySide.left;
}
