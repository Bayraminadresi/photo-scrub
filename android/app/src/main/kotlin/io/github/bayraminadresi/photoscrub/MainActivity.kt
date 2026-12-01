package io.github.bayraminadresi.photoscrub

import android.content.ContentValues
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.ColorSpace
import android.graphics.ImageDecoder
import android.media.FaceDetector
import android.net.Uri
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import androidx.exifinterface.media.ExifInterface
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.ByteBuffer
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Native side of Photo Scrub. Everything happens on the device:
 * decoding, metadata reading, face detection, encoding and saving.
 * The app has no INTERNET permission, so none of this can leave the phone.
 */
class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var initialPaths: List<String>? = null
    private var pendingInitialIntent: Intent? = null
    private val main = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pendingInitialIntent = intent
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "photo_scrub/native")
        channel = ch
        ch.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSharedImages" -> {
                    val shared = pendingInitialIntent
                    pendingInitialIntent = null
                    background(result) { copySharedImages(shared) }
                }
                "readMetadata" -> {
                    val path = call.argument<String>("path")!!
                    background(result) { readMetadata(path) }
                }
                "loadImage" -> {
                    val path = call.argument<String>("path")!!
                    val maxSide = call.argument<Int>("maxSide") ?: 4096
                    background(result) { loadImage(path, maxSide) }
                }
                "detectFaces" -> {
                    val path = call.argument<String>("path")!!
                    background(result) { detectFaces(path) }
                }
                "encode" -> {
                    val rgba = call.argument<ByteArray>("rgba")!!
                    val width = call.argument<Int>("width")!!
                    val height = call.argument<Int>("height")!!
                    val format = call.argument<String>("format") ?: "jpg"
                    val quality = call.argument<Int>("quality") ?: 92
                    background(result) { encode(rgba, width, height, format, quality) }
                }
                "saveToGallery" -> {
                    val bytes = call.argument<ByteArray>("bytes")!!
                    val name = call.argument<String>("name")!!
                    val mime = call.argument<String>("mime")!!
                    background(result) { saveToGallery(bytes, name, mime) }
                }
                "appIcon" -> {
                    // The launcher icon as PNG, so the first-run tour shows exactly the home screen icon.
                    val size = call.argument<Int>("size") ?: 432
                    val icon = packageManager.getApplicationIcon(packageName)
                    val bmp = android.graphics.Bitmap.createBitmap(size, size, android.graphics.Bitmap.Config.ARGB_8888)
                    val canvas = android.graphics.Canvas(bmp)
                    icon.setBounds(0, 0, size, size)
                    icon.draw(canvas)
                    val out = java.io.ByteArrayOutputStream()
                    bmp.compress(android.graphics.Bitmap.CompressFormat.PNG, 100, out)
                    result.success(out.toByteArray())
                }
                "apkPath" -> result.success(applicationInfo.sourceDir)
                "openUrl" -> {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.argument<String>("url"))))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        Thread {
            val paths = try { copySharedImages(intent) } catch (e: Exception) { emptyList() }
            if (paths.isNotEmpty()) main.post { channel?.invokeMethod("onSharedImages", paths) }
        }.start()
    }

    /** Runs [work] off the UI thread and answers on the UI thread. */
    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        Thread {
            try {
                val value = work()
                main.post { result.success(value) }
            } catch (e: Throwable) {
                main.post { result.error("NATIVE", e.message ?: e.javaClass.simpleName, null) }
            }
        }.start()
    }

    // ---------------------------------------------------------------- share intent

    /** Copies images sent with "Share" into the app's private cache and returns the file paths. */
    private fun copySharedImages(intent: Intent?): List<String> {
        if (intent == null) return emptyList()
        val uris = mutableListOf<Uri>()
        when (intent.action) {
            Intent.ACTION_SEND -> {
                @Suppress("DEPRECATION")
                (intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM))?.let { uris.add(it) }
            }
            Intent.ACTION_SEND_MULTIPLE -> {
                @Suppress("DEPRECATION")
                intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)?.let { uris.addAll(it) }
            }
            else -> return emptyList()
        }
        val dir = File(cacheDir, "incoming").apply { mkdirs() }
        val stamp = System.currentTimeMillis()
        val out = mutableListOf<String>()
        uris.forEachIndexed { i, uri ->
            try {
                val ext = when (contentResolver.getType(uri)) {
                    "image/png" -> "png"
                    "image/webp" -> "webp"
                    "image/heic", "image/heif" -> "heic"
                    else -> "jpg"
                }
                val file = File(dir, "shared_${stamp}_$i.$ext")
                contentResolver.openInputStream(uri)?.use { input ->
                    file.outputStream().use { input.copyTo(it) }
                }
                if (file.length() > 0) out.add(file.absolutePath)
            } catch (e: Exception) {
                // Skip unreadable items.
            }
        }
        return out
    }

    // ---------------------------------------------------------------- metadata

    private fun readMetadata(path: String): Map<String, Any?> {
        val exif = try { ExifInterface(path) } catch (e: Exception) { null }
        val tags = HashMap<String, String>()
        var lat: Double? = null
        var lng: Double? = null
        if (exif != null) {
            for (tag in TAGS) {
                val value = try { exif.getAttribute(tag) } catch (e: Exception) { null }
                if (!value.isNullOrBlank()) tags[tag] = value.trim().take(200)
            }
            val ll = try { exif.latLong } catch (e: Exception) { null }
            if (ll != null) {
                lat = ll[0]
                lng = ll[1]
            }
            if (exif.hasThumbnail()) tags["Thumbnail"] = "yes"
            try {
                val xmp = exif.getAttributeBytes(ExifInterface.TAG_XMP)
                if (xmp != null && xmp.isNotEmpty()) tags["XMP"] = "${xmp.size}"
            } catch (e: Exception) {}
        }
        return mapOf("tags" to tags, "lat" to lat, "lng" to lng)
    }

    // ---------------------------------------------------------------- decode / encode

    /** Decodes with the EXIF rotation applied, scaled so the longer side is at most [maxSide]. */
    private fun decode(path: String, maxSide: Int, config: Bitmap.Config): Bitmap {
        val source = ImageDecoder.createSource(File(path))
        val bmp = ImageDecoder.decodeBitmap(source) { decoder, info, _ ->
            decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
            decoder.isMutableRequired = true
            // Wide-gamut photos (Display P3 and others) are converted to sRGB, the color space
            // the cleaned file is written in. Without this their colors come out washed out.
            decoder.setTargetColorSpace(ColorSpace.get(ColorSpace.Named.SRGB))
            val w = info.size.width
            val h = info.size.height
            val longest = max(w, h)
            if (longest > maxSide) {
                val scale = maxSide.toDouble() / longest
                decoder.setTargetSize(max(1, (w * scale).roundToInt()), max(1, (h * scale).roundToInt()))
            }
        }
        if (bmp.config == config) return bmp
        val copy = bmp.copy(config, true)
        bmp.recycle()
        return copy
    }

    private fun loadImage(path: String, maxSide: Int): Map<String, Any> {
        val bmp = decode(path, maxSide, Bitmap.Config.ARGB_8888)
        val buffer = ByteBuffer.allocate(bmp.byteCount)
        bmp.copyPixelsToBuffer(buffer) // ARGB_8888 is stored as R,G,B,A bytes.
        val result = mapOf("width" to bmp.width, "height" to bmp.height, "rgba" to buffer.array())
        bmp.recycle()
        return result
    }

    /** Bitmap.compress writes pixels only: no EXIF, no GPS, no XMP, no thumbnail. */
    private fun encode(rgba: ByteArray, width: Int, height: Int, format: String, quality: Int): ByteArray {
        val bmp = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        bmp.copyPixelsFromBuffer(ByteBuffer.wrap(rgba))
        val out = ByteArrayOutputStream()
        val fmt = if (format == "png") Bitmap.CompressFormat.PNG else Bitmap.CompressFormat.JPEG
        bmp.compress(fmt, quality, out)
        bmp.recycle()
        return out.toByteArray()
    }

    // ---------------------------------------------------------------- faces

    /** Android's built-in face detector (no ML Kit, no Google services). Returns normalized rects. */
    private fun detectFaces(path: String): List<List<Double>> {
        var bmp = decode(path, 1280, Bitmap.Config.RGB_565)
        if (bmp.width % 2 != 0) {
            val even = Bitmap.createBitmap(bmp, 0, 0, bmp.width - 1, bmp.height)
            bmp.recycle()
            bmp = even.copy(Bitmap.Config.RGB_565, false)
        }
        val w = bmp.width.toDouble()
        val h = bmp.height.toDouble()
        val faces = arrayOfNulls<FaceDetector.Face>(MAX_FACES)
        val count = FaceDetector(bmp.width, bmp.height, MAX_FACES).findFaces(bmp, faces)
        val grayPhoto = isMostlyGray(bmp)
        val rects = mutableListOf<List<Double>>()
        val mid = android.graphics.PointF()
        for (i in 0 until count) {
            val f = faces[i] ?: continue
            if (f.confidence() < MIN_CONFIDENCE) continue
            f.getMidPoint(mid)
            val d = f.eyesDistance().toDouble()
            // Tiny "faces" are almost always texture (walls, leaves, fabric).
            if (d < max(w, h) * 0.012) continue
            if (!looksLikeFace(bmp, mid.x.toDouble(), mid.y.toDouble(), d, grayPhoto)) continue
            // The detector reports the point between the eyes; grow it to cover the whole head.
            val left = (mid.x - d * 1.4) / w
            val right = (mid.x + d * 1.4) / w
            val top = (mid.y - d * 1.6) / h
            val bottom = (mid.y + d * 2.1) / h
            rects.add(listOf(left.coerceIn(0.0, 1.0), top.coerceIn(0.0, 1.0),
                right.coerceIn(0.0, 1.0), bottom.coerceIn(0.0, 1.0)))
        }
        bmp.recycle()
        return rects
    }

    /**
     * Second check for a detector hit, on the area from the eyes down to the mouth:
     * it must have some detail (a plain wall does not) and, in a color photo, enough
     * skin-colored pixels (YCbCr skin range, works for light and dark skin).
     */
    private fun looksLikeFace(bmp: Bitmap, cx: Double, cy: Double, d: Double, grayPhoto: Boolean): Boolean {
        val l = (cx - d).toInt().coerceIn(0, bmp.width - 1)
        val r = (cx + d).toInt().coerceIn(0, bmp.width - 1)
        val t = (cy - d * 0.3).toInt().coerceIn(0, bmp.height - 1)
        val b = (cy + d * 1.5).toInt().coerceIn(0, bmp.height - 1)
        if (r <= l || b <= t) return false
        val step = max(1, (r - l) / 24)
        var n = 0
        var skin = 0
        var sum = 0.0
        var sumSq = 0.0
        var y = t
        while (y <= b) {
            var x = l
            while (x <= r) {
                val p = bmp.getPixel(x, y)
                val red = (p shr 16) and 0xFF
                val green = (p shr 8) and 0xFF
                val blue = p and 0xFF
                val luma = 0.299 * red + 0.587 * green + 0.114 * blue
                val cb = 128 - 0.168736 * red - 0.331264 * green + 0.5 * blue
                val cr = 128 + 0.5 * red - 0.418688 * green - 0.081312 * blue
                if (cb in 77.0..127.0 && cr in 133.0..173.0) skin++
                sum += luma
                sumSq += luma * luma
                n++
                x += step
            }
            y += step
        }
        if (n == 0) return false
        val mean = sum / n
        val std = kotlin.math.sqrt(max(0.0, sumSq / n - mean * mean))
        if (std < 8.0) return false
        return grayPhoto || skin.toDouble() / n >= 0.2
    }

    /** True for black-and-white (or nearly) photos, where the skin color check cannot work. */
    private fun isMostlyGray(bmp: Bitmap): Boolean {
        val step = max(1, max(bmp.width, bmp.height) / 64)
        var n = 0
        var colorful = 0
        var y = 0
        while (y < bmp.height) {
            var x = 0
            while (x < bmp.width) {
                val p = bmp.getPixel(x, y)
                val red = (p shr 16) and 0xFF
                val green = (p shr 8) and 0xFF
                val blue = p and 0xFF
                if (max(red, max(green, blue)) - minOf(red, green, blue) > 24) colorful++
                n++
                x += step
            }
            y += step
        }
        return n > 0 && colorful.toDouble() / n < 0.05
    }

    // ---------------------------------------------------------------- gallery

    /** Saves into Pictures/Photo Scrub. No storage permission is needed on Android 10+. */
    private fun saveToGallery(bytes: ByteArray, name: String, mime: String): Boolean {
        val values = ContentValues().apply {
            put(MediaStore.Images.Media.DISPLAY_NAME, name)
            put(MediaStore.Images.Media.MIME_TYPE, mime)
            put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Photo Scrub")
            put(MediaStore.Images.Media.IS_PENDING, 1)
        }
        val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
            ?: return false
        return try {
            contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                ?: throw IllegalStateException("no stream")
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            true
        } catch (e: Exception) {
            contentResolver.delete(uri, null, null)
            false
        }
    }

    companion object {
        private const val MAX_FACES = 16
        private const val MIN_CONFIDENCE = 0.5f

        private val TAGS = listOf(
            // Location
            ExifInterface.TAG_GPS_LATITUDE, ExifInterface.TAG_GPS_LONGITUDE,
            ExifInterface.TAG_GPS_ALTITUDE, ExifInterface.TAG_GPS_TIMESTAMP,
            ExifInterface.TAG_GPS_DATESTAMP, ExifInterface.TAG_GPS_IMG_DIRECTION,
            ExifInterface.TAG_GPS_SPEED, ExifInterface.TAG_GPS_PROCESSING_METHOD,
            ExifInterface.TAG_GPS_AREA_INFORMATION,
            // Device
            ExifInterface.TAG_MAKE, ExifInterface.TAG_MODEL, ExifInterface.TAG_SOFTWARE,
            ExifInterface.TAG_BODY_SERIAL_NUMBER, ExifInterface.TAG_LENS_MAKE,
            ExifInterface.TAG_LENS_MODEL, ExifInterface.TAG_LENS_SERIAL_NUMBER,
            ExifInterface.TAG_IMAGE_UNIQUE_ID,
            // Time
            ExifInterface.TAG_DATETIME, ExifInterface.TAG_DATETIME_ORIGINAL,
            ExifInterface.TAG_DATETIME_DIGITIZED, ExifInterface.TAG_OFFSET_TIME_ORIGINAL,
            ExifInterface.TAG_OFFSET_TIME,
            // Author
            ExifInterface.TAG_ARTIST, ExifInterface.TAG_COPYRIGHT,
            ExifInterface.TAG_CAMERA_OWNER_NAME, ExifInterface.TAG_IMAGE_DESCRIPTION,
            ExifInterface.TAG_USER_COMMENT, ExifInterface.TAG_MAKER_NOTE,
            // Camera settings
            ExifInterface.TAG_F_NUMBER, ExifInterface.TAG_EXPOSURE_TIME,
            ExifInterface.TAG_PHOTOGRAPHIC_SENSITIVITY, ExifInterface.TAG_FOCAL_LENGTH,
            ExifInterface.TAG_FOCAL_LENGTH_IN_35MM_FILM, ExifInterface.TAG_FLASH,
            ExifInterface.TAG_WHITE_BALANCE, ExifInterface.TAG_EXPOSURE_BIAS_VALUE,
            ExifInterface.TAG_METERING_MODE, ExifInterface.TAG_SCENE_CAPTURE_TYPE,
            // Other
            ExifInterface.TAG_ORIENTATION, ExifInterface.TAG_PIXEL_X_DIMENSION,
            ExifInterface.TAG_PIXEL_Y_DIMENSION, ExifInterface.TAG_COLOR_SPACE,
        )
    }
}
