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

  Region copyWith({RedactStyle? style}) => Region(rect, style ?? this.style, auto: auto);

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
