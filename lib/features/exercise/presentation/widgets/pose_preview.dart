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
  });

  final CameraController? controller;
  final PoseFrame? frame;
  final bool mirror;
  final Map<PoseLandmarkType, String> labels;

  @override
  Widget build(BuildContext context) {
    final controller = this.controller;
    final pose = frame?.pose;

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
            ),
    );
  }
}
