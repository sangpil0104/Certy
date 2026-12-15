package app.certy.certy

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.pdf.PdfRenderer
import android.net.Uri
import android.os.Build
import android.os.ParcelFileDescriptor
import com.google.android.gms.tasks.Tasks
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.text.TextRecognition
import com.google.mlkit.vision.text.korean.KoreanTextRecognizerOptions
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.certy/scan")
        channel.setMethodCallHandler { call, result ->
            if (call.method != "recognize") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            val path = call.argument<String>("path")
            val pdf = call.argument<Boolean>("pdf") == true
            if (path == null) {
                result.error("invalid", null, null)
                return@setMethodCallHandler
            }
            thread(name = "Certy-OCR") {
                val file = File(path)
                try {
                    val source = sourceImage(file, pdf)
                    val reader = TextRecognition.getClient(
                        KoreanTextRecognizerOptions.Builder().build()
                    )
                    val text = try {
                        Tasks.await(reader.process(source)).text
                    } finally {
                        reader.close()
                    }
                    runOnUiThread { result.success(text) }
                } catch (_: Exception) {
                    runOnUiThread { result.error("unreadable", null, null) }
                } finally {
                    // file_selector creates a private, one-file cache directory.
                    // Never delete a document outside that temporary directory.
                    runCatching {
                        val folder = file.canonicalFile.parentFile
                        if (folder != null && folder.parentFile == cacheDir.canonicalFile &&
                            folder.name.matches(Regex("[0-9a-fA-F-]{36}"))) {
                            file.delete()
                            folder.delete()
                        }
                    }
                }
            }
        }
    }

    private fun sourceImage(file: File, pdf: Boolean): InputImage {
        if (pdf) {
            ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY).use { fd ->
                PdfRenderer(fd).use { document ->
                    document.openPage(0).use { page ->
                        val scale = 2400.0 / maxOf(page.width, page.height)
                        val bitmap = Bitmap.createBitmap(
                            (page.width * scale).roundToInt(), (page.height * scale).roundToInt(),
                            Bitmap.Config.ARGB_8888
                        )
                        bitmap.eraseColor(Color.WHITE)
                        page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
                        return InputImage.fromBitmap(bitmap, 0)
                    }
                }
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val bitmap = ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val size = info.size
                val scale = 2400.0 / maxOf(size.width, size.height)
                if (scale < 1.0) {
                    decoder.setTargetSize(
                        (size.width * scale).roundToInt(), (size.height * scale).roundToInt()
                    )
                }
            }
            return InputImage.fromBitmap(bitmap, 0)
        }
        return InputImage.fromFilePath(this, Uri.fromFile(file))
    }
}
