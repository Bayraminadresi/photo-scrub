import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_scrub/models/redaction.dart';

void main() {
  const view = Size(400, 400);
  const area = Region(Rect.fromLTRB(0.25, 0.25, 0.5, 0.75), RedactStyle.box, auto: true);

  void near(Rect a, Rect b) {
    expect(a.left, closeTo(b.left, 1e-9));
    expect(a.top, closeTo(b.top, 1e-9));
    expect(a.right, closeTo(b.right, 1e-9));
    expect(a.bottom, closeTo(b.bottom, 1e-9));
  }

  test('the middle moves, corners resize, elsewhere starts a new mark', () {
    expect(area.gripAt(const Offset(0.37, 0.5), view, 28), Grip.move);
    expect(area.gripAt(const Offset(0.26, 0.26), view, 28), Grip.topLeft);
    expect(area.gripAt(const Offset(0.52, 0.24), view, 28), Grip.topRight);
    expect(area.gripAt(const Offset(0.24, 0.77), view, 28), Grip.bottomLeft);
    expect(area.gripAt(const Offset(0.5, 0.75), view, 28), Grip.bottomRight);
    expect(area.gripAt(const Offset(0.8, 0.5), view, 28), isNull);
  });

  test('a small area can still be moved by its middle', () {
    const small = Region(Rect.fromLTRB(0.5, 0.5, 0.56, 0.56), RedactStyle.blur);
    expect(small.gripAt(const Offset(0.53, 0.53), view, 28), Grip.move);
  });

  test('moving keeps the size, style and origin, and stays inside the photo', () {
    final moved = area.dragged(Grip.move, const Offset(0.1, -0.1));
    near(moved.rect, const Rect.fromLTRB(0.35, 0.15, 0.6, 0.65));
    expect(moved.style, RedactStyle.box);
    expect(moved.auto, isTrue);
    near(area.dragged(Grip.move, const Offset(5, 5)).rect, const Rect.fromLTRB(0.75, 0.5, 1, 1));
    near(area.dragged(Grip.move, const Offset(-5, -5)).rect, const Rect.fromLTRB(0, 0, 0.25, 0.5));
  });

  test('a corner resizes and cannot cross the opposite one', () {
    near(area.dragged(Grip.bottomRight, const Offset(0.25, 0.1)).rect, const Rect.fromLTRB(0.25, 0.25, 0.75, 0.85));
    near(area.dragged(Grip.topLeft, const Offset(-1, -1)).rect, const Rect.fromLTRB(0, 0, 0.5, 0.75));
    final least = area.dragged(Grip.topLeft, const Offset(1, 1));
    expect(least.isTiny, isFalse);
    near(least.rect, const Rect.fromLTRB(0.48, 0.73, 0.5, 0.75));
  });
}
