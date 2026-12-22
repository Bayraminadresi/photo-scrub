import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_scrub/image/face_net.dart';

const w = 320, h = 256;

/// A simple drawn face (no real person), the same one that was given to OpenCV.
Uint8List drawnFace() {
  final px = Uint8List(w * h * 4);
  void ellipse(int cx, int cy, int rx, int ry, List<int> color) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = x - cx, dy = y - cy;
        if (dx * dx * ry * ry + dy * dy * rx * rx > rx * rx * ry * ry) continue;
        px.setAll((y * w + x) * 4, [...color, 255]);
      }
    }
  }

  ellipse(160, 128, 1000, 1000, [70, 110, 150]);
  ellipse(160, 115, 62, 76, [60, 40, 30]);
  ellipse(160, 130, 50, 66, [224, 172, 140]);
  for (final x in [140, 180]) {
    ellipse(x, 120, 9, 5, [250, 250, 250]);
    ellipse(x, 120, 4, 4, [40, 30, 20]);
    ellipse(x, 108, 11, 2, [70, 45, 35]);
  }
  ellipse(160, 142, 6, 9, [200, 145, 115]);
  ellipse(160, 164, 17, 5, [170, 70, 70]);
  return px;
}

void main() {
  final model = ByteData.sublistView(File('assets/face/yunet.bin').readAsBytesSync());

  test('gives the same box and score as OpenCV with the original model', () {
    final (box, score) = FaceNet.parse(model).detect(drawnFace(), w, h).single;
    expect(box.left, closeTo(112.16, 0.01));
    expect(box.top, closeTo(76.512, 0.01));
    expect(box.width, closeTo(98.025, 0.01));
    expect(box.height, closeTo(119.972, 0.01));
    expect(score, closeTo(0.88468, 0.0001));
  });

  test('a large photo gives one area around the whole head', () async {
    const k = 5;
    final small = drawnFace(), big = Uint8List(w * k * h * k * 4);
    for (var y = 0; y < h * k; y++) {
      for (var x = 0; x < w * k; x++) {
        final from = (y ~/ k * w + x ~/ k) * 4;
        big.setRange((y * w * k + x) * 4, (y * w * k + x) * 4 + 4, small, from);
      }
    }
    final face = (await findFaces(model, big, w * k, h * k)).single;
    expect(face.contains(const Offset(112 / w, 90 / h)), isTrue);
    expect(face.contains(const Offset(208 / w, 190 / h)), isTrue);
    expect(face.width, lessThan(0.5));
  });

  test('an empty or tiny photo has no faces', () async {
    expect(await findFaces(model, Uint8List(w * h * 4), w, h), isEmpty);
    expect(await findFaces(model, Uint8List(4), 1, 1), isEmpty);
  });

  test('a broken model file is refused', () {
    expect(() => FaceNet.parse(ByteData(100)), throwsFormatException);
    expect(() => FaceNet.parse(ByteData.sublistView(model, 0, 4000)), throwsFormatException);
  });

  test('of overlapping boxes only the best is kept', () {
    final kept = bestBoxes([
      (const Rect.fromLTWH(1, 0, 10, 10), 0.7),
      (const Rect.fromLTWH(0, 0, 10, 10), 0.9),
      (const Rect.fromLTWH(9, 0, 10, 10), 0.8),
    ]);
    expect(kept.map((k) => k.$2), [0.9, 0.8]);
  });
}
