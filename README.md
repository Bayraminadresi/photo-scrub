<p align="center"><img src="docs/logo.svg" width="120" alt="Photo Scrub logo"></p>

<h1 align="center">Photo Scrub</h1>

<p align="center"><b>Remove hidden data from your photos and blur faces before you share them. Fully offline.</b></p>

<p align="center"><a href="https://github.com/Bayraminadresi/photo-scrub/releases/latest/download/Photo-Scrub-arm64-v8a.apk"><b>⬇ Download Photo-Scrub-arm64-v8a.apk</b></a><br>Android 11+ · 17 MB</p>

---

Photos secretly carry more than the picture: the exact place they were taken, your phone model and serial number, the date and time. Screenshots and photos can also show faces, number plates or names you did not mean to share. Online "metadata removers" make you upload the photo to their server. Photo Scrub does everything on your phone.

## Privacy

- **No internet access.** The app does not have Android's internet permission, so it cannot send your photos anywhere.
- **No permissions at all.** Photos are picked with Android's own photo picker, so the app only sees the photos you choose. Saving needs no storage permission.
- **Nothing is kept.** No history. Temporary copies are deleted every time the app starts, and app data is excluded from cloud backups.
- **No account, no ads, no analytics, no trackers.** No Google ML Kit or other cloud libraries: faces are found on the phone by a small open source model ([YuNet](https://github.com/opencv/opencv_zoo/tree/main/models/face_detection_yunet), MIT) that ships inside the app. It finds where a face is, never whose face it is.
- **Open source.** Anyone can check that the app does exactly what is described here.

## What you can do

- **See the hidden data** in a photo: location, device, author notes, date and camera settings.
- **Remove all of it.** The photo is saved again from its pixels only, and the app reads the new file back to confirm that nothing is left.
- **Hide parts of the photo**: find faces automatically, from the front or the side, or mark any area with your finger, then move or resize the areas and choose *Blur*, *Pixelate* or *Black box*. The result cannot be undone in the saved file.
- **Many photos at once**: clean a whole selection and save or share it in one tap.
- Open photos from the app, or send them from your gallery with *Share → Photo Scrub*.
- Save as JPG or PNG. Your original photo is never changed.
- English and Turkish. Light, dark or system theme, chosen in Settings.

> Tip: for text such as phone numbers or names, *Black box* is the safest choice.

License: MIT
