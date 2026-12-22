package com.wutongpuli.garment_erp_android

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.net.Uri
import androidx.core.content.FileProvider
import com.tencent.mm.opensdk.modelmsg.SendMessageToWX
import com.tencent.mm.opensdk.modelmsg.WXMediaMessage
import com.tencent.mm.opensdk.modelmsg.WXWebpageObject
import com.tencent.mm.opensdk.openapi.IWXAPI
import com.tencent.mm.opensdk.openapi.WXAPIFactory
import com.wutongpuli.garment_erp_android.wxapi.WXEntryActivity
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.UUID
import java.util.concurrent.Executors

class DocumentImageProvider : FileProvider()

class WechatShare(private val activity: Activity) {
    private val writer = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null
    private var pendingCard: MethodChannel.Result? = null
    private val directory = File(activity.cacheDir, "document-share")

    private fun viewReport(call: MethodCall, result: MethodChannel.Result) {
        val data = call.argument<ByteArray>("data")
        val type = call.argument<String>("mime")
        val extension = when (type) {
            "application/pdf" -> "pdf"
            "application/vnd.openxmlformats-officedocument.wordprocessingml.document" -> "docx"
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" -> "xlsx"
            else -> return result.error("format", "不支持的文档", null)
        }
        if (data == null || data.isEmpty()) return result.error("empty", "文档为空", null)
        writer.execute {
            try {
                val reports = File(directory, "reports")
                reports.mkdirs()
                reports.listFiles()?.filter { it.lastModified() < System.currentTimeMillis() - 86400000L }
                    ?.forEach { it.delete() }
                val file = File(reports, "${UUID.randomUUID()}.$extension")
                file.writeBytes(data)
                val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.document-images", file)
                activity.runOnUiThread {
                    try {
                        activity.startActivity(Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(uri, type)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        })
                        result.success(null)
                    } catch (_: ActivityNotFoundException) {
                        result.error("reader", "未找到文档阅读器", null)
                    } catch (_: SecurityException) {
                        result.error("permission", "无法打开文档", null)
                    }
                }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("storage", "无法缓存文档", null) }
            }
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "viewReport") return viewReport(call, result)
        if (call.method == "isAssortmentShareConfigured") {
            result.success(WXEntryActivity.configuredAppId(activity.packageName) != null)
            return
        }
        if (call.method == "shareWorkbook") {
            shareWorkbook(call, result)
            return
        }
        if (call.method == "shareOutstandingImages") {
            shareOutstandingImages(call, result)
            return
        }
        if (call.method == "sendAssortmentLink" || call.method == "openAssortmentPage") {
            openAssortmentLink(call, result)
            return
        }
        if (call.method != "sendImages") {
            result.notImplemented()
            return
        }
        val label = "单据图片"
        if (pending != null) {
            result.error("busy", "已有单据正在分享。", null)
            return
        }
        val pages = call.argument<List<ByteArray>>("pages")
        if (pages.isNullOrEmpty() || pages.any { it.isEmpty() }) {
            result.error("invalid", "${label}为空。", null)
            return
        }
        val multiple = pages.size > 1
        val action = if (multiple) Intent.ACTION_SEND_MULTIPLE else Intent.ACTION_SEND
        val intent = Intent(action).setType("image/png").setPackage("com.tencent.mm")
        if (intent.resolveActivity(activity.packageManager) == null) {
            val installed = try {
                activity.packageManager.getApplicationInfo("com.tencent.mm", 0)
                true
            } catch (_: PackageManager.NameNotFoundException) {
                false
            }
            val message = if (!installed) "当前设备未安装微信。"
                else if (multiple) "当前微信版本无法接收多页图片，请更新微信后重试。"
                else "当前微信版本无法接收$label，请更新微信后重试。"
            result.error("unavailable", message, null)
            return
        }

        pending = result
        writer.execute {
            try {
                directory.mkdirs()
                val expiry = System.currentTimeMillis() - 24L * 60 * 60 * 1000
                directory.listFiles()?.filter { it.lastModified() < expiry }?.forEach { it.delete() }
                val uris = ArrayList<Uri>(pages.size)
                pages.forEachIndexed { index, bytes ->
                    val image = File.createTempFile("page-${index + 1}-", ".png", directory)
                    image.writeBytes(bytes)
                    uris += FileProvider.getUriForFile(activity, "${activity.packageName}.document-images", image)
                }
                val clips = ClipData.newUri(activity.contentResolver, label, uris.first())
                for (i in 1 until uris.size) clips.addItem(ClipData.Item(uris[i]))
                intent.clipData = clips
                intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                if (multiple) intent.putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
                else intent.putExtra(Intent.EXTRA_STREAM, uris.first())

                activity.runOnUiThread {
                    if (pending == null) return@runOnUiThread
                    try {
                        activity.startActivityForResult(intent, REQUEST)
                    } catch (_: ActivityNotFoundException) {
                        fail("unavailable", "微信分享入口不可用。")
                    } catch (_: SecurityException) {
                        fail("unavailable", "微信无法打开$label。")
                    }
                }
            } catch (_: IOException) {
                activity.runOnUiThread { fail("image", "无法写入$label，请检查可用空间。") }
            } catch (_: IllegalArgumentException) {
                activity.runOnUiThread { fail("image", "无法读取$label。") }
            }
        }
    }

    private fun openAssortmentLink(call: MethodCall, result: MethodChannel.Result) {
        val url = call.argument<String>("url")
        val uri = url?.let(Uri::parse)
        if (uri?.scheme != "https" || uri.host.isNullOrBlank() || uri.userInfo != null) {
            result.error("invalid", "货盘链接无效。", null)
            return
        }
        if (call.method == "openAssortmentPage") {
            try {
                activity.startActivity(Intent(Intent.ACTION_VIEW, uri))
                result.success(null)
            } catch (_: ActivityNotFoundException) {
                result.error("unavailable", "当前设备无法打开货盘网页。", null)
            } catch (_: SecurityException) {
                result.error("unavailable", "当前设备无法打开货盘网页。", null)
            }
            return
        }

        val appId = WXEntryActivity.configuredAppId(activity.packageName)
        if (appId == null) {
            result.error("not_configured", "当前安装包未配置匹配的微信开放平台移动应用，请用微信扫码。", null)
            return
        }
        if (pendingCard != null || pending != null) {
            result.error("busy", "正在准备分享，请稍候。", null)
            return
        }

        val image = call.argument<Any>("thumbnail") as? ByteArray
        val message = WXMediaMessage(WXWebpageObject(url)).apply {
            title = call.argument<String>("title")?.take(80) ?: "简上服饰 · 商品货盘"
            description = call.argument<String>("description")?.take(160)
        }
        pendingCard = result
        writer.execute {
            message.thumbData = image?.let { cardThumbnail(it) } ?: cardThumbnail(null)
            activity.runOnUiThread {
                if (pendingCard !== result) return@runOnUiThread
                pendingCard = null
                if (activity.isFinishing || activity.isDestroyed) {
                    result.error("closed", "分享已中断，请重新打开商品。", null)
                    return@runOnUiThread
                }
                sendCard(appId, message, result)
            }
        }
    }

    private fun cardThumbnail(image: ByteArray?): ByteArray? {
        try {
            val source = if (image == null) {
                BitmapFactory.decodeResource(activity.resources, R.mipmap.ic_launcher)
            } else {
                if (image.size !in 1..512 * 1024) return null
                val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeByteArray(image, 0, image.size, options)
                if (options.outWidth <= 0 || options.outHeight <= 0) return null
                options.inJustDecodeBounds = false
                options.inSampleSize = 1
                val longest = maxOf(options.outWidth, options.outHeight)
                while (longest / options.inSampleSize > THUMB_SIDE * 2) options.inSampleSize *= 2
                BitmapFactory.decodeByteArray(image, 0, image.size, options)
            } ?: return null

            val thumb = Bitmap.createBitmap(THUMB_SIDE, THUMB_SIDE, Bitmap.Config.ARGB_8888)
            try {
                val side = THUMB_SIDE.toFloat()
                val scale = side / maxOf(source.width, source.height)
                val x = (side - source.width * scale) / 2
                val y = (side - source.height * scale) / 2
                Canvas(thumb).apply {
                    drawColor(Color.WHITE)
                    drawBitmap(source, null, RectF(x, y, side - x, side - y), Paint(Paint.FILTER_BITMAP_FLAG))
                }
                val output = ByteArrayOutputStream()
                if (!thumb.compress(Bitmap.CompressFormat.JPEG, 85, output)) return null
                return if (output.size() in 1..32 * 1024) output.toByteArray() else null
            } finally {
                thumb.recycle()
                source.recycle()
            }
        } catch (_: RuntimeException) {
            // A missing or malformed cover must not block sharing the webpage.
            return null
        }
    }

    private fun sendCard(appId: String, message: WXMediaMessage, result: MethodChannel.Result) {
        var api: IWXAPI? = null
        try {
            api = WXAPIFactory.createWXAPI(activity, appId, true)
            if (!api.isWXAppInstalled) {
                result.error("unavailable", "当前设备未安装微信。", null)
                return
            }
            val request = SendMessageToWX.Req().apply {
                transaction = UUID.randomUUID().toString()
                this.message = message
                scene = SendMessageToWX.Req.WXSceneSession
            }
            if (api.registerApp(appId) && api.sendReq(request)) {
                // WeChat accepted the request. The employee still chooses a recipient.
                result.success(null)
            } else {
                result.error("wechat", "微信未接受卡片，请核对应用配置或更新微信后重试。", null)
            }
        } catch (_: RuntimeException) {
            result.error("wechat", "无法打开微信卡片，请重试。", null)
        } finally {
            api?.detach()
        }
    }

    private fun shareWorkbook(call: MethodCall, result: MethodChannel.Result) {
        val bytes = call.argument<ByteArray>("bytes")
        val name = call.argument<String>("name")
        if (bytes == null || bytes.isEmpty() || name.isNullOrBlank() ||
            name != File(name).name || !name.endsWith(".xlsx")) {
            result.error("invalid", "Excel 附件无效。", null)
            return
        }

        shareAttachments(
            listOf(name to bytes),
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            "Excel",
            result,
        )
    }

    private fun shareOutstandingImages(call: MethodCall, result: MethodChannel.Result) {
        val pages = call.argument<List<ByteArray>>("pages")
        if (pages.isNullOrEmpty() || pages.any { it.isEmpty() }) {
            result.error("invalid", "欠单图片为空。", null)
            return
        }
        val attachments = pages.mapIndexed { index, page ->
            val pageNumber = (index + 1).toString().padStart(2, '0')
            "欠单明细-$pageNumber.png" to page
        }
        shareAttachments(attachments, "image/png", "欠单图片", result)
    }

    private fun shareAttachments(
        attachments: List<Pair<String, ByteArray>>,
        mime: String,
        label: String,
        result: MethodChannel.Result,
    ) {
        if (pending != null) {
            result.error("busy", "已有附件正在分享。", null)
            return
        }
        pending = result
        writer.execute {
            try {
                val cache = File(directory, "outstanding")
                cache.mkdirs()
                val expiry = System.currentTimeMillis() - 24L * 60 * 60 * 1000
                cache.listFiles()?.filter { it.lastModified() < expiry }?.forEach { it.deleteRecursively() }
                val export = File(cache, "share-${UUID.randomUUID()}")
                if (!export.mkdir()) throw IOException("Unable to create share cache directory")
                val uris = ArrayList<Uri>(attachments.size)
                for ((name, bytes) in attachments) {
                    val attachment = File(export, name)
                    attachment.writeBytes(bytes)
                    uris += FileProvider.getUriForFile(activity, "${activity.packageName}.document-images", attachment)
                }
                val multiple = uris.size > 1
                val action = if (multiple) Intent.ACTION_SEND_MULTIPLE else Intent.ACTION_SEND
                val share = Intent(action).setType(mime).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                val clips = ClipData.newUri(activity.contentResolver, attachments.first().first, uris.first())
                for (uri in uris.drop(1)) clips.addItem(ClipData.Item(uri))
                share.clipData = clips
                if (multiple) share.putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
                else share.putExtra(Intent.EXTRA_STREAM, uris.first())

                activity.runOnUiThread {
                    if (pending == null) return@runOnUiThread
                    try {
                        activity.startActivityForResult(Intent.createChooser(share, "分享欠单明细"), REQUEST)
                    } catch (_: ActivityNotFoundException) {
                        fail("unavailable", "系统分享入口不可用。")
                    } catch (_: SecurityException) {
                        fail("unavailable", "系统无法读取${label}附件。")
                    }
                }
            } catch (_: IOException) {
                activity.runOnUiThread { fail("attachment", "无法写入${label}，请检查可用空间。") }
            } catch (_: IllegalArgumentException) {
                activity.runOnUiThread { fail("attachment", "无法读取${label}附件。") }
            }
        }
    }

    fun returned() {
        val result = pending
        pending = null
        // The receiver's result code is not a delivery receipt.
        result?.success(null)
    }

    fun close() {
        fail("closed", "分享已中断，请重新选择单据。")
        pendingCard?.error("closed", "分享已中断，请重新打开商品。", null)
        pendingCard = null
        writer.shutdown()
    }

    private fun fail(code: String, message: String) {
        val result = pending
        pending = null
        result?.error(code, message, null)
    }

    companion object {
        const val REQUEST = 6304
        private const val THUMB_SIDE = 120
    }
}
