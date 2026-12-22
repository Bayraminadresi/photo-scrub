import 'models/photo_metadata.dart';

/// App UI language. English is the default; Turkish can be chosen in the tour or Settings.
enum AppLang { en, tr }

/// All user-facing UI strings in English and Turkish.
class S {
  static AppLang lang = AppLang.en;

  static String _t(String en, String tr) => lang == AppLang.tr ? tr : en;

  static const String appName = 'Photo Scrub';
  static const String appVersion = '1.0.6';
  static const String githubUrl = 'https://github.com/Bayraminadresi/photo-scrub';
  static const String license = 'MIT';

  // Language
  static String get language => _t('Language', 'Dil');
  static const String langEnglish = 'English';
  static const String langTurkish = 'Türkçe';
  static String get languageTitle => _t('Choose your language', 'Dilini seç');
  static String get languageText =>
      _t('You can change it later in Settings.', 'Daha sonra Ayarlar\'dan değiştirebilirsin.');

  // Common
  static String get ok => _t('OK', 'Tamam');
  static String get settings => _t('Settings', 'Ayarlar');

  // Home
  static String get homeTitle => _t('Clean your photos before you share them', 'Paylaşmadan önce fotoğrafını temizle');
  static String get homeText => _t(
      'Photos secretly carry your location, phone model and the time they were taken. '
          'Remove all of it, and blur faces or anything else you want to hide.',
      'Fotoğraflar konumunu, telefon modelini ve çekim zamanını gizlice taşır. '
          'Hepsini sil; yüzleri ya da gizlemek istediğin her şeyi bulanıklaştır.');
  static String get choosePhotos => _t('Choose photos', 'Fotoğraf seç');
  static String get pickFailed => _t('Could not open the photos', 'Fotoğraflar açılamadı');
  static String get tipShare => _t('Or in your gallery: Share → Photo Scrub', 'Ya da galeride: Paylaş → Photo Scrub');
  static String get tipOffline =>
      _t('Works fully offline. The app has no internet access.', 'Tamamen çevrimdışı çalışır. Uygulamanın internet erişimi yok.');
  static String get tipNothingKept =>
      _t('Nothing is kept. No history, no copies.', 'Hiçbir şey saklanmaz. Geçmiş yok, kopya yok.');

  // Editor
  static String get editTitle => _t('Clean photo', 'Fotoğrafı temizle');
  static String get openFailed => _t('This photo could not be opened.', 'Bu fotoğraf açılamadı.');
  static String get undo => _t('Undo', 'Geri al');
  static String get clearAll => _t('Clear all', 'Tümünü sil');
  static String clearedAll(int n) => _t(
      n == 1 ? '1 area removed' : '$n areas removed',
      '$n alan kaldırıldı');
  static String get findFaces => _t('Find faces', 'Yüzleri bul');
  static String facesFound(int n) => _t(
      n == 1 ? '1 face found and hidden. ' : '$n faces found and hidden. ',
      '$n yüz bulundu ve gizlendi. ') + facesCheck;
  static String get facesNone => _t(
      'No faces found. Mark them by hand with your finger.',
      'Yüz bulunamadı. Parmağınla elle işaretle.');
  static String get facesCheck => _t(
      'Check the result: tap a wrong area to remove it, and mark missed faces by hand.',
      'Sonucu kontrol et: yanlış alana dokunup kaldır, kaçan yüzleri elle işaretle.');
  static String get facesFailed => _t('Face detection failed', 'Yüz bulma başarısız oldu');
  static String get deleteArea => _t('Remove area', 'Alanı kaldır');
  static String get hintDraw => _t(
      'Drag one finger over anything you want to hide. Use two fingers to zoom.',
      'Gizlemek istediğin yerin üstünden tek parmakla sürükle. Yakınlaştırmak için iki parmak kullan.');
  static String get hintTapToSelect => _t('Tap an area to move, change or remove it.', 'Taşımak, değiştirmek ya da kaldırmak için bir alana dokun.');
  static String get hintSelected => _t(
      'Drag the selected area to move it, or a corner to resize it.',
      'Seçili alanı sürükleyip taşı, köşesinden çekip boyutlandır.');
  static String get styleBlur => _t('Blur', 'Bulanık');
  static String get stylePixelate => _t('Pixelate', 'Piksel');
  static String get styleBox => _t('Black box', 'Siyah kutu');
  static String get shareClean => _t('Share', 'Paylaş');
  static String get saveClean => _t('Save', 'Kaydet');
  static String get saveFailed => _t('Could not save the photo', 'Fotoğraf kaydedilemedi');
  static String get savedVerified => _t(
      'Saved to Pictures/Photo Scrub. Checked: no hidden data left.',
      'Resimler/Photo Scrub klasörüne kaydedildi. Kontrol edildi: gizli bilgi kalmadı.');
  static String get unsavedTitle => _t('Leave without saving?', 'Kaydetmeden çıkılsın mı?');
  static String get unsavedText => _t(
      'The areas you marked will be lost.',
      'İşaretlediğin alanlar kaybolacak.');
  static String get stay => _t('Stay', 'Kal');
  static String get discard => _t('Leave', 'Çık');
  static String get verifyWarnTitle => _t('Check the result', 'Sonucu kontrol et');
  static String verifyWarnText(String fields) => _t(
      'The cleaned file still reports: $fields. Please check it before sharing.',
      'Temizlenen dosyada hâlâ şunlar görünüyor: $fields. Paylaşmadan önce kontrol et.');

  // Metadata
  static String get metaTitle => _t('Hidden data in this photo', 'Bu fotoğraftaki gizli bilgiler');
  static String get metaNone => _t('No hidden data found in this photo.', 'Bu fotoğrafta gizli bilgi bulunamadı.');
  static String get metaNoneShort => _t('No hidden data', 'Gizli bilgi yok');
  static String get metaNoneLong => _t(
      'No metadata was found. The photo is still re-saved, so nothing unseen can slip through.',
      'Meta veri bulunamadı. Fotoğraf yine de yeniden kaydedilir; görünmeyen hiçbir şey geçmez.');
  static String get metaRemovedNote => _t(
      'All of this is removed when you save or share the photo.',
      'Fotoğrafı kaydettiğinde ya da paylaştığında bunların hepsi silinir.');
  static String get metaLocationWarn => _t(
      'This photo shows where it was taken',
      'Bu fotoğraf nerede çekildiğini gösteriyor');
  static String metaSummary(PhotoMetadata m) {
    if (m.hasLocation) {
      final others = m.count - m.inCategory(MetaCategory.location).length;
      return _t('Location and $others other details found. They will be removed.',
          'Konum ve $others bilgi daha bulundu. Hepsi silinecek.');
    }
    return _t('${m.count} hidden details found. They will be removed.',
        '${m.count} gizli bilgi bulundu. Hepsi silinecek.');
  }

  static String get metaBinary => _t('Manufacturer data (hidden)', 'Üretici verisi (gizli)');
  static String metaBytes(int n) => _t('$n bytes', '$n bayt');
  static String get metaThumbnail => _t('Small copy of the original photo', 'Orijinal fotoğrafın küçük kopyası');

  static String categoryName(MetaCategory c) => switch (c) {
    MetaCategory.location => _t('Location', 'Konum'),
    MetaCategory.device => _t('Device', 'Cihaz'),
    MetaCategory.author => _t('Author and notes', 'Yazar ve notlar'),
    MetaCategory.time => _t('Date and time', 'Tarih ve saat'),
    MetaCategory.camera => _t('Camera settings', 'Kamera ayarları'),
    MetaCategory.other => _t('Other', 'Diğer'),
  };

  static String tagLabel(String tag) => switch (tag) {
    'GPSLatitude' => _t('Latitude', 'Enlem'),
    'GPSLongitude' => _t('Longitude', 'Boylam'),
    'GPSAltitude' => _t('Altitude', 'Yükseklik'),
    'GPSDateStamp' => _t('GPS date', 'GPS tarihi'),
    'GPSTimeStamp' => _t('GPS time', 'GPS saati'),
    'GPSImgDirection' => _t('Facing direction', 'Bakış yönü'),
    'GPSSpeed' => _t('Speed', 'Hız'),
    'GPSProcessingMethod' => _t('Location source', 'Konum kaynağı'),
    'GPSAreaInformation' => _t('Area', 'Bölge'),
    'Make' => _t('Manufacturer', 'Üretici'),
    'Model' => _t('Model', 'Model'),
    'Software' => _t('Software', 'Yazılım'),
    'BodySerialNumber' => _t('Serial number', 'Seri numarası'),
    'LensMake' => _t('Lens maker', 'Lens üreticisi'),
    'LensModel' => _t('Lens', 'Lens'),
    'LensSerialNumber' => _t('Lens serial number', 'Lens seri numarası'),
    'ImageUniqueID' => _t('Unique photo ID', 'Benzersiz fotoğraf kimliği'),
    'Artist' => _t('Author', 'Yazar'),
    'CameraOwnerName' => _t('Owner', 'Sahip'),
    'Copyright' => _t('Copyright', 'Telif'),
    'ImageDescription' => _t('Description', 'Açıklama'),
    'UserComment' => _t('Comment', 'Yorum'),
    'MakerNote' => _t('Maker note', 'Üretici notu'),
    'XMP' => _t('XMP data', 'XMP verisi'),
    'DateTimeOriginal' => _t('Taken', 'Çekildiği an'),
    'DateTimeDigitized' => _t('Digitized', 'Dijitalleştirme'),
    'DateTime' => _t('Modified', 'Değiştirilme'),
    'OffsetTimeOriginal' => _t('Time zone', 'Saat dilimi'),
    'OffsetTime' => _t('Time zone (modified)', 'Saat dilimi (değiştirme)'),
    'FNumber' => _t('Aperture', 'Diyafram'),
    'ExposureTime' => _t('Shutter speed', 'Enstantane'),
    'PhotographicSensitivity' => 'ISO',
    'FocalLength' => _t('Focal length', 'Odak uzaklığı'),
    'FocalLengthIn35mmFilm' => _t('Focal length (35 mm)', 'Odak uzaklığı (35 mm)'),
    'Flash' => _t('Flash', 'Flaş'),
    'WhiteBalance' => _t('White balance', 'Beyaz dengesi'),
    'ExposureBiasValue' => _t('Exposure compensation', 'Pozlama telafisi'),
    'MeteringMode' => _t('Metering', 'Ölçüm'),
    'SceneCaptureType' => _t('Scene', 'Sahne'),
    'Orientation' => _t('Orientation', 'Yön'),
    'PixelXDimension' => _t('Width', 'Genişlik'),
    'PixelYDimension' => _t('Height', 'Yükseklik'),
    'ColorSpace' => _t('Color space', 'Renk uzayı'),
    'Thumbnail' => _t('Thumbnail', 'Küçük resim'),
    _ => tag,
  };

  // Batch
  static String batchTitle(int n) => _t('$n photos', '$n fotoğraf');
  static String photoN(int i) => _t('Photo $i', 'Fotoğraf $i');
  static String get reading => _t('Reading…', 'Okunuyor…');
  static String batchSummary(int withLocation, int withMeta) => withLocation > 0
      ? _t('$withLocation of them show where they were taken. All hidden data will be removed.',
          '$withLocation tanesi nerede çekildiğini gösteriyor. Tüm gizli bilgiler silinecek.')
      : withMeta > 0
          ? _t('$withMeta of them carry hidden data. All of it will be removed.',
              '$withMeta tanesi gizli bilgi taşıyor. Hepsi silinecek.')
          : _t('No hidden data found. The photos are still saved again from scratch.',
              'Gizli bilgi bulunamadı. Fotoğraflar yine de sıfırdan yeniden kaydedilir.');
  static String areasHidden(int n) => _t(n == 1 ? '1 area hidden' : '$n areas hidden', '$n alan gizlendi');
  static String get alreadySaved => _t('Saved', 'Kaydedildi');
  static String batchProgress(int done, int total) => _t('Cleaning $done / $total', 'Temizleniyor $done / $total');
  static String get shareAll => _t('Share all', 'Hepsini paylaş');
  static String get saveAll => _t('Save all', 'Hepsini kaydet');
  static String batchSaved(int n, int failed) => failed == 0
      ? _t('$n clean photos saved to Pictures/Photo Scrub.', '$n temiz fotoğraf Resimler/Photo Scrub klasörüne kaydedildi.')
      : _t('$n saved, $failed failed.', '$n kaydedildi, $failed başarısız.');
  static String batchShared(int n, int failed) => failed == 0
      ? _t('$n clean photos ready to share.', '$n temiz fotoğraf paylaşıma hazır.')
      : _t('$n ready, $failed failed.', '$n hazır, $failed başarısız.');
  static String batchUnverified(int n) =>
      _t('$n could not be verified, please check them.', '$n tanesi doğrulanamadı, kontrol et.');

  // Settings
  static String get appearance => _t('Appearance', 'Görünüm');
  static String get theme => _t('Theme', 'Tema');
  static String get themeSystem => _t('System', 'Sistem');
  static String get themeLight => _t('Light', 'Açık');
  static String get themeDark => _t('Dark', 'Koyu');
  static String get output => _t('Saved photos', 'Kaydedilen fotoğraflar');
  static String get fileType => _t('File type', 'Dosya türü');
  static String get maxSize => _t('Maximum size (longer side)', 'En büyük boyut (uzun kenar)');
  static String get defaultStyle => _t('Default style for hidden areas', 'Gizlenen alanlar için varsayılan stil');
  static String get about => _t('About', 'Hakkında');
  static String get showTour => _t('Show the tour again', 'Tanıtımı tekrar göster');
  static String get shareApp => _t('Share the app', 'Uygulamayı paylaş');
  static String get shareAppLink => _t('Share download link', 'İndirme bağlantısını paylaş');
  static String get shareAppApk => _t('Send the app file (APK)', 'Uygulama dosyasını (APK) gönder');
  static String get shareAppApkSub =>
      _t('Works without internet: Quick Share, Bluetooth', 'İnternetsiz çalışır: Quick Share, Bluetooth');
  static String get shareAppText => _t(
      'Photo Scrub removes location and other hidden data from photos and blurs faces, fully offline: $githubUrl',
      'Photo Scrub fotoğraflardaki konum ve diğer gizli bilgileri siler, yüzleri bulanıklaştırır; tamamen çevrimdışı: $githubUrl');
  static String get shareFailed => _t('Could not share', 'Paylaşılamadı');
  static String get sourceCode => _t('Source code', 'Kaynak kodu');
  static String get version => _t('Version', 'Sürüm');

  // Tour
  static String get tourSkip => _t('Skip', 'Geç');
  static String get tourNext => _t('Next', 'İleri');
  static String get tourStart => _t('Start', 'Başla');
  static String get tour1Title => _t('Photos say more than you think', 'Fotoğraflar sandığından fazlasını anlatır');
  static String get tour1Text => _t(
      'Most photos carry where they were taken, the phone model and the exact time. Photo Scrub shows you all of it.',
      'Çoğu fotoğraf nerede çekildiğini, telefon modelini ve tam saati taşır. Photo Scrub bunların hepsini sana gösterir.');
  static String get tour2Title => _t('Hide faces and details', 'Yüzleri ve ayrıntıları gizle');
  static String get tour2Text => _t(
      'Find faces automatically, or mark plates, names and numbers with your finger. Blur, pixelate or cover them.',
      'Yüzleri otomatik bul ya da plaka, isim ve numaraları parmağınla işaretle. Bulanıklaştır, pikselleştir ya da kapat.');
  static String get tour3Title => _t('Save a clean copy', 'Temiz bir kopya kaydet');
  static String get tour3Text => _t(
      'The new photo has no hidden data at all, and the app checks it for you. Your original stays untouched.',
      'Yeni fotoğrafta hiç gizli bilgi kalmaz ve uygulama bunu senin için kontrol eder. Orijinal fotoğrafına dokunulmaz.');
  static String get welcomeTitle => _t('Welcome to Photo Scrub', 'Photo Scrub\'a hoş geldin');
  static String get welcomeText =>
      _t('Clean your photos before you share them. Choose your language:', 'Fotoğraflarını paylaşmadan önce temizle. Dilini seç:');
  static String get privacyText => _t(
      'Photo Scrub has no internet permission and keeps no history. Everything happens on your phone.',
      'Photo Scrub\'ın internet izni yok ve geçmiş tutmaz. Her şey telefonunda olur.');
  static String get chipNoInternet => _t('No internet', 'İnternet yok');
  static String get chipNoPermissions => _t('No permissions', 'İzin yok');
  static String get chipNothingKept => _t('Nothing kept', 'Kayıt yok');
  static String get chipOpenSource => _t('Open source', 'Açık kaynak');
  static String get privacyTitle => _t('Your photos stay with you', 'Fotoğrafların sende kalır');
  static String get privacyNoInternet => _t(
      'No internet permission: the app cannot send anything anywhere.',
      'İnternet izni yok: uygulama hiçbir yere bir şey gönderemez.');
  static String get privacyNoTracking =>
      _t('No account, no ads, no analytics, no trackers.', 'Hesap yok, reklam yok, analitik yok, izleyici yok.');
  static String get privacyNothingKept => _t(
      'No history. Temporary copies are deleted every time the app starts.',
      'Geçmiş yok. Geçici kopyalar uygulama her açıldığında silinir.');
  static String get privacyNoPermissions => _t(
      'No permissions. You pick photos with Android\'s own picker.',
      'İzin yok. Fotoğrafları Android\'in kendi seçicisiyle seçersin.');
  static String get privacyOpenSource =>
      _t('Open source: anyone can check the code.', 'Açık kaynak: kodu herkes inceleyebilir.');
}
