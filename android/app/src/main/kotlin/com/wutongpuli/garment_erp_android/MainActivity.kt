package com.wutongpuli.garment_erp_android

import android.content.Intent
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var certificatePicker: CustomerCertificatePicker? = null
    private var preview: ReportPreview? = null
    private var share: WechatShare? = null
    private var productionExport: ProductionImageExport? = null

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) {
            val controller = WindowCompat.getInsetsController(window, window.decorView)
            controller.systemBarsBehavior =
                WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            controller.hide(WindowInsetsCompat.Type.systemBars())
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        preview = ReportPreview(cacheDir)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/report_preview")
            .setMethodCallHandler(preview)
        val wechat = WechatShare(this)
        share = wechat
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/document_share")
            .setMethodCallHandler(wechat::handle)
        val imageExport = ProductionImageExport(this)
        productionExport = imageExport
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/production_image_export")
            .setMethodCallHandler(imageExport::handle)
        val picker = CustomerCertificatePicker(this)
        certificatePicker = picker
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CustomerCertificatePicker.CHANNEL)
            .setMethodCallHandler(picker::handle)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/document_print")
            .setMethodCallHandler { call, result ->
                if (call.method != "print") {
                    result.notImplemented()
                } else {
                    val pages = call.argument<List<ByteArray>>("pages")
                    val code = call.argument<String>("code")
                    if (pages.isNullOrEmpty() || code.isNullOrBlank()) {
                        result.error("invalid_print", "没有可打印的单据。", null)
                    } else {
                        try {
                            SalesDocumentPrint(this, code, pages).open()
                            result.success(null)
                        } catch (error: RuntimeException) {
                            result.error("print_unavailable", "无法打开系统打印。", null)
                        }
                    }
                }
            }
        val updates = AppUpdates(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/app_updates")
            .setMethodCallHandler(updates::handle)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == CustomerCertificatePicker.REQUEST) certificatePicker?.returned(resultCode, data)
        if (requestCode == WechatShare.REQUEST) share?.returned()
        if (requestCode == ProductionImageExport.REQUEST) productionExport?.returned(resultCode, data)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == CustomerCertificatePicker.CAMERA_PERMISSION) certificatePicker?.cameraReady()
        if (requestCode == CustomerCertificatePicker.PHOTOS_PERMISSION) certificatePicker?.permissionReturned()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/document_share")
            .setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/report_preview")
            .setMethodCallHandler(null)
        preview?.close()
        preview = null
        share?.close()
        share = null
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/production_image_export")
            .setMethodCallHandler(null)
        productionExport?.close()
        productionExport = null
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CustomerCertificatePicker.CHANNEL)
            .setMethodCallHandler(null)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "garment_erp/document_print")
            .setMethodCallHandler(null)
        certificatePicker?.close()
        certificatePicker = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
