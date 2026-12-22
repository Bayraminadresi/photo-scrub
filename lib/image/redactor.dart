import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/redaction.dart';

/// Applies [regions] to an RGBA pixel buffer in place. Pure Dart, so it is easy
/// to test and behaves the same for the preview and the saved file.
///
/// The block size depends on the region's size (not on the image resolution),
/// so a small preview and the full-size output look the same.
void applyRegions(Uint8List rgba, int width, int height, List<Region> regions) {
  for (final r in regions) {
    final (l, t, rt, b) = r.toPixels(width, height);
    if (rt - l < 1 || b - t < 1) continue;
    switch (r.style) {
      case RedactStyle.box:
        fillRect(rgba, width, l, t, rt, b, 0, 0, 0);
      case RedactStyle.pixelate:
        pixelate(rgba, width, l, t, rt, b, blockSizeFor(rt - l, b - t, 10));
      case RedactStyle.blur:
        // Few enough blocks that eyes, nose and mouth melt together: a face
        // must not be recognizable, not even when the photo is made small.
        final block = blockSizeFor(rt - l, b - t, blurBlocks);
        pixelate(rgba, width, l, t, rt, b, block);
        boxBlur(rgba, width, l, t, rt, b, math.max(1, block));
    }
  }
}

/// Blocks across the longer side of a blurred area.
const int blurBlocks = 6;

/// Runs [applyRegions] on a copy of [rgba] in a background isolate.
/// Top-level on purpose: the closure must not capture widget state (not sendable).
Future<Uint8List> redactCopy(Uint8List rgba, int width, int height, List<Region> regions) =>
    Isolate.run(() {
      final copy = Uint8List.fromList(rgba);
      applyRegions(copy, width, height, regions);
      return copy;
    });

/// About [blocks] blocks across the longer side of the region, at least 2 px.
int blockSizeFor(int w, int h, int blocks) => math.max(2, (math.max(w, h) / blocks).ceil());

void fillRect(Uint8List rgba, int width, int l, int t, int r, int b, int red, int green, int blue) {
  for (var y = t; y < b; y++) {
    var i = (y * width + l) * 4;
    for (var x = l; x < r; x++) {
      rgba[i] = red;
      rgba[i + 1] = green;
      rgba[i + 2] = blue;
      rgba[i + 3] = 255;
      i += 4;
    }
  }
}

/// Replaces every [block]×[block] cell with its average color.
void pixelate(Uint8List rgba, int width, int l, int t, int r, int b, int block) {
  for (var by = t; by < b; by += block) {
    final ey = math.min(by + block, b);
    for (var bx = l; bx < r; bx += block) {
      final ex = math.min(bx + block, r);
      var sr = 0, sg = 0, sb = 0, n = 0;
      for (var y = by; y < ey; y++) {
        var i = (y * width + bx) * 4;
        for (var x = bx; x < ex; x++) {
          sr += rgba[i];
          sg += rgba[i + 1];
          sb += rgba[i + 2];
          n++;
          i += 4;
        }
      }
      fillRect(rgba, width, bx, by, ex, ey, sr ~/ n, sg ~/ n, sb ~/ n);
    }
  }
}

/// Three passes of a separable box blur (close to a Gaussian), limited to the region.
void boxBlur(Uint8List rgba, int width, int l, int t, int r, int b, int radius) {
  final w = r - l, h = b - t;
  final buf = Float64List(math.max(w, h) * 3);
  for (var pass = 0; pass < 3; pass++) {
    for (var y = t; y < b; y++) {
      _blurLine(rgba, (y * width + l) * 4, 4, w, radius, buf);
    }
    for (var x = l; x < r; x++) {
      _blurLine(rgba, (t * width + x) * 4, width * 4, h, radius, buf);
    }
  }
}

/// Sliding-window average along one row or column ([stride] bytes between pixels).
void _blurLine(Uint8List rgba, int start, int stride, int n, int radius, Float64List buf) {
  if (n < 2) return;
  for (var i = 0; i < n; i++) {
    final p = start + i * stride;
    buf[i * 3] = rgba[p].toDouble();
    buf[i * 3 + 1] = rgba[p + 1].toDouble();
    buf[i * 3 + 2] = rgba[p + 2].toDouble();
  }
  double at(int i, int c) => buf[i.clamp(0, n - 1) * 3 + c];
  final size = radius * 2 + 1;
  for (var c = 0; c < 3; c++) {
    var sum = 0.0;
    for (var k = -radius; k <= radius; k++) {
      sum += at(k, c);
    }
    for (var i = 0; i < n; i++) {
      rgba[start + i * stride + c] = (sum / size).round().clamp(0, 255);
      sum += at(i + radius + 1, c) - at(i - radius, c);
    }
  }
}
