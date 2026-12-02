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
    this.overlay,
  });

  final CameraController? controller;
  final HandFrame? frame;
  final BodySide selectedSide;
  final bool mirror;

  /// Drawn over the bottom of the preview (for example a cue banner). It does
  /// not take space from the preview, so showing or hiding it never resizes
  /// the camera view.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final hands = frame?.hands ?? const <DetectedHand>[];

    final picture = controller == null || !controller.value.isInitialized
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
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          picture,
          if (overlay != null)
            Positioned(left: 12, right: 12, bottom: 12, child: overlay!),
        ],
      ),
    );
  }
}
