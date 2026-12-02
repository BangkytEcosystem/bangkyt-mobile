import 'dart:typed_data';

/// Packed RGB pixels, three bytes each, row after row with no padding.
class RgbImage {
  const RgbImage({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Converts an NV21 frame (full-size Y plane, then interleaved V/U at half
/// resolution) to RGB, keeping every [step]-th pixel of every [step]-th row
/// and turning the picture clockwise by [rotation] degrees (0, 90, 180 or 270).
///
/// MediaPipe takes RGB, not YUV. The conversion runs in Dart for every frame
/// that is analysed, so it samples instead of resizing: hand landmarks need
/// far fewer pixels than the camera delivers, and a [step] of 2 does a quarter
/// of the work. [width] and [height] are the camera's, and rows are packed
/// (the camera plugin reports a row stride equal to the width for NV21).
///
/// Rotating here, while each pixel is read anyway, means the model gets an
/// upright picture and its landmarks are normalised to that picture. Asking
/// the model to rotate instead leaves it unclear which orientation the
/// landmarks refer to. A camera that must be turned clockwise by its sensor
/// orientation to be upright passes that angle as [rotation].
RgbImage nv21ToRgb(
  Uint8List nv21, {
  required int width,
  required int height,
  int step = 1,
  int rotation = 0,
}) {
  if (step < 1) throw ArgumentError.value(step, 'step', 'must be at least 1');
  if (rotation % 90 != 0) {
    throw ArgumentError.value(rotation, 'rotation', 'must be a multiple of 90');
  }
  final expected = width * height * 3 ~/ 2;
  if (nv21.length < expected) {
    throw ArgumentError(
      'NV21 buffer has ${nv21.length} bytes, $width x $height needs $expected',
    );
  }

  // Size of the sampled frame before rotating, and after.
  final sampledWidth = width ~/ step;
  final sampledHeight = height ~/ step;
  final turns = (rotation ~/ 90) % 4;
  final swap = turns.isOdd;
  final outWidth = swap ? sampledHeight : sampledWidth;
  final outHeight = swap ? sampledWidth : sampledHeight;

  final rgb = Uint8List(outWidth * outHeight * 3);
  final chromaStart = width * height;

  var o = 0;
  for (var oy = 0; oy < outHeight; oy++) {
    for (var ox = 0; ox < outWidth; ox++) {
      // Where this upright pixel came from in the sampled raw frame.
      final int sx;
      final int sy;
      switch (turns) {
        case 1: // clockwise 90
          sx = oy;
          sy = sampledHeight - 1 - ox;
        case 2:
          sx = sampledWidth - 1 - ox;
          sy = sampledHeight - 1 - oy;
        case 3: // clockwise 270
          sx = sampledWidth - 1 - oy;
          sy = ox;
        default:
          sx = ox;
          sy = oy;
      }
      final x = sx * step;
      final y = sy * step;

      final luma = nv21[y * width + x];
      final pair = chromaStart + (y >> 1) * width + (x & ~1);
      final v = nv21[pair] - 128;
      final u = nv21[pair + 1] - 128;

      // BT.601 full range, fixed point (x / 256).
      final r = luma + ((359 * v) >> 8);
      final g = luma - ((88 * u + 183 * v) >> 8);
      final b = luma + ((454 * u) >> 8);

      rgb[o++] = r < 0 ? 0 : (r > 255 ? 255 : r);
      rgb[o++] = g < 0 ? 0 : (g > 255 ? 255 : g);
      rgb[o++] = b < 0 ? 0 : (b > 255 ? 255 : b);
    }
  }
  return RgbImage(bytes: rgb, width: outWidth, height: outHeight);
}
