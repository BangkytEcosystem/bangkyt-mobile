part of '_widgets.dart';

/// Maps a landmark from image pixels to canvas pixels. The canvas must have
/// the same aspect ratio as [imageSize]. Front-camera previews are mirrored
/// but landmarks are not, so [mirror] flips x.
Offset mapLandmarkToCanvas({
  required double x,
  required double y,
  required Size imageSize,
  required Size canvasSize,
  required bool mirror,
}) {
  var nx = x / imageSize.width;
  final ny = y / imageSize.height;
  if (mirror) nx = 1.0 - nx;
  return Offset(nx * canvasSize.width, ny * canvasSize.height);
}

/// Draws the skeleton over the camera preview. Landmarks below
/// [minLikelihood] are hidden. [labels] adds a short text (for example an
/// angle) next to the given landmark.
class PosePainter extends CustomPainter {
  const PosePainter({
    required this.pose,
    required this.imageSize,
    required this.mirror,
    this.labels = const {},
    this.minLikelihood = defaultMinLikelihood,
  });

  final Pose pose;
  final Size imageSize;
  final bool mirror;
  final Map<PoseLandmarkType, String> labels;
  final double minLikelihood;

  static const _bones = [
    (PoseLandmarkType.leftEar, PoseLandmarkType.nose),
    (PoseLandmarkType.rightEar, PoseLandmarkType.nose),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftHip, PoseLandmarkType.rightHip),
    (PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow),
    (PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist),
    (PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow),
    (PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist),
    (PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee),
    (PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle),
    (PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee),
    (PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final points = <PoseLandmarkType, Offset>{};
    for (final entry in pose.landmarks.entries) {
      if (entry.value.likelihood < minLikelihood) continue;
      points[entry.key] = mapLandmarkToCanvas(
        x: entry.value.x,
        y: entry.value.y,
        imageSize: imageSize,
        canvasSize: size,
        mirror: mirror,
      );
    }

    final bonePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final (a, b) in _bones) {
      final pa = points[a];
      final pb = points[b];
      if (pa != null && pb != null) canvas.drawLine(pa, pb, bonePaint);
    }

    final dotFill = Paint()..color = BaseColors.secondary;
    final dotBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final point in points.values) {
      canvas
        ..drawCircle(point, 7, dotFill)
        ..drawCircle(point, 7, dotBorder);
    }

    for (final entry in labels.entries) {
      final anchor = points[entry.key];
      if (anchor != null) _drawLabel(canvas, entry.value, anchor);
    }
  }

  void _drawLabel(Canvas canvas, String text, Offset anchor) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          backgroundColor: Colors.black54,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(anchor.dx + 12, anchor.dy - 12));
  }

  @override
  bool shouldRepaint(covariant PosePainter oldDelegate) => true;
}
