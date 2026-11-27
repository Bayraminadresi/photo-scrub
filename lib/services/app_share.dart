import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../strings.dart';
import 'native_bridge.dart';
import 'temp_files.dart';

/// Sharing the app itself: as a link, or as the installed APK (works offline).
class AppShare {
  static Future<void> shareLink() async {
    await SharePlus.instance.share(ShareParams(text: S.shareAppText));
  }

  static Future<void> shareApk() async {
    final source = await NativeBridge.apkPath();
    if (source == null) throw StateError('APK path not available');
    final dir = await TempFiles.dir('apk');
    final target = File(p.join(dir.path, 'Photo_Scrub_${S.appVersion}.apk'));
    await File(source).copy(target.path);
    await SharePlus.instance.share(ShareParams(
      files: [XFile(target.path, mimeType: 'application/vnd.android.package-archive')],
      text: S.appName,
    ));
  }
}
