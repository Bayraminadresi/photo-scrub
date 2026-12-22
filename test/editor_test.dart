import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_scrub/models/redaction.dart';
import 'package:photo_scrub/screens/editor_screen.dart';
import 'package:photo_scrub/services/settings_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('mark, move, resize and undo with one finger', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('photo_scrub/native'), (c) async {
      if (c.method == 'loadImage') {
        return {'width': 100, 'height': 100, 'rgba': Uint8List(100 * 100 * 4)..fillRange(0, 40000, 200)};
      }
      return c.method == 'readMetadata' ? {'tags': <String, String>{}} : null;
    });
    EditorResult? result;
    final settings = SettingsService();
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.of(context).push<EditorResult>(
            MaterialPageRoute(builder: (_) => EditorScreen(path: 'x.jpg', settings: settings, fromBatch: true)),
          ),
          child: const Text('open'),
        ),
      ),
    ));
    // Pixels are changed in a background isolate and decoded by the engine: real time is needed.
    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    await tester.tap(find.text('open'));
    await settle();
    final photo = tester.getRect(find.byType(RawImage));
    Offset at(double x, double y) => Offset(photo.left + x * photo.width, photo.top + y * photo.height);
    Future<void> drag(Offset a, Offset b) async {
      await tester.timedDragFrom(a, b - a, const Duration(milliseconds: 200));
      await settle();
    }

    await drag(at(0.2, 0.2), at(0.6, 0.6)); // mark
    await drag(at(0.4, 0.4), at(0.6, 0.5)); // move by (0.2, 0.1)
    await drag(at(0.8, 0.7), at(0.9, 0.9)); // pull the bottom right corner
    await drag(at(0.05, 0.05), at(0.15, 0.95)); // outside: a second mark
    await tester.tap(find.byIcon(Icons.undo)); // removes the second mark
    await settle();
    await tester.tap(find.byIcon(Icons.undo)); // takes the resize back
    await settle();

    await tester.binding.handlePopRoute();
    await settle();
    final Rect r = result!.regions.single.rect;
    expect(r.left, closeTo(0.4, 0.02));
    expect(r.top, closeTo(0.3, 0.02));
    expect(r.right, closeTo(0.8, 0.02));
    expect(r.bottom, closeTo(0.7, 0.02));
    expect(result!.changed, isTrue);
    expect(result!.regions.single.style, RedactStyle.blur);
  });
}
