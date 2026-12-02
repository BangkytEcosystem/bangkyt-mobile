import 'dart:math';

import 'package:bangkyt/features/hand/domain/hand_landmarks.dart';

/// Joint bend of one finger, in degrees. 0 is straight; a fist is roughly
/// 80-90 at the knuckle (MCP) and 90-100 at the middle joint (PIP).
typedef FingerBend = ({double mcp, double pip, double dip});

const FingerBend straightFinger = (mcp: 0, pip: 0, dip: 0);
const FingerBend curledFinger = (mcp: 85, pip: 95, dip: 60);

/// A synthetic hand in 3D (metres, y along the fingers, z towards the camera).
///
/// Fingers curl towards +z, the way they do when a palm faces the camera and
/// the fingers close, which is exactly the movement a 2D view under-reads.
/// Segment lengths and spacing are rough, human-like numbers; the tests only
/// depend on the geometry being consistent.
List<HandPoint> buildHand({
  FingerBend bend = straightFinger,
  Map<Finger, FingerBend> perFinger = const {},
  double scale = 1,
  HandPoint? thumbTip,
}) {
  const palmLength = 0.09;
  const xOffsets = {
    Finger.indexFinger: 0.03,
    Finger.middleFinger: 0.01,
    Finger.ringFinger: -0.01,
    Finger.pinkyFinger: -0.03,
  };
  const segments = [0.04, 0.025, 0.02];

  final points = List<HandPoint>.filled(HandIndex.count, const HandPoint(0, 0));

  HandPoint s(double x, double y, [double z = 0]) =>
      HandPoint(x * scale, y * scale, z * scale);

  points[HandIndex.wrist] = s(0, 0);
  // Thumb, held against the side of the palm.
  points[1] = s(0.03, 0.02);
  points[2] = s(0.05, 0.04);
  points[3] = s(0.065, 0.06);
  points[HandIndex.thumbTip] = thumbTip ?? s(0.075, 0.08);

  for (final finger in Finger.values) {
    final b = perFinger[finger] ?? bend;
    final x = xOffsets[finger]!;
    final mcp = s(x, palmLength);
    final angles = [b.mcp, b.mcp + b.pip, b.mcp + b.pip + b.dip];

    // A straight finger continues the wrist-to-knuckle line, as in a real
    // hand; curling rotates it towards +z.
    final length = sqrt(mcp.x * mcp.x + mcp.y * mcp.y);
    final ux = mcp.x / length;
    final uy = mcp.y / length;

    var current = mcp;
    final joints = <HandPoint>[mcp];
    for (var i = 0; i < 3; i++) {
      final phi = angles[i] * pi / 180;
      current = HandPoint(
        current.x + segments[i] * scale * ux * cos(phi),
        current.y + segments[i] * scale * uy * cos(phi),
        current.z + segments[i] * scale * sin(phi),
      );
      joints.add(current);
    }

    points[finger.mcp] = joints[0];
    points[finger.pip] = joints[1];
    points[finger.dip] = joints[2];
    points[finger.tip] = joints[3];
  }
  return points;
}

List<HandPoint> openHand({double scale = 1}) => buildHand(scale: scale);

List<HandPoint> fist({double scale = 1}) =>
    buildHand(bend: curledFinger, scale: scale);
