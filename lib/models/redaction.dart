import 'dart:math' as math;
import 'dart:ui';

/// How a marked area is hidden. All three are irreversible in the saved file.
enum RedactStyle {
  /// Coarse pixelation, then a blur on top: soft look, nothing left to recover.
  blur,

  /// Big single-color blocks.
  pixelate,

  /// Solid black box: the safest choice for text such as numbers or names.
  box;

  static RedactStyle fromName(String? name) =>
      RedactStyle.values.firstWhere((s) => s.name == name, orElse: () => RedactStyle.blur);
}

/// What a finger holds on the selected area: the whole area, or one corner.
enum Grip { move, topLeft, topRight, bottomLeft, bottomRight }

/// A marked area in normalized image coordinates (0..1), so the same region fits
/// the small preview and the full-size output.
class Region {
  final Rect rect;
  final RedactStyle style;

  /// True when the area was found by face detection rather than drawn by hand.
  final bool auto;

  const Region(this.rect, this.style, {this.auto = false});

  /// Builds a region from two corner points (any order), clamped to the image.
  factory Region.fromPoints(Offset a, Offset b, RedactStyle style) {
    double c(double v) => v.clamp(0.0, 1.0);
    return Region(
      Rect.fromLTRB(
        c(a.dx < b.dx ? a.dx : b.dx),
        c(a.dy < b.dy ? a.dy : b.dy),
        c(a.dx > b.dx ? a.dx : b.dx),
        c(a.dy > b.dy ? a.dy : b.dy),
      ),
      style,
    );
  }

  Region copyWith({RedactStyle? style, Rect? rect}) => Region(rect ?? this.rect, style ?? this.style, auto: auto);

  /// The grip at [p] (normalized) on an image drawn at [view] size, or null when the finger is
  /// elsewhere. [reach] is how far from a corner, in view pixels, a finger still holds it.
  Grip? gripAt(Offset p, Size view, double reach) {
    Offset px(Offset o) => Offset(o.dx * view.width, o.dy * view.height);
    final inside = rect.contains(p);
    // On a small area the corners must leave room in the middle to move it.
    final side = math.min(rect.width * view.width, rect.height * view.height);
    final limit = inside ? math.min(reach, side / 3) : reach;
    Grip? best;
    var bestDistance = limit;
    for (final (grip, corner) in [
      (Grip.topLeft, rect.topLeft),
      (Grip.topRight, rect.topRight),
      (Grip.bottomLeft, rect.bottomLeft),
      (Grip.bottomRight, rect.bottomRight),
    ]) {
      final d = (px(p) - px(corner)).distance;
      if (d <= bestDistance) {
        best = grip;
        bestDistance = d;
      }
    }
    return best ?? (inside ? Grip.move : null);
  }

  /// This area after dragging [grip] by [by] (normalized). It stays inside the image,
  /// keeps its size when moved, and never becomes too small to hold.
  Region dragged(Grip grip, Offset by) {
    if (grip == Grip.move) {
      return copyWith(
        rect: rect.shift(Offset(
          by.dx.clamp(-rect.left, math.max(-rect.left, 1 - rect.right)),
          by.dy.clamp(-rect.top, math.max(-rect.top, 1 - rect.bottom)),
        )),
      );
    }
    const least = 0.02;
    final left = grip == Grip.topLeft || grip == Grip.bottomLeft;
    final top = grip == Grip.topLeft || grip == Grip.topRight;
    return copyWith(
      rect: Rect.fromLTRB(
        left ? (rect.left + by.dx).clamp(0.0, math.max(0.0, rect.right - least)) : rect.left,
        top ? (rect.top + by.dy).clamp(0.0, math.max(0.0, rect.bottom - least)) : rect.top,
        left ? rect.right : (rect.right + by.dx).clamp(math.min(1.0, rect.left + least), 1.0),
        top ? rect.bottom : (rect.bottom + by.dy).clamp(math.min(1.0, rect.top + least), 1.0),
      ),
    );
  }

  /// Too small to matter (an accidental tap).
  bool get isTiny => rect.width < 0.01 || rect.height < 0.01;

  /// Pixel bounds inside a [width] × [height] image: (left, top, right, bottom), right/bottom exclusive.
  (int, int, int, int) toPixels(int width, int height) {
    int cx(double v) => (v * width).round().clamp(0, width);
    int cy(double v) => (v * height).round().clamp(0, height);
    return (cx(rect.left), cy(rect.top), cx(rect.right), cy(rect.bottom));
  }

  /// Contains a normalized point.
  bool contains(Offset p) => rect.contains(p);
}
