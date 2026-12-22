package com.wutongpuli.garment_erp_android

import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.pdf.PdfRenderer
import android.os.Handler
import android.os.Looper
import android.os.ParcelFileDescriptor
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.roundToInt
import kotlin.math.sqrt

/** All access to each renderer, including disposal, is serialized off the UI thread. */
class ReportPreview(private val cacheDir: File) : MethodChannel.MethodCallHandler {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val documents = mutableMapOf<String, PdfRenderer>()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val id = call.argument<String>("id") ?: return result.error("id", "缺少预览编号", null)
        worker.execute {
            try {
                val answer: Any? = when (call.method) {
                    "open" -> {
                        val pdf = open(requireNotNull(call.argument<ByteArray>("data")))
                        documents.put(id, pdf)?.close()
                        pdf.pageCount
                    }
                    "page" -> requireNotNull(documents[id]).openPage(
                        requireNotNull(call.argument<Int>("page"))
                    ).use { render(it) }
                    "close" -> {
                        documents.remove(id)?.close()
                        null
                    }
                    else -> {
                        main.post { result.notImplemented() }
                        return@execute
                    }
                }
                main.post { result.success(answer) }
            } catch (_: Exception) {
                main.post { result.error("preview", "PDF 无法预览", null) }
            }
        }
    }

    private fun open(data: ByteArray): PdfRenderer {
        val file = File.createTempFile("report-", ".pdf", cacheDir)
        try {
            file.writeBytes(data)
            val fd = ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)
            return try {
                PdfRenderer(fd)
            } catch (error: Exception) {
                fd.close()
                throw error
            }
        } finally {
            // PdfRenderer owns the descriptor until close. No named copy is needed.
            file.delete()
        }
    }

    private fun render(page: PdfRenderer.Page): ByteArray {
        val width = page.width.toDouble()
        val height = page.height.toDouble()
        require(width > 0 && height > 0)
        val scale = minOf(2048 / width, 3200 / height, sqrt(5000000 / (width * height)))
        val bitmap = Bitmap.createBitmap((width * scale).roundToInt().coerceAtLeast(1),
            (height * scale).roundToInt().coerceAtLeast(1), Bitmap.Config.ARGB_8888)
        return try {
            bitmap.eraseColor(Color.WHITE)
            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            val output = ByteArrayOutputStream()
            check(bitmap.compress(Bitmap.CompressFormat.JPEG, 92, output))
            output.toByteArray()
        } finally {
            bitmap.recycle()
        }
    }

    fun close() {
        worker.execute {
            documents.values.forEach { it.close() }
            documents.clear()
        }
        worker.shutdown()
    }
}
