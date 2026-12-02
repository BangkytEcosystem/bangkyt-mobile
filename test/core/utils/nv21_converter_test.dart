import 'dart:typed_data';

import 'package:bangkyt/core/utils/nv21_converter.dart';
import 'package:flutter_test/flutter_test.dart';

/// A [width] x [height] NV21 frame where every pixel has the same colour.
Uint8List _flat(
  int width,
  int height, {
  int y = 128,
  int u = 128,
  int v = 128,
}) {
  final bytes = Uint8List(width * height * 3 ~/ 2);
  bytes.fillRange(0, width * height, y);
  for (var i = width * height; i < bytes.length; i += 2) {
    bytes[i] = v; // NV21 stores V first
    bytes[i + 1] = u;
  }
  return bytes;
}

void main() {
  test('neutral chroma gives grey of the same brightness', () {
    final image = nv21ToRgb(_flat(4, 4, y: 90), width: 4, height: 4);

    expect(image.width, 4);
    expect(image.height, 4);
    expect(image.bytes, hasLength(4 * 4 * 3));
    for (var i = 0; i < image.bytes.length; i++) {
      expect(image.bytes[i], inInclusiveRange(89, 91));
    }
  });

  test('converts a saturated red', () {
    // BT.601 full-range red: Y 76, U 85, V 255.
    final image = nv21ToRgb(
      _flat(2, 2, y: 76, u: 85, v: 255),
      width: 2,
      height: 2,
    );

    expect(image.bytes[0], inInclusiveRange(250, 255));
    expect(image.bytes[1], inInclusiveRange(0, 6));
    expect(image.bytes[2], inInclusiveRange(0, 6));
  });

  test('reads V before U, as NV21 stores them', () {
    // Swapping the pair must change the colour: V high is red, U high is blue.
    final high = nv21ToRgb(
      _flat(2, 2, y: 100, u: 128, v: 220),
      width: 2,
      height: 2,
    );
    final low = nv21ToRgb(
      _flat(2, 2, y: 100, u: 220, v: 128),
      width: 2,
      height: 2,
    );

    expect(high.bytes[0], greaterThan(high.bytes[2]));
    expect(low.bytes[2], greaterThan(low.bytes[0]));
  });

  test('step 2 keeps every second pixel of every second row', () {
    const w = 8;
    const h = 4;
    final frame = _flat(w, h);
    for (var row = 0; row < h; row++) {
      for (var col = 0; col < w; col++) {
        frame[row * w + col] = row * 20 + col * 10;
      }
    }

    final image = nv21ToRgb(frame, width: w, height: h, step: 2);

    expect(image.width, 4);
    expect(image.height, 2);
    // Output pixel (ox, oy) is source pixel (2 * ox, 2 * oy); grey, so any
    // channel shows the luma.
    for (var oy = 0; oy < 2; oy++) {
      for (var ox = 0; ox < 4; ox++) {
        final expected = (oy * 2) * 20 + (ox * 2) * 10;
        expect(image.bytes[(oy * 4 + ox) * 3], closeTo(expected, 1));
      }
    }
  });

  test('uses the chroma of the pixel pair that was sampled', () {
    // Left half red, right half blue-ish; step 2 must follow each half.
    const w = 4;
    const h = 2;
    final frame = Uint8List(w * h * 3 ~/ 2)
      ..fillRange(0, w * h, 100)
      // One row of chroma: pair 0 (x 0-1) strong V, pair 1 (x 2-3) strong U.
      ..setAll(w * h, [240, 128, 128, 240]);

    final image = nv21ToRgb(frame, width: w, height: h, step: 2);

    expect(image.width, 2);
    expect(image.bytes[0], greaterThan(image.bytes[2]));
    expect(image.bytes[5], greaterThan(image.bytes[3]));
  });

  test('rejects a buffer that is too short', () {
    expect(
      () => nv21ToRgb(Uint8List(10), width: 4, height: 4),
      throwsArgumentError,
    );
  });

  test('rejects a step below 1', () {
    expect(
      () => nv21ToRgb(_flat(4, 4), width: 4, height: 4, step: 0),
      throwsArgumentError,
    );
  });

  group('rotation', () {
    // Raw 4x2 frame, grey, luma = 10..80 reading left to right, top to bottom:
    //   10 20 30 40
    //   50 60 70 80
    Uint8List raw() {
      final frame = _flat(4, 2);
      frame.setAll(0, [10, 20, 30, 40, 50, 60, 70, 80]);
      return frame;
    }

    List<List<int>> lumaRows(RgbImage image) => [
      for (var y = 0; y < image.height; y++)
        [
          for (var x = 0; x < image.width; x++)
            image.bytes[(y * image.width + x) * 3],
        ],
    ];

    test('0 leaves the frame as it is', () {
      final image = nv21ToRgb(raw(), width: 4, height: 2);

      expect(image.width, 4);
      expect(image.height, 2);
      expect(lumaRows(image), [
        [10, 20, 30, 40],
        [50, 60, 70, 80],
      ]);
    });

    test('90 turns it clockwise', () {
      final image = nv21ToRgb(raw(), width: 4, height: 2, rotation: 90);

      expect(image.width, 2);
      expect(image.height, 4);
      expect(lumaRows(image), [
        [50, 10],
        [60, 20],
        [70, 30],
        [80, 40],
      ]);
    });

    test('180 turns it upside down', () {
      final image = nv21ToRgb(raw(), width: 4, height: 2, rotation: 180);

      expect(lumaRows(image), [
        [80, 70, 60, 50],
        [40, 30, 20, 10],
      ]);
    });

    test('270 turns it clockwise three times (a front camera sensor)', () {
      final image = nv21ToRgb(raw(), width: 4, height: 2, rotation: 270);

      expect(image.width, 2);
      expect(image.height, 4);
      expect(lumaRows(image), [
        [40, 80],
        [30, 70],
        [20, 60],
        [10, 50],
      ]);
    });

    test('colour travels with its pixel', () {
      // Left half of the raw frame red (V high), right half neutral.
      final frame = _flat(4, 2, y: 100);
      frame.setAll(8, [240, 128, 128, 128]);

      final image = nv21ToRgb(frame, width: 4, height: 2, rotation: 90);

      // After a 90 degree turn the raw left half is the top two rows.
      for (var row = 0; row < 4; row++) {
        final r = image.bytes[row * 2 * 3];
        final b = image.bytes[row * 2 * 3 + 2];
        if (row < 2) {
          expect(r, greaterThan(b + 50));
        } else {
          expect((r - b).abs(), lessThan(5));
        }
      }
    });

    test('swaps the sampled size for a quarter turn', () {
      final image = nv21ToRgb(
        _flat(8, 4),
        width: 8,
        height: 4,
        step: 2,
        rotation: 270,
      );

      expect(image.width, 2);
      expect(image.height, 4);
      expect(image.bytes, hasLength(2 * 4 * 3));
    });

    test('rejects a rotation that is not a multiple of 90', () {
      expect(
        () => nv21ToRgb(_flat(4, 4), width: 4, height: 4, rotation: 45),
        throwsArgumentError,
      );
    });
  });
}
