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

## Phone, v1.0.0 (user test)
- [x] Real camera photo with location: location shown, saved copy clean.
- [ ] *Find faces*: finds faces, but sometimes marks a wall as a face. Fixed in 1.0.1.
- [x] Gallery → Share → Photo Scrub (one and several photos).
- [x] Share the cleaned photo to a messaging app.
- [x] Pixelate style, undo, delete area.
- [x] Large photo does not crash.
- [x] Turkish language and tour.
- Feedback: no "clear all" option; the two icon-only buttons next to *Find faces* were unclear.

## 1.0.1 changes
- Face detection: higher confidence threshold, tiny hits ignored, and each hit must show detail and skin color (skin check skipped for black-and-white photos).
- New *Clear all areas* button in the editor toolbar, with *Undo* in the snack bar.
- Draw / zoom mode buttons now have labels (*Mark*, *Zoom / move*) on their own row.
- Emulator: Turkish layout fits, clear all + undo work. Phone: to retest *Find faces*.

## 1.0.2 changes (user request)
- Removed the Mark / Zoom mode buttons. One finger always marks an area; two fingers zoom and move the photo.
- *Clear all* is now next to *Find faces* (with *Undo* in the snack bar); the same button in the top bar was removed.
- Emulator: new layout and one-finger marking checked. Phone: to test two-finger zoom.

## 1.0.3 changes (user request)
- Settings → Appearance → Theme: System / Light / Dark. Saved and applied right away.
- Emulator: switching to Light changes the app at once and is kept after restarting the app.

## 1.0.4 changes (project review)
- Batch: areas marked in the editor are kept and applied by *Save all* / *Share all*; photos already saved from the editor are not saved twice. Before, *Save all* saved an extra copy without the marks.
- Leaving the editor with unsaved marks asks first (not when opened from the batch list, which keeps the marks).
- Photos are decoded to sRGB, so wide-gamut (Display P3) photos keep their colors.
- Batch summary no longer says "0 of them carry hidden data".
- Removed the unused `material_ui` package.
- Emulator: batch marks shown as "1 area hidden", saved file has the black box, "Saved" badge, leave warning with Stay / Leave. Release APK permission check OK. Not tested: a real Display P3 photo.

## 1.0.6 changes (issue 1)
- *Find faces* uses the YuNet model (MIT) with our own Dart code instead of Android's detector, which only knows faces from the front. Same boxes and scores as OpenCV on 8 sample pictures.
- Blur: 6 blocks across an area instead of 16.
- The selected area can be moved and resized; *Undo* takes back every change.
- Release APK: no INTERNET permission. Phone: tried by the user, good.
