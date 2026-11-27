import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Photos are only ever copied into the app's private cache, and the cache is
/// emptied on every start. The app keeps no history.
class TempFiles {
  static Future<Directory> dir(String name) async {
    final d = Directory(p.join((await getTemporaryDirectory()).path, name));
    await d.create(recursive: true);
    return d;
  }

  static Future<void> clearAll() async {
    try {
      final root = await getTemporaryDirectory();
      await for (final e in root.list(followLinks: false)) {
        try {
          await e.delete(recursive: true);
        } catch (_) {}
      }
    } catch (_) {}
  }
}
