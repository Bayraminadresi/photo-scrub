import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_scrub/image/redactor.dart';
import 'package:photo_scrub/models/redaction.dart';

/// A [w]×[h] image where every pixel has a different color (a gradient with noise).
Uint8List gradient(int w, int h) {
  final px = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      px[i] = (x * 7 + y * 3) % 256;
      px[i + 1] = (x * 13 + y * 17) % 256;
      px[i + 2] = (x * y) % 256;
      px[i + 3] = 255;
    }
  }
  return px;
}

List<int> pixel(Uint8List px, int w, int x, int y) {
  final i = (y * w + x) * 4;
  return [px[i], px[i + 1], px[i + 2], px[i + 3]];
}

void main() {
  const w = 100, h = 80;

  test('black box makes the region solid black and leaves the rest alone', () {
    final px = gradient(w, h);
    final before = Uint8List.fromList(px);
    applyRegions(px, w, h, [Region(Rect.fromLTRB(0.2, 0.25, 0.5, 0.5), RedactStyle.box)]);
    // Region in pixels: x 20..50, y 20..40.
    for (var y = 20; y < 40; y++) {
      for (var x = 20; x < 50; x++) {
        expect(pixel(px, w, x, y), [0, 0, 0, 255]);
      }
    }
    expect(pixel(px, w, 10, 10), pixel(before, w, 10, 10));
    expect(pixel(px, w, 60, 50), pixel(before, w, 60, 50));
    expect(pixel(px, w, 50, 40), pixel(before, w, 50, 40)); // right/bottom edges are exclusive
  });

  test('pixelate turns each block into one color', () {
    final px = gradient(w, h);
    final region = Region(Rect.fromLTRB(0, 0, 0.6, 0.75), RedactStyle.pixelate); // 60×60
    applyRegions(px, w, h, [region]);
    final block = blockSizeFor(60, 60, 10); // 6
    expect(block, 6);
    for (var by = 0; by < 60; by += block) {
      for (var bx = 0; bx < 60; bx += block) {
        final first = pixel(px, w, bx, by);
        for (var y = by; y < by + block; y++) {
          for (var x = bx; x < bx + block; x++) {
            expect(pixel(px, w, x, y), first);
          }
        }
      }
    }
  });

  test('blur removes detail: neighbors inside the region become close', () {
    final px = gradient(w, h);
    applyRegions(px, w, h, [Region(Rect.fromLTRB(0, 0, 1, 1), RedactStyle.blur)]);
    var maxJump = 0;
    for (var y = 0; y < h; y++) {
      for (var x = 1; x < w; x++) {
        final a = pixel(px, w, x - 1, y), b = pixel(px, w, x, y);
        for (var c = 0; c < 3; c++) {
          final d = (a[c] - b[c]).abs();
          if (d > maxJump) maxJump = d;
        }
      }
    }
    // The raw gradient jumps by up to 255 between neighbors (wrap-around noise).
    expect(maxJump, lessThan(40));
  });

  test('blur gives the same look at preview size and full size', () {
    // Average color of the region should match between a small and a large copy.
    double avg(int size) {
      final px = Uint8List(size * size * 4);
      for (var y = 0; y < size; y++) {
        for (var x = 0; x < size; x++) {
          final i = (y * size + x) * 4;
          px[i] = x < size / 2 ? 0 : 255;
          px[i + 3] = 255;
        }
      }
      applyRegions(px, size, size, [Region(Rect.fromLTRB(0.25, 0.25, 0.75, 0.75), RedactStyle.blur)]);
      return pixel(px, size, (size * 0.3).round(), size ~/ 2)[0].toDouble();
    }

    expect((avg(100) - avg(400)).abs(), lessThan(40));
  });

  test('blur leaves no trace of eyes and mouth in a face-sized area', () {
    for (final size in [60, 600]) {
      final px = Uint8List(size * size * 4)..fillRange(0, size * size * 4, 255);
      void dark(double l, double t, double r, double b) => fillRect(
        px, size, (l * size).round(), (t * size).round(), (r * size).round(), (b * size).round(), 0, 0, 0);
      dark(0.27, 0.38, 0.41, 0.46);
      dark(0.59, 0.38, 0.73, 0.46);
      dark(0.36, 0.70, 0.64, 0.76);
      applyRegions(px, size, size, [Region(Rect.fromLTRB(0, 0, 1, 1), RedactStyle.blur)]);
      int at(double x, double y) => pixel(px, size, (x * size).round(), (y * size).round())[0];
      // Eyes against the bridge of the nose, mouth against the chin: was up to 255.
      expect((at(0.34, 0.42) - at(0.5, 0.42)).abs(), lessThan(12), reason: 'eyes at $size');
      expect((at(0.5, 0.73) - at(0.5, 0.6)).abs(), lessThan(12), reason: 'mouth at $size');
    }
  });

  test('empty or out-of-range regions do nothing and do not crash', () {
    final px = gradient(w, h);
    final before = Uint8List.fromList(px);
    applyRegions(px, w, h, [
      Region(Rect.fromLTRB(0.5, 0.5, 0.5, 0.5), RedactStyle.box),
      Region(Rect.fromLTRB(1.2, 1.2, 1.5, 1.5), RedactStyle.blur),
    ]);
    expect(px, before);
  });
}
