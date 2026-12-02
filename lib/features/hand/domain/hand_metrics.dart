import 'dart:math';

import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';

/// Angle in degrees at [b] between the rays to [a] and [c], in 3D. Null when
/// either ray has no length (two landmarks on the same spot).
///
/// 3D matters here: with the palm towards the camera the fingers curl along
/// the viewing axis, which a 2D projection barely registers.
double? jointAngle(HandPoint a, HandPoint b, HandPoint c) {
  final abx = a.x - b.x;
  final aby = a.y - b.y;
  final abz = a.z - b.z;
  final cbx = c.x - b.x;
  final cby = c.y - b.y;
  final cbz = c.z - b.z;

  final lengthAb = sqrt(abx * abx + aby * aby + abz * abz);
  final lengthCb = sqrt(cbx * cbx + cby * cby + cbz * cbz);
  if (lengthAb == 0 || lengthCb == 0) return null;

  final cosine = (abx * cbx + aby * cby + abz * cbz) / (lengthAb * lengthCb);
  return acos(cosine.clamp(-1.0, 1.0)) * 180 / pi;
}

bool _complete(List<HandPoint> hand) => hand.length == HandIndex.count;

/// How far one finger is bent, in degrees: 0 straight, about 90 curled.
///
/// The mean of the knuckle (MCP) bend and the middle-joint (PIP) bend, each
/// measured as 180 minus the angle of its three-landmark chain. The tip joint
/// (DIP) is left out because it follows the PIP and is the noisiest landmark.
double? fingerFlexion(List<HandPoint> hand, Finger finger) {
  if (!_complete(hand)) return null;

  final mcpAngle = jointAngle(
    hand[HandIndex.wrist],
    hand[finger.mcp],
    hand[finger.pip],
  );
  final pipAngle = jointAngle(
    hand[finger.mcp],
    hand[finger.pip],
    hand[finger.dip],
  );
  if (mcpAngle == null || pipAngle == null) return null;

  return ((180 - mcpAngle) + (180 - pipAngle)) / 2;
}

/// Open-close score in degrees: the mean flexion of the four fingers, so it
/// rises as the hand closes. Null if any finger cannot be measured.
double? openCloseScore(List<HandPoint> hand) {
  var total = 0.0;
  for (final finger in Finger.values) {
    final flexion = fingerFlexion(hand, finger);
    if (flexion == null) return null;
    total += flexion;
  }
  return total / Finger.values.length;
}

/// Wrist to middle-finger knuckle distance, the yardstick for thumb
/// opposition. Null for an incomplete or collapsed hand.
double? palmSize(List<HandPoint> hand) {
  if (!_complete(hand)) return null;
  final size = hand[HandIndex.wrist].distanceTo(hand[HandIndex.middleMcp]);
  return size > 0 ? size : null;
}

/// Distance from the thumb tip to each fingertip, in palm sizes.
class ThumbOpposition {
  const ThumbOpposition({
    required this.distances,
    required this.closest,
    required this.closestDistance,
  });

  final Map<Finger, double> distances;

  /// The fingertip nearest the thumb tip, and how near (in palm sizes).
  final Finger closest;
  final double closestDistance;
}

/// Null for an incomplete hand.
ThumbOpposition? thumbOpposition(List<HandPoint> hand) {
  final palm = palmSize(hand);
  if (palm == null) return null;

  final thumb = hand[HandIndex.thumbTip];
  final distances = {
    for (final finger in Finger.values)
      finger: thumb.distanceTo(hand[finger.tip]) / palm,
  };
  final closest = distances.entries.reduce(
    (a, b) => a.value <= b.value ? a : b,
  );
  return ThumbOpposition(
    distances: distances,
    closest: closest.key,
    closestDistance: closest.value,
  );
}
