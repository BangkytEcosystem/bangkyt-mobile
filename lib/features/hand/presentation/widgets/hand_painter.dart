part of '_widgets.dart';

/// Maps a landmark normalised to the image (x and y in 0-1) to canvas pixels.
/// The canvas must have the image's aspect ratio. Front-camera previews are
/// mirrored but landmarks are not, so [mirror] flips x.
Offset mapNormalizedToCanvas({
  required double x,
  required double y,
  required Size canvasSize,
  required bool mirror,
}) {
  final nx = mirror ? 1.0 - x : x;
  return Offset(nx * canvasSize.width, y * canvasSize.height);
}

/// Draws every detected hand over the camera preview. The hand on
/// [selectedSide] is drawn in full colour, any other one dimmed.
class HandPainter extends CustomPainter {
  const HandPainter({
    required this.hands,
    required this.selectedSide,
    required this.mirror,
  });

  final List<DetectedHand> hands;
  final BodySide selectedSide;
  final bool mirror;

  /// Pairs of landmark indices joined by a bone, in MediaPipe's numbering.
  static const bones = [
    (0, 1), (1, 2), (2, 3), (3, 4), // thumb
    (0, 5), (5, 6), (6, 7), (7, 8), // index
    (5, 9), (9, 10), (10, 11), (11, 12), // middle
    (9, 13), (13, 14), (14, 15), (15, 16), // ring
    (13, 17), (17, 18), (18, 19), (19, 20), // pinky
    (0, 17), // outer edge of the palm
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final hand in hands) {
      if (hand.imagePoints.length != HandIndex.count) continue;
      final selected = hand.side == selectedSide;
      final alpha = selected ? 1.0 : 0.35;

      final points = [
        for (final p in hand.imagePoints)
          mapNormalizedToCanvas(
            x: p.x,
            y: p.y,
            canvasSize: size,
            mirror: mirror,
          ),
      ];

      final bonePaint = Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round;
      for (final (a, b) in bones) {
        canvas.drawLine(points[a], points[b], bonePaint);
      }

      final dotFill = Paint()
        ..color = BaseColors.secondary.withValues(alpha: alpha);
      final dotBorder = Paint()
        ..color = Colors.white.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      for (final point in points) {
        canvas
          ..drawCircle(point, 6, dotFill)
          ..drawCircle(point, 6, dotBorder);
      }
    }
  }

  @override
  bool shouldRepaint(covariant HandPainter oldDelegate) => true;
}
