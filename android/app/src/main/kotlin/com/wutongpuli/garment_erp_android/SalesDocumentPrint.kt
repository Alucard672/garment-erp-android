package com.wutongpuli.garment_erp_android

import android.app.Activity
import android.graphics.BitmapFactory
import android.graphics.Paint
import android.graphics.RectF
import android.os.Bundle
import android.os.CancellationSignal
import android.os.ParcelFileDescriptor
import android.print.PageRange
import android.print.PrintAttributes
import android.print.PrintDocumentAdapter
import android.print.PrintDocumentInfo
import android.print.PrintManager
import android.print.pdf.PrintedPdfDocument

internal class SalesDocumentPrint(
    private val activity: Activity,
    private val name: String,
    private val pages: List<ByteArray>,
) : PrintDocumentAdapter() {
    private var attributes = PrintAttributes.Builder().build()

    override fun onLayout(
        previous: PrintAttributes?,
        current: PrintAttributes,
        cancellation: CancellationSignal,
        callback: LayoutResultCallback,
        extras: Bundle?,
    ) {
        if (cancellation.isCanceled) {
            callback.onLayoutCancelled()
            return
        }
        attributes = current
        val info = PrintDocumentInfo.Builder(name)
            .setContentType(PrintDocumentInfo.CONTENT_TYPE_DOCUMENT)
            .setPageCount(pages.size)
            .build()
        callback.onLayoutFinished(info, previous != current)
    }

    override fun onWrite(
        requested: Array<PageRange>,
        destination: ParcelFileDescriptor,
        cancellation: CancellationSignal,
        callback: WriteResultCallback,
    ) {
        val layout = attributes
        Thread {
            try {
                val written = mutableListOf<PageRange>()
                ParcelFileDescriptor.AutoCloseOutputStream(destination).use { output ->
                    val pdf = PrintedPdfDocument(activity, layout)
                    try {
                        for ((index, image) in pages.withIndex()) {
                            if (cancellation.isCanceled) break
                            if (requested.none { index in it.start..it.end }) continue
                            val bitmap = requireNotNull(BitmapFactory.decodeByteArray(image, 0, image.size))
                            try {
                                val page = pdf.startPage(index)
                                try {
                                    val area = page.info.contentRect
                                    val scale = minOf(
                                        area.width() / bitmap.width.toFloat(),
                                        area.height() / bitmap.height.toFloat(),
                                    )
                                    val width = scale * bitmap.width
                                    val left = area.left + (area.width() - width) / 2
                                    val top = area.top.toFloat()
                                    val bounds = RectF(left, top, left + width, top + scale * bitmap.height)
                                    page.canvas.drawBitmap(bitmap, null, bounds, Paint(Paint.FILTER_BITMAP_FLAG))
                                } finally {
                                    pdf.finishPage(page)
                                }
                                written.add(PageRange(index, index))
                            } finally {
                                bitmap.recycle()
                            }
                        }
                        if (!cancellation.isCanceled) pdf.writeTo(output)
                    } finally {
                        pdf.close()
                    }
                }
                if (cancellation.isCanceled) callback.onWriteCancelled()
                else callback.onWriteFinished(written.toTypedArray())
            } catch (error: Exception) {
                if (cancellation.isCanceled) callback.onWriteCancelled()
                else callback.onWriteFailed("无法生成打印文档，请重试。")
            }
        }.start()
    }

    fun open() {
        val manager = requireNotNull(activity.getSystemService(PrintManager::class.java))
        manager.print(
            name, this, PrintAttributes.Builder().setMediaSize(PrintAttributes.MediaSize.ISO_A4).build(),
        )
    }
}
