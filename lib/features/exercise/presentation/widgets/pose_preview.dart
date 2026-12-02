part of '_widgets.dart';

/// Camera preview with the skeleton drawn on top. Shows a black placeholder
/// until the camera is ready. Front-camera previews are mirrored, so pass
/// [mirror] to flip the overlay to match.
class PosePreview extends StatelessWidget {
  const PosePreview({
    required this.controller,
    required this.frame,
    required this.mirror,
    super.key,
    this.labels = const {},
    this.overlay,
  });

  final CameraController? controller;
  final PoseFrame? frame;
  final bool mirror;
  final Map<PoseLandmarkType, String> labels;

  /// Drawn over the bottom of the preview (for example a cue banner). It does
  /// not take space from the preview, so showing or hiding it never resizes
  /// the camera view.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final pose = frame?.pose;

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
                if (pose != null)
                  CustomPaint(
                    painter: PosePainter(
                      pose: pose,
                      imageSize: frame!.imageSize,
                      mirror: mirror,
                      labels: labels,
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
