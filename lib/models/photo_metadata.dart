import '../strings.dart';

/// Groups of hidden information, ordered from most to least sensitive.
enum MetaCategory { location, device, author, time, camera, other }

class MetaField {
  final String tag;
  final String value;
  const MetaField(this.tag, this.value);

  MetaCategory get category => PhotoMetadata.categoryOf(tag);
  String get label => S.tagLabel(tag);
  String get displayValue => PhotoMetadata.formatValue(tag, value);
}

/// Metadata found in one photo file (read on the device by ExifInterface).
class PhotoMetadata {
  final List<MetaField> fields;
  final double? lat;
  final double? lng;

  const PhotoMetadata(this.fields, {this.lat, this.lng});

  static const PhotoMetadata empty = PhotoMetadata([]);

  /// Builds from the native `readMetadata` answer: `{tags: {tag: value}, lat, lng}`.
  factory PhotoMetadata.fromNative(Map<Object?, Object?> map) {
    final tags = (map['tags'] as Map?) ?? const {};
    final fields = <MetaField>[
      for (final e in tags.entries)
        if (e.key is String &&
            e.value is String &&
            (e.value as String).trim().isNotEmpty &&
            !_isDefault(e.key as String, (e.value as String).trim()))
          MetaField(e.key as String, (e.value as String).trim()),
    ];
    fields.sort((a, b) {
      final c = a.category.index.compareTo(b.category.index);
      return c != 0 ? c : _order(a.tag).compareTo(_order(b.tag));
    });
    return PhotoMetadata(
      fields,
      lat: (map['lat'] as num?)?.toDouble(),
      lng: (map['lng'] as num?)?.toDouble(),
    );
  }

  /// ExifInterface reports Orientation 0 (undefined) or 1 (normal) even for files
  /// with no EXIF at all. Neither value says anything, so it is not shown.
  static bool _isDefault(String tag, String value) =>
      tag == 'Orientation' && (value == '0' || value == '1');

  bool get isEmpty => fields.isEmpty;
  int get count => fields.length;
  bool get hasLocation => (lat != null && lng != null) || has(MetaCategory.location);
  bool has(MetaCategory c) => fields.any((f) => f.category == c);
  List<MetaField> inCategory(MetaCategory c) => fields.where((f) => f.category == c).toList();

  /// Categories present, most sensitive first.
  List<MetaCategory> get categories => [
    for (final c in MetaCategory.values)
      if (has(c)) c,
  ];

  String? get coordinates =>
      lat != null && lng != null ? '${lat!.toStringAsFixed(5)}, ${lng!.toStringAsFixed(5)}' : null;

  static const List<String> _known = [
    'GPSLatitude', 'GPSLongitude', 'GPSAltitude', 'GPSDateStamp', 'GPSTimeStamp',
    'GPSImgDirection', 'GPSSpeed', 'GPSProcessingMethod', 'GPSAreaInformation',
    'Make', 'Model', 'Software', 'BodySerialNumber', 'LensMake', 'LensModel',
    'LensSerialNumber', 'ImageUniqueID',
    'Artist', 'CameraOwnerName', 'Copyright', 'ImageDescription', 'UserComment', 'MakerNote', 'XMP',
    'DateTimeOriginal', 'DateTimeDigitized', 'DateTime', 'OffsetTimeOriginal', 'OffsetTime',
    'FNumber', 'ExposureTime', 'PhotographicSensitivity', 'FocalLength', 'FocalLengthIn35mmFilm',
    'Flash', 'WhiteBalance', 'ExposureBiasValue', 'MeteringMode', 'SceneCaptureType',
    'Orientation', 'PixelXDimension', 'PixelYDimension', 'ColorSpace', 'Thumbnail',
  ];

  static int _order(String tag) {
    final i = _known.indexOf(tag);
    return i < 0 ? _known.length : i;
  }

  static MetaCategory categoryOf(String tag) {
    if (tag.startsWith('GPS')) return MetaCategory.location;
    switch (tag) {
      case 'Make':
      case 'Model':
      case 'Software':
      case 'BodySerialNumber':
      case 'LensMake':
      case 'LensModel':
      case 'LensSerialNumber':
      case 'ImageUniqueID':
        return MetaCategory.device;
      case 'Artist':
      case 'CameraOwnerName':
      case 'Copyright':
      case 'ImageDescription':
      case 'UserComment':
      case 'MakerNote':
      case 'XMP':
        return MetaCategory.author;
      case 'DateTime':
      case 'DateTimeOriginal':
      case 'DateTimeDigitized':
      case 'OffsetTime':
      case 'OffsetTimeOriginal':
        return MetaCategory.time;
      case 'FNumber':
      case 'ExposureTime':
      case 'PhotographicSensitivity':
      case 'FocalLength':
      case 'FocalLengthIn35mmFilm':
      case 'Flash':
      case 'WhiteBalance':
      case 'ExposureBiasValue':
      case 'MeteringMode':
      case 'SceneCaptureType':
        return MetaCategory.camera;
      default:
        return MetaCategory.other;
    }
  }

  /// Turns raw EXIF strings into something readable.
  static String formatValue(String tag, String value) {
    switch (tag) {
      case 'DateTime':
      case 'DateTimeOriginal':
      case 'DateTimeDigitized':
        // "2024:05:01 12:30:00" → "2024-05-01 12:30:00"
        final m = RegExp(r'^(\d{4}):(\d{2}):(\d{2})(.*)$').firstMatch(value);
        return m == null ? value : '${m[1]}-${m[2]}-${m[3]}${m[4]}';
      case 'FNumber':
        final f = double.tryParse(value);
        return f == null ? value : 'f/${_trim(f)}';
      case 'ExposureTime':
        final t = double.tryParse(value);
        if (t == null || t <= 0) return value;
        return t >= 1 ? '${_trim(t)} s' : '1/${(1 / t).round()} s';
      case 'FocalLength':
        final parts = value.split('/');
        final mm = parts.length == 2
            ? (double.tryParse(parts[0]) ?? 0) / (double.tryParse(parts[1]) ?? 1)
            : double.tryParse(value);
        return mm == null ? value : '${_trim(mm)} mm';
      case 'MakerNote':
        return S.metaBinary;
      case 'XMP':
        return S.metaBytes(int.tryParse(value) ?? 0);
      case 'Thumbnail':
        return S.metaThumbnail;
      default:
        return value;
    }
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(v < 10 ? 1 : 0);
}
