import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

/// Finds faces from the front and from the side with the YuNet model (MIT license,
/// see assets/face/LICENSE.txt). Pure Dart: no library, no network, nothing is stored.
/// It only says where a face is, never whose face it is.
///
/// The weights in assets/face/yunet.bin are plain numbers, written by tool/convert_yunet.py.
class FaceNet {
  FaceNet._(this._first, this._units);

  static const int _magic = 0x31544e59; // "YNT1"

  final _Conv _first;
  final List<_Unit> _units;

  factory FaceNet.parse(ByteData data) {
    if (data.lengthInBytes < 4 || data.getUint32(0, Endian.little) != _magic) {
      throw const FormatException('not a face model');
    }
    final r = _Reader(data);
    final first = _Conv(3, 16, r);
    final units = [for (final (i, o) in _shape) _Unit(i, o, r)];
    if (!r.atEnd) throw const FormatException('unexpected face model size');
    return FaceNet._(first, units);
  }

  /// Channels in and out of every separable unit, in the order of the weights file.
  static const List<(int, int)> _shape = [
    (16, 16), // model0
    (16, 16), (16, 32), // model1
    (32, 32), (32, 64), // model2
    (64, 64), (64, 64), // model3
    (64, 64), (64, 64), // model4
    (64, 64), (64, 64), // model5
    (64, 64), (64, 64), (64, 64), // neck for strides 32, 16, 8
    (64, 1), (64, 1), (64, 1), // class score for strides 8, 16, 32
    (64, 4), (64, 4), (64, 4), // box
    (64, 1), (64, 1), (64, 1), // object score
  ];

  /// Faces in an RGBA image as (box in pixels, score 0..1), best first.
  List<(Rect, double)> detect(Uint8List rgba, int width, int height, {double minScore = 0.6}) {
    final u = _units;
    var x = _first.run(rgba, width, height);
    x = u[0].run(x, relu: false).relu();
    x = u[2].run(u[1].run(x.halved()));
    x = u[4].run(u[3].run(x));
    final c8 = u[6].run(u[5].run(x.halved()));
    final c16 = u[8].run(u[7].run(c8.halved()));
    final c32 = u[10].run(u[9].run(c16.halved()));
    final p32 = u[11].run(c32);
    final p16 = u[12].run(c16..addDoubled(p32));
    final p8 = u[13].run(c8..addDoubled(p16));

    final found = <(Rect, double)>[];
    for (final (i, map) in [p8, p16, p32].indexed) {
      final stride = 8 << i;
      final cls = u[14 + i].run(map, relu: false);
      final box = u[17 + i].run(map, relu: false);
      final obj = u[20 + i].run(map, relu: false);
      for (var r = 0; r < map.h; r++) {
        for (var c = 0; c < map.w; c++) {
          final score = math.sqrt(_sigmoid(cls.at(r, c, 0)) * _sigmoid(obj.at(r, c, 0)));
          if (!(score >= minScore)) continue;
          final w = math.exp(box.at(r, c, 2)) * stride, h = math.exp(box.at(r, c, 3)) * stride;
          final cx = (c + box.at(r, c, 0)) * stride, cy = (r + box.at(r, c, 1)) * stride;
          if (!(w.isFinite && h.isFinite && cx.isFinite && cy.isFinite)) continue;
          found.add((Rect.fromLTWH(cx - w / 2, cy - h / 2, w, h), score));
        }
      }
    }
    return bestBoxes(found);
  }

  static double _sigmoid(double v) => 1 / (1 + math.exp(-v));
}

/// Keeps the best of the boxes that cover the same face.
List<(Rect, double)> bestBoxes(List<(Rect, double)> all, {double maxOverlap = 0.3}) {
  final sorted = List.of(all)..sort((a, b) => b.$2.compareTo(a.$2));
  final kept = <(Rect, double)>[];
  for (final b in sorted) {
    if (kept.every((k) => _overlap(k.$1, b.$1) <= maxOverlap)) kept.add(b);
  }
  return kept;
}

/// Shared area divided by the total area of both boxes.
double _overlap(Rect a, Rect b) {
  final i = a.intersect(b);
  if (i.width <= 0 || i.height <= 0) return 0;
  final shared = i.width * i.height;
  return shared / (a.width * a.height + b.width * b.height - shared);
}

/// All faces of a photo as normalized areas that cover the whole head.
/// The photo is searched twice: large for small faces, small for faces that fill it.
Future<List<Rect>> findFaces(ByteData model, Uint8List rgba, int width, int height) async {
  final passes = await Future.wait([
    for (final side in const [1280, 480])
      if (side == 480 || math.max(width, height) > 480)
        Isolate.run(() {
          final (px, w, h) = shrink(rgba, width, height, side);
          return [
            for (final (r, s) in FaceNet.parse(model).detect(px, w, h))
              (Rect.fromLTRB(r.left / w, r.top / h, r.right / w, r.bottom / h), s),
          ];
        }),
  ]);
  return [for (final (r, _) in bestBoxes(passes.expand((p) => p).toList())) wholeHead(r)];
}

/// The model marks the face from forehead to chin; hair and ears can give a person away too.
Rect wholeHead(Rect face) => Rect.fromLTRB(
  (face.left - face.width * 0.15).clamp(0.0, 1.0),
  (face.top - face.height * 0.2).clamp(0.0, 1.0),
  (face.right + face.width * 0.15).clamp(0.0, 1.0),
  (face.bottom + face.height * 0.1).clamp(0.0, 1.0),
);

/// Shrinks an RGBA image so that its longer side is at most [side] (area average).
(Uint8List, int, int) shrink(Uint8List rgba, int width, int height, int side) {
  final longer = math.max(width, height);
  if (longer <= side) return (rgba, width, height);
  final w = math.max(1, (width * side / longer).round());
  final h = math.max(1, (height * side / longer).round());
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final y0 = y * height ~/ h, y1 = math.max(y0 + 1, (y + 1) * height ~/ h);
    for (var x = 0; x < w; x++) {
      final x0 = x * width ~/ w, x1 = math.max(x0 + 1, (x + 1) * width ~/ w);
      var r = 0, g = 0, b = 0;
      for (var sy = y0; sy < y1; sy++) {
        var i = (sy * width + x0) * 4;
        for (var sx = x0; sx < x1; sx++, i += 4) {
          r += rgba[i];
          g += rgba[i + 1];
          b += rgba[i + 2];
        }
      }
      final n = (y1 - y0) * (x1 - x0), o = (y * w + x) * 4;
      out[o] = r ~/ n;
      out[o + 1] = g ~/ n;
      out[o + 2] = b ~/ n;
      out[o + 3] = 255;
    }
  }
  return (out, w, h);
}

class _Reader {
  final ByteData data;
  int _pos = 4;
  _Reader(this.data);

  bool get atEnd => _pos == data.lengthInBytes;

  double next() {
    if (_pos + 4 > data.lengthInBytes) throw const FormatException('face model is cut short');
    final v = data.getFloat32(_pos, Endian.little);
    _pos += 4;
    return v;
  }
}

/// Values of an image layer: [c] channels per point (a multiple of 4, stored together so that
/// four are calculated at once), with a border of zeros one point wide.
class _Map {
  final int w, h, c;
  final Float32x4List v;

  _Map(this.w, this.h, this.c) : v = Float32x4List((w + 2) * (h + 2) * (c >> 2));

  int get blocks => c >> 2;

  /// Index of the first block of a point.
  int index(int y, int x) => ((y + 1) * (w + 2) + x + 1) * blocks;

  double at(int y, int x, int channel) {
    final b = v[index(y, x) + (channel >> 2)];
    return switch (channel & 3) {
      0 => b.x,
      1 => b.y,
      2 => b.z,
      _ => b.w,
    };
  }

  _Map relu() {
    final zero = Float32x4.zero();
    for (var i = 0; i < v.length; i++) {
      v[i] = v[i].max(zero);
    }
    return this;
  }

  /// The largest value of every 2×2 points.
  _Map halved() {
    final o = _Map(w ~/ 2, h ~/ 2, c);
    final n = blocks;
    for (var y = 0; y < o.h; y++) {
      for (var x = 0; x < o.w; x++) {
        final a = index(y * 2, x * 2), b = index(y * 2 + 1, x * 2), to = o.index(y, x);
        for (var k = 0; k < n; k++) {
          o.v[to + k] = v[a + k].max(v[a + n + k]).max(v[b + k].max(v[b + n + k]));
        }
      }
    }
    return o;
  }

  /// Adds [small], a map of half the size, to every 2×2 points.
  void addDoubled(_Map small) {
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final to = index(y, x), from = small.index(y >> 1, x >> 1);
        for (var k = 0; k < blocks; k++) {
          v[to + k] += small.v[from + k];
        }
      }
    }
  }
}

/// The first layer: 3×3 over the colors, every second point.
class _Conv {
  final int outBlocks;

  /// [row][column][color] × output blocks.
  final Float32x4List _w;
  final Float32x4List _bias;

  _Conv(int from, int to, _Reader r)
    : outBlocks = to >> 2,
      _w = Float32x4List(9 * from * (to >> 2)),
      _bias = Float32x4List(to >> 2) {
    final w = Float32List.sublistView(_w), b = Float32List.sublistView(_bias);
    for (var o = 0; o < to; o++) {
      for (var i = 0; i < from; i++) {
        for (var k = 0; k < 9; k++) {
          w[(k * from + i) * to + o] = r.next();
        }
      }
    }
    for (var o = 0; o < to; o++) {
      b[o] = r.next();
    }
  }

  _Map run(Uint8List rgba, int width, int height) {
    // The network halves the image five times: fill up to a multiple of 32 with black.
    final out = _Map((width + 31) ~/ 32 * 16, (height + 31) ~/ 32 * 16, outBlocks << 2);
    for (var y = 0; y * 2 <= height; y++) {
      if (y >= out.h) break;
      for (var x = 0; x * 2 <= width; x++) {
        if (x >= out.w) break;
        final to = out.index(y, x);
        for (var k = 0; k < outBlocks; k++) {
          out.v[to + k] = _bias[k];
        }
        for (var dy = 0; dy < 3; dy++) {
          final sy = y * 2 + dy - 1;
          if (sy < 0 || sy >= height) continue;
          for (var dx = 0; dx < 3; dx++) {
            final sx = x * 2 + dx - 1;
            if (sx < 0 || sx >= width) continue;
            final p = (sy * width + sx) * 4;
            final at = (dy * 3 + dx) * 3 * outBlocks;
            // The model was trained on blue, green, red.
            final b = Float32x4.splat(rgba[p + 2].toDouble());
            final g = Float32x4.splat(rgba[p + 1].toDouble());
            final r = Float32x4.splat(rgba[p].toDouble());
            for (var k = 0; k < outBlocks; k++) {
              out.v[to + k] += _w[at + k] * b + _w[at + outBlocks + k] * g + _w[at + outBlocks * 2 + k] * r;
            }
          }
        }
      }
    }
    // Points past the image see only black.
    for (var y = 0; y < out.h; y++) {
      for (var x = 0; x < out.w; x++) {
        if (y * 2 <= height && x * 2 <= width) continue;
        out.v.setRange(out.index(y, x), out.index(y, x) + outBlocks, _bias);
      }
    }
    return out.relu();
  }
}

/// Mixes the channels of each point, then looks at the 3×3 points around it per channel.
class _Unit {
  final int from, outBlocks;

  /// [output block][input channel].
  final Float32x4List _mix;
  final Float32x4List _mixBias;

  /// [output block][3×3 position].
  final Float32x4List _around;
  final Float32x4List _aroundBias;

  _Unit(this.from, int to, _Reader r)
    : outBlocks = (to + 3) >> 2,
      _mix = Float32x4List(((to + 3) >> 2) * from),
      _mixBias = Float32x4List((to + 3) >> 2),
      _around = Float32x4List(((to + 3) >> 2) * 9),
      _aroundBias = Float32x4List((to + 3) >> 2) {
    void read(Float32x4List into, int perOutput) {
      final f = Float32List.sublistView(into);
      for (var o = 0; o < to; o++) {
        for (var i = 0; i < perOutput; i++) {
          f[((o >> 2) * perOutput + i) * 4 + (o & 3)] = r.next();
        }
      }
    }

    read(_mix, from);
    read(_mixBias, 1);
    read(_around, 9);
    read(_aroundBias, 1);
  }

  _Map run(_Map x, {bool relu = true}) {
    final mixed = _Map(x.w, x.h, outBlocks << 2);
    final inBlocks = x.blocks;
    for (var y = 0; y < x.h; y++) {
      var src = x.index(y, 0), dst = mixed.index(y, 0);
      for (var i = 0; i < x.w; i++, src += inBlocks) {
        for (var o = 0; o < outBlocks; o++) {
          var sum = _mixBias[o];
          var w = o * from;
          for (var b = 0; b < inBlocks; b++, w += 4) {
            final v = x.v[src + b];
            sum +=
                _mix[w] * v.shuffle(Float32x4.xxxx) +
                _mix[w + 1] * v.shuffle(Float32x4.yyyy) +
                _mix[w + 2] * v.shuffle(Float32x4.zzzz) +
                _mix[w + 3] * v.shuffle(Float32x4.wwww);
          }
          mixed.v[dst++] = sum;
        }
      }
    }
    final out = _Map(x.w, x.h, outBlocks << 2);
    final m = mixed.v;
    final row = (x.w + 2) * outBlocks, n = outBlocks;
    final zero = Float32x4.zero();
    for (var y = 0; y < x.h; y++) {
      var p = mixed.index(y, 0);
      for (var i = 0; i < x.w; i++) {
        for (var o = 0; o < n; o++, p++) {
          final w = o * 9;
          final sum =
              _aroundBias[o] +
              _around[w] * m[p - row - n] +
              _around[w + 1] * m[p - row] +
              _around[w + 2] * m[p - row + n] +
              _around[w + 3] * m[p - n] +
              _around[w + 4] * m[p] +
              _around[w + 5] * m[p + n] +
              _around[w + 6] * m[p + row - n] +
              _around[w + 7] * m[p + row] +
              _around[w + 8] * m[p + row + n];
          out.v[p] = relu ? sum.max(zero) : sum;
        }
      }
    }
    return out;
  }
}
