package com.wutongpuli.garment_erp_android

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.concurrent.Executors

class ProductionImageExport(private val activity: Activity) {
    private data class Pending(val bytes: ByteArray, val result: MethodChannel.Result)

    private val writer = Executors.newSingleThreadExecutor()
    private var pending: Pending? = null

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "savePng") {
            result.notImplemented()
            return
        }
        if (pending != null) {
            result.error("busy", "已有图片正在保存。", null)
            return
        }
        val name = call.argument<String>("name")
        val bytes = call.argument<ByteArray>("bytes")
        if (name.isNullOrBlank() || (bytes == null || bytes.isEmpty())) {
            result.error("invalid", "没有可保存的工艺单图片。", null)
            return
        }

        pending = Pending(bytes, result)
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("image/png")
            .putExtra(Intent.EXTRA_TITLE, name)
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (_: ActivityNotFoundException) {
            fail("picker", "系统文件保存界面不可用。")
        } catch (_: SecurityException) {
            fail("picker", "无法打开系统文件保存界面。")
        }
    }

    fun returned(resultCode: Int, data: Intent?) {
        val request = pending ?: return
        if (resultCode != Activity.RESULT_OK) {
            pending = null
            request.result.success(false)
            return
        }
        val target = data?.data
        if (target == null) {
            fail("destination", "系统没有返回保存位置，请重试。")
            return
        }

        val resolver = activity.contentResolver
        writer.execute {
            try {
                val output = resolver.openOutputStream(target, "w")
                    ?: throw IOException("Cannot open export")
                output.use { it.write(request.bytes) }
                activity.runOnUiThread {
                    if (pending !== request) return@runOnUiThread
                    pending = null
                    request.result.success(true)
                }
            } catch (_: Exception) {
                // ACTION_CREATE_DOCUMENT creates a new destination, even for a repeated filename.
                runCatching { DocumentsContract.deleteDocument(resolver, target) }
                activity.runOnUiThread {
                    if (pending === request) fail("write", "无法保存工艺单图片，请检查存储空间后重试。")
                }
            }
        }
    }

    fun close() {
        fail("closed", "保存已中断，请重试。")
        writer.shutdown()
    }

    private fun fail(code: String, message: String) {
        val request = pending
        pending = null
        request?.result?.error(code, message, null)
    }

    companion object {
        const val REQUEST = 6305
    }
}
