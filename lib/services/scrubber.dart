import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../image/redactor.dart';
import '../models/photo_metadata.dart';
import '../models/redaction.dart';
import 'native_bridge.dart';
import 'settings_service.dart';
import 'temp_files.dart';

/// A cleaned photo, ready to save or share.
class ScrubResult {
  final Uint8List bytes;
  final String name;
  final String mime;

  /// Metadata read back from the cleaned file. Empty means verified clean.
  final PhotoMetadata after;

  const ScrubResult(this.bytes, this.name, this.mime, this.after);

  bool get verifiedClean => after.isEmpty;
}

/// Load → hide marked areas → re-encode (which drops every metadata field) → verify.
class Scrubber {
  static int _counter = 0;

  static Future<ScrubResult> scrub(
    String path,
    List<Region> regions,
    SettingsService settings,
  ) async {
    var image = await NativeBridge.loadImage(path, settings.maxSide);
    if (regions.isNotEmpty) {
      final out = await redactCopy(image.rgba, image.width, image.height, List<Region>.of(regions));
      image = RgbaImage(image.width, image.height, out);
    }
    final png = settings.format == OutputFormat.png;
    final bytes = await NativeBridge.encode(image, png: png);
    final ext = png ? 'png' : 'jpg';
    final name = fileName(DateTime.now(), _counter++, ext);

    // Read the new file back to prove that nothing was left behind.
    final check = File(p.join((await TempFiles.dir('check')).path, name));
    await check.writeAsBytes(bytes, flush: true);
    final after = await NativeBridge.readMetadata(check.path);
    await check.delete();

    return ScrubResult(bytes, name, png ? 'image/png' : 'image/jpeg', after);
  }

  /// "PhotoScrub_20261127_214700_0.jpg". Only the time of cleaning, not of the photo.
  static String fileName(DateTime now, int index, String ext) {
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp = '${now.year}${two(now.month)}${two(now.day)}_${two(now.hour)}${two(now.minute)}${two(now.second)}';
    return 'PhotoScrub_${stamp}_$index.$ext';
  }

  static Future<bool> save(ScrubResult r) => NativeBridge.saveToGallery(r.bytes, r.name, r.mime);

  static Future<void> share(List<ScrubResult> results) async {
    final dir = await TempFiles.dir('share');
    final files = <XFile>[];
    for (final r in results) {
      final f = File(p.join(dir.path, r.name));
      await f.writeAsBytes(r.bytes, flush: true);
      files.add(XFile(f.path, mimeType: r.mime));
    }
    await SharePlus.instance.share(ShareParams(files: files));
  }
}
