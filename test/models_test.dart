import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:photo_scrub/models/photo_metadata.dart';
import 'package:photo_scrub/models/redaction.dart';
import 'package:photo_scrub/services/scrubber.dart';
import 'package:photo_scrub/strings.dart';

void main() {
  group('Region', () {
    test('fromPoints sorts corners and clamps to the image', () {
      final r = Region.fromPoints(Offset(0.8, 1.3), Offset(-0.2, 0.4), RedactStyle.box);
      expect(r.rect, Rect.fromLTRB(0, 0.4, 0.8, 1));
    });

    test('toPixels maps normalized coordinates to pixel bounds', () {
      final r = Region(Rect.fromLTRB(0.1, 0.5, 0.55, 1), RedactStyle.blur);
      expect(r.toPixels(200, 100), (20, 50, 110, 100));
    });

    test('tiny regions are detected', () {
      expect(Region.fromPoints(Offset(0.5, 0.5), Offset(0.505, 0.7), RedactStyle.box).isTiny, isTrue);
      expect(Region.fromPoints(Offset(0.5, 0.5), Offset(0.6, 0.7), RedactStyle.box).isTiny, isFalse);
    });

    test('RedactStyle.fromName falls back to blur', () {
      expect(RedactStyle.fromName('box'), RedactStyle.box);
      expect(RedactStyle.fromName('nonsense'), RedactStyle.blur);
      expect(RedactStyle.fromName(null), RedactStyle.blur);
    });
  });

  group('PhotoMetadata', () {
    final meta = PhotoMetadata.fromNative({
      'tags': {
        'Model': 'Pixel 9',
        'GPSLatitude': '41/1,0/1,0/1',
        'DateTimeOriginal': '2026:05:01 12:30:00',
        'FNumber': '1.8',
        'ExposureTime': '0.01',
        'Make': 'Google',
        'Orientation': '6',
        'Empty': '  ',
      },
      'lat': 41.0,
      'lng': 29.0,
    });

    test('sorts by sensitivity: location first, other last', () {
      expect(meta.fields.first.tag, 'GPSLatitude');
      expect(meta.fields.last.tag, 'Orientation');
      expect(meta.categories, [
        MetaCategory.location,
        MetaCategory.device,
        MetaCategory.time,
        MetaCategory.camera,
        MetaCategory.other,
      ]);
      // Make comes before Model inside the device group.
      final device = meta.inCategory(MetaCategory.device).map((f) => f.tag).toList();
      expect(device, ['Make', 'Model']);
    });

    test('blank values are dropped and location is detected', () {
      expect(meta.count, 7);
      expect(meta.hasLocation, isTrue);
      expect(meta.coordinates, '41.00000, 29.00000');
    });

    test('values are formatted for people', () {
      expect(PhotoMetadata.formatValue('DateTimeOriginal', '2026:05:01 12:30:00'), '2026-05-01 12:30:00');
      expect(PhotoMetadata.formatValue('FNumber', '1.8'), 'f/1.8');
      expect(PhotoMetadata.formatValue('ExposureTime', '0.01'), '1/100 s');
      expect(PhotoMetadata.formatValue('ExposureTime', '2'), '2 s');
      expect(PhotoMetadata.formatValue('FocalLength', '6900/1000'), '6.9 mm');
      expect(PhotoMetadata.formatValue('Model', 'Pixel 9'), 'Pixel 9');
    });

    test('empty answer means clean, default Orientation is ignored', () {
      final m = PhotoMetadata.fromNative({'tags': {'Orientation': '0'}});
      expect(PhotoMetadata.fromNative({'tags': {'Orientation': '1'}}).isEmpty, isTrue);
      expect(m.isEmpty, isTrue);
      expect(m.hasLocation, isFalse);
      expect(m.coordinates, isNull);
    });
  });

  test('file name contains only the cleaning time', () {
    expect(Scrubber.fileName(DateTime(2026, 11, 27, 9, 5, 3), 2, 'jpg'), 'PhotoScrub_20261127_090503_2.jpg');
  });

  group('Strings', () {
    // Tags whose English label is not just the raw tag name.
    const tags = [
      'GPSLatitude', 'GPSLongitude', 'Make', 'BodySerialNumber', 'DateTimeOriginal',
      'Artist', 'XMP', 'FNumber',
    ];

    for (final lang in AppLang.values) {
      test('every known tag and category has a label in ${lang.name}', () {
        S.lang = lang;
        for (final t in tags) {
          expect(S.tagLabel(t), isNot(t), reason: t);
        }
        for (final c in MetaCategory.values) {
          expect(S.categoryName(c), isNotEmpty);
        }
        expect(S.homeTitle, isNotEmpty);
      });
    }

    test('English and Turkish differ', () {
      S.lang = AppLang.en;
      final en = S.choosePhotos;
      S.lang = AppLang.tr;
      final tr = S.choosePhotos;
      S.lang = AppLang.en;
      expect(en, isNot(tr));
    });
  });
}
