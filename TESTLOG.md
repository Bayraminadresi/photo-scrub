# Test log

## Automated
- `flutter test`: 17 tests (redaction pixels, regions, metadata parsing, strings).
- `tool/check_permissions.ps1`: release APK has no INTERNET / ACCESS_NETWORK_STATE permission.

## Emulator (Android 15, x86_64)
- [x] Test JPEG with GPS, make, model, software and dates: editor shows "Location and 6 other details".
- [x] Blur and Black box areas drawn by hand show in the preview and in the saved file.
- [x] Saved file in Pictures/Photo Scrub has 0 EXIF tags and no GPS (checked on a PC with Pillow).
- [x] Batch: 2 photos listed with metadata icons, *Save all* wrote 2 files.
- [x] Settings screen renders.

## Phone (to do)
- [ ] Real camera photo with location: location is shown, saved copy has none.
- [ ] *Find faces* on a real photo with people.
- [ ] Gallery → Share → Photo Scrub (one photo and several photos).
- [ ] Share the cleaned photo to a messaging app.
- [ ] Pixelate style, zoom/move mode, undo, delete area.
- [ ] Large photo (50 MP or more) does not crash.
- [ ] Turkish language and tour.
