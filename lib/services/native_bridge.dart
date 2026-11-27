import 'package:flutter/services.dart';

import '../models/photo_metadata.dart';

/// Decoded pixels: RGBA, 4 bytes per pixel, rows top to bottom.
class RgbaImage {
  final int width;
  final int height;
  final Uint8List rgba;
  const RgbaImage(this.width, this.height, this.rgba);
}

/// Calls into MainActivity.kt. Everything runs on the device.
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('photo_scrub/native');

  /// Listens for photos sent with "Share" and returns the ones that opened the app.
  static Future<List<String>> initShare(void Function(List<String> paths) onShared) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onSharedImages' && call.arguments is List) {
        final paths = (call.arguments as List).whereType<String>().toList();
        if (paths.isNotEmpty) onShared(paths);
      }
      return null;
    });
    try {
      final list = await _channel.invokeListMethod<String>('getSharedImages');
      return list ?? const [];
    } on MissingPluginException {
      return const [];
    }
  }

  static Future<PhotoMetadata> readMetadata(String path) async {
    final map = await _channel.invokeMapMethod<Object?, Object?>('readMetadata', {'path': path});
    return map == null ? PhotoMetadata.empty : PhotoMetadata.fromNative(map);
  }

  static Future<RgbaImage> loadImage(String path, int maxSide) async {
    final map = await _channel.invokeMapMethod<String, Object?>(
      'loadImage',
      {'path': path, 'maxSide': maxSide},
    );
    if (map == null) throw StateError('decode failed');
    return RgbaImage(map['width'] as int, map['height'] as int, map['rgba'] as Uint8List);
  }

  static Future<List<Rect>> detectFaces(String path) async {
    final list = await _channel.invokeListMethod<Object?>('detectFaces', {'path': path});
    return [
      for (final r in list ?? const [])
        if (r is List && r.length == 4)
          Rect.fromLTRB(
            (r[0] as num).toDouble(),
            (r[1] as num).toDouble(),
            (r[2] as num).toDouble(),
            (r[3] as num).toDouble(),
          ),
    ];
  }

  static Future<Uint8List> encode(RgbaImage image, {required bool png, int quality = 92}) async {
    final bytes = await _channel.invokeMethod<Uint8List>('encode', {
      'rgba': image.rgba,
      'width': image.width,
      'height': image.height,
      'format': png ? 'png' : 'jpg',
      'quality': quality,
    });
    if (bytes == null) throw StateError('encode failed');
    return bytes;
  }

  static Future<bool> saveToGallery(Uint8List bytes, String name, String mime) async =>
      await _channel.invokeMethod<bool>('saveToGallery', {
        'bytes': bytes,
        'name': name,
        'mime': mime,
      }) ??
      false;

  static Future<String?> apkPath() => _channel.invokeMethod<String>('apkPath');

  static Future<bool> openUrl(String url) async =>
      await _channel.invokeMethod<bool>('openUrl', {'url': url}) ?? false;
}
