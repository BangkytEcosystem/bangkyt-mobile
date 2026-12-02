part of '_widgets.dart';

/// Camera preview with the detected hands drawn on top. Shows a black
/// placeholder until the camera is ready. Front-camera previews are mirrored,
/// so pass [mirror] to flip the overlay to match.
class HandPreview extends StatelessWidget {
  const HandPreview({
    required this.controller,
    required this.frame,
    required this.selectedSide,
    required this.mirror,
    super.key,
  });

  final CameraController? controller;
  final HandFrame? frame;
  final BodySide selectedSide;
  final bool mirror;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final hands = frame?.hands ?? const <DetectedHand>[];

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: controller == null || !controller.value.isInitialized
          ? const AspectRatio(
              aspectRatio: 3 / 4,
              child: ColoredBox(color: Colors.black),
            )
          : AspectRatio(
              aspectRatio: 1 / controller.value.aspectRatio,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CameraPreview(controller),
                  if (hands.isNotEmpty)
                    CustomPaint(
                      painter: HandPainter(
                        hands: hands,
                        selectedSide: selectedSide,
                        mirror: mirror,
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
