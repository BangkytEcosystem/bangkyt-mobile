import 'dart:math';

/// One landmark of a hand in 3D. The unit does not matter (metres for MediaPipe
/// world landmarks): every metric below is an angle or a ratio.
class HandPoint {
  const HandPoint(this.x, this.y, [this.z = 0]);

  final double x;
  final double y;
  final double z;

  double distanceTo(HandPoint other) {
    final dx = x - other.x;
    final dy = y - other.y;
    final dz = z - other.z;
    return sqrt(dx * dx + dy * dy + dz * dz);
  }
}

/// The 21 MediaPipe hand landmarks, in the model's order.
/// See https://ai.google.dev/edge/mediapipe/solutions/vision/hand_landmarker
abstract final class HandIndex {
  static const int count = 21;

  static const int wrist = 0;
  static const int thumbTip = 4;
  static const int middleMcp = 9;
}

/// The four fingers other than the thumb, with their joint landmarks.
/// (`index` would clash with the enum's own `index` getter.)
enum Finger {
  indexFinger(mcp: 5, pip: 6, dip: 7, tip: 8),
  middleFinger(mcp: 9, pip: 10, dip: 11, tip: 12),
  ringFinger(mcp: 13, pip: 14, dip: 15, tip: 16),
  pinkyFinger(mcp: 17, pip: 18, dip: 19, tip: 20);

  const Finger({
    required this.mcp,
    required this.pip,
    required this.dip,
    required this.tip,
  });

  final int mcp;
  final int pip;
  final int dip;
  final int tip;
}
