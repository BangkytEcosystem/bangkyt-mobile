import 'dart:math';

import 'package:bangkyt/core/utils/angle_catalog.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';

class Point2D {
  const Point2D(this.x, this.y);

  final double x;
  final double y;
}

/// Inner angle in degrees (0-180) at [mid] between [first] and [last].
/// Same formula as ML Kit's "Classifying poses" reference.
double calculateAngle(Point2D first, Point2D mid, Point2D last) {
  var result =
      (atan2(last.y - mid.y, last.x - mid.x) -
          atan2(first.y - mid.y, first.x - mid.x)) *
      180 /
      pi;
  result = result.abs();
  if (result > 180) result = 360.0 - result;
  return result;
}

/// Default confidence below which a landmark is ignored. ML Kit reports a
/// likelihood per landmark; 0.5 drops guesses on occluded or off-frame joints.
const double defaultMinLikelihood = 0.5;

/// Computes every angle in [angleCatalog] for this frame. An entry is null
/// when one of its three landmarks is missing or below [minLikelihood].
Map<String, double?> computeAllCatalogAngles(
  Map<PoseLandmarkType, PoseLandmark> landmarks, {
  double minLikelihood = defaultMinLikelihood,
}) {
  PoseLandmark? usable(PoseLandmarkType type) {
    final landmark = landmarks[type];
    if (landmark == null || landmark.likelihood < minLikelihood) return null;
    return landmark;
  }

  return angleCatalog.map((name, definition) {
    final start = usable(definition.start);
    final mid = usable(definition.mid);
    final end = usable(definition.end);

    if (start == null || mid == null || end == null) {
      return MapEntry(name, null);
    }

    return MapEntry(
      name,
      calculateAngle(
        Point2D(start.x, start.y),
        Point2D(mid.x, mid.y),
        Point2D(end.x, end.y),
      ),
    );
  });
}
