package com.wutongpuli.garment_erp_android

import android.Manifest.permission
import androidx.core.content.FileProvider
import java.io.File
import android.app.Activity
import android.content.ContentUris
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.util.Size
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.concurrent.Executors

internal class CustomerCertificatePicker(private val activity: Activity) {
    companion object {
        const val CAMERA_PERMISSION = 4046
        const val REQUEST = 4042
        const val PHOTOS_PERMISSION = 4043
        private const val PAGE_SIZE = 36
        private const val THUMBNAIL_SIZE = 240
        const val CHANNEL = "garment_erp/customer_certificate"
        // Keep three Base64 photos plus the form below the gateway request limit.
        private const val MAX_BYTES = 240 * 1024
        private const val MAX_SIDE = 1600
    }

    private var pending: MethodChannel.Result? = null
    private var pendingPermission: MethodChannel.Result? = null
    private val worker = Executors.newFixedThreadPool(2)
    private val images = MediaStore.Images.Media.EXTERNAL_CONTENT_URI

    private var captureFile: File? = null

    private fun capture(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "正在选取图片。", null)
            return
        }
        pending = result
        if (activity.checkSelfPermission(permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            activity.requestPermissions(arrayOf(permission.CAMERA), CAMERA_PERMISSION)
        } else cameraReady()
    }

    fun cameraReady() {
        val result = pending ?: return
        if (activity.checkSelfPermission(permission.CAMERA) != PackageManager.PERMISSION_GRANTED) {
            pending = null
            result.error("camera_denied", "请允许相机权限，或从相册选择照片。", null)
            return
        }
        try {
            val dir = File(activity.cacheDir, "step-camera").apply { mkdirs() }
            val file = File.createTempFile("sample", ".jpg", dir)
            captureFile = file
            val target = FileProvider.getUriForFile(activity, activity.packageName + ".document-images", file)
            val camera = Intent(MediaStore.ACTION_IMAGE_CAPTURE)
                .putExtra(MediaStore.EXTRA_OUTPUT, target)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            activity.startActivityForResult(camera, REQUEST)
        } catch (error: Exception) {
            captureFile?.delete()
            captureFile = null
            pending = null
            result.error("camera_missing", "无法打开相机，请从相册选择照片。", null)
        }
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "capture" -> capture(result)
            "browseFiles" -> open(result)
            "requestPhotos" -> requestPhotos(result)
            "listPhotos" -> background(result, "无法读取相册，请重试。") {
                listPhotos(call.argument<Int>("offset") ?: 0)
            }
            "thumbnail", "readPhoto" -> {
                val id = call.argument<Number>("id")?.toLong()
                if (id == null || id < 1) {
                    result.error("invalid_photo", "找不到这张照片。", null)
                    return
                }
                val uri = ContentUris.withAppendedId(images, id)
                background(result, "无法读取照片，请重新选择。") {
                    if (call.method == "thumbnail") thumbnail(uri) else encode(uri)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun primaryPermission() = if (Build.VERSION.SDK_INT >= 33) {
        permission.READ_MEDIA_IMAGES
    } else {
        permission.READ_EXTERNAL_STORAGE
    }

    private fun access(): String {
        if (activity.checkSelfPermission(primaryPermission()) == PackageManager.PERMISSION_GRANTED) return "full"
        if (Build.VERSION.SDK_INT >= 34 && activity.checkSelfPermission(
                permission.READ_MEDIA_VISUAL_USER_SELECTED,
            ) == PackageManager.PERMISSION_GRANTED
        ) return "partial"
        return "none"
    }

    private fun requestPhotos(result: MethodChannel.Result) {
        if (pendingPermission != null) {
            result.error("busy", "正在等待相册授权。", null)
            return
        }
        if (access() == "full") {
            result.success(null)
            return
        }
        val permissions = if (Build.VERSION.SDK_INT >= 34) {
            arrayOf(primaryPermission(), permission.READ_MEDIA_VISUAL_USER_SELECTED)
        } else {
            arrayOf(primaryPermission())
        }
        pendingPermission = result
        activity.requestPermissions(permissions, PHOTOS_PERMISSION)
    }

    fun permissionReturned() {
        val result = pendingPermission
        pendingPermission = null
        result?.success(null)
    }

    private fun listPhotos(offset: Int): Map<String, Any> {
        val access = access()
        val photos = mutableListOf<Map<String, Any>>()
        var hasMore = false
        if (access != "none") {
            val id = MediaStore.Images.Media._ID
            val name = MediaStore.Images.Media.DISPLAY_NAME
            val added = MediaStore.Images.Media.DATE_ADDED
            activity.contentResolver.query(
                images, arrayOf(id, name), null, null, "$added DESC, $id DESC",
            )?.use { cursor ->
                if (cursor.moveToPosition(offset.coerceAtLeast(0))) {
                    do {
                        photos.add(mapOf("id" to cursor.getLong(0), "name" to (cursor.getString(1) ?: "")))
                    } while (photos.size < PAGE_SIZE && cursor.moveToNext())
                    hasMore = photos.size == PAGE_SIZE && cursor.moveToNext()
                }
            }
        }
        return mapOf("access" to access, "photos" to photos, "hasMore" to hasMore)
    }

    private fun thumbnail(uri: Uri): ByteArray {
        if (Build.VERSION.SDK_INT < 29) return encode(uri, THUMBNAIL_SIZE)
        val bitmap = activity.contentResolver.loadThumbnail(uri, Size(THUMBNAIL_SIZE, THUMBNAIL_SIZE), null)
        try {
            return ByteArrayOutputStream().also { output ->
                check(bitmap.compress(Bitmap.CompressFormat.JPEG, 76, output))
            }.toByteArray()
        } finally {
            bitmap.recycle()
        }
    }

    private fun background(result: MethodChannel.Result, message: String, action: () -> Any) {
        worker.execute {
            val value = runCatching(action)
            activity.runOnUiThread {
                value.fold(result::success) { result.error("photo_unavailable", message, null) }
            }
        }
    }

    private fun open(result: MethodChannel.Result) {
        if (pending != null) {
            result.error("busy", "正在选取图片。", null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType("image/*")
        pending = result
        try {
            activity.startActivityForResult(intent, REQUEST)
        } catch (error: android.content.ActivityNotFoundException) {
            pending = null
            result.error("picker_unavailable", "找不到系统图片选择器。", null)
        }
    }

    fun returned(resultCode: Int, data: Intent?) {
        val result = pending ?: return
        val file = captureFile
        captureFile = null
        val uri = if (file == null) data?.data else Uri.fromFile(file)
        if (resultCode != Activity.RESULT_OK || uri == null) {
            file?.delete()
            pending = null
            result.success(null)
            return
        }
        worker.execute {
            val jpeg = runCatching { encode(uri) }.getOrNull()
            file?.delete()
            activity.runOnUiThread {
                if (pending !== result) return@runOnUiThread
                pending = null
                if (jpeg == null) result.error("image_read_failed", "无法读取图片，请更换一张。", null)
                else result.success(jpeg)
            }
        }
    }

    private fun encode(uri: Uri, maxSide: Int = MAX_SIDE): ByteArray {
        val resolver = activity.contentResolver
        val bitmap = if (Build.VERSION.SDK_INT >= 28) {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val scale = minOf(1.0, maxSide.toDouble() / maxOf(info.size.width, info.size.height))
                decoder.setTargetSize(
                    (info.size.width * scale).toInt().coerceAtLeast(1),
                    (info.size.height * scale).toInt().coerceAtLeast(1),
                )
            }
        } else {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            resolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
            require(bounds.outWidth > 0 && bounds.outHeight > 0)
            val sample = BitmapFactory.Options().apply {
                inSampleSize = 1
                while (maxOf(bounds.outWidth, bounds.outHeight) / inSampleSize > maxSide) {
                    inSampleSize *= 2
                }
            }
            requireNotNull(resolver.openInputStream(uri)?.use {
                BitmapFactory.decodeStream(it, null, sample)
            })
        }
        try {
            val output = ByteArrayOutputStream()
            for (quality in listOf(88, 76, 64, 52, 40, 28)) {
                output.reset()
                check(bitmap.compress(Bitmap.CompressFormat.JPEG, quality, output))
                if (output.size() <= MAX_BYTES) return output.toByteArray()
            }
            error("Image exceeds the upload limit")
        } finally {
            bitmap.recycle()
        }
    }

    fun close() {
        pending?.success(null)
        pending = null
        permissionReturned()
        worker.shutdownNow()
    }
}
