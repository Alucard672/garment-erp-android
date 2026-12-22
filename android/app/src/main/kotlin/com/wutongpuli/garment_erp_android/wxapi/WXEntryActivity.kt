package com.wutongpuli.garment_erp_android.wxapi

import android.app.Activity
import android.content.Intent
import android.os.Bundle
import android.widget.Toast
import com.tencent.mm.opensdk.modelbase.BaseReq
import com.tencent.mm.opensdk.modelbase.BaseResp
import com.tencent.mm.opensdk.modelmsg.SendMessageToWX
import com.tencent.mm.opensdk.openapi.IWXAPI
import com.tencent.mm.opensdk.openapi.IWXAPIEventHandler
import com.tencent.mm.opensdk.openapi.WXAPIFactory
import com.wutongpuli.garment_erp_android.BuildConfig

class WXEntryActivity : Activity(), IWXAPIEventHandler {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        handleCallback(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleCallback(intent)
    }

    private fun handleCallback(callback: Intent) {
        var api: IWXAPI? = null
        try {
            val appId = configuredAppId(packageName) ?: return
            api = WXAPIFactory.createWXAPI(this, appId, true)
            api.handleIntent(callback, this)
        } catch (_: RuntimeException) {
            // This exported entry point can also receive malformed intents.
        } finally {
            api?.detach()
            finish()
        }
    }

    override fun onReq(request: BaseReq) = Unit

    override fun onResp(response: BaseResp) {
        if (response !is SendMessageToWX.Resp) return
        val notice = when (response.errCode) {
            BaseResp.ErrCode.ERR_OK -> return
            BaseResp.ErrCode.ERR_USER_CANCEL -> "已取消微信分享。"
            BaseResp.ErrCode.ERR_AUTH_DENIED -> "微信未授权分享，请核对移动应用的包名和签名。"
            BaseResp.ErrCode.ERR_UNSUPPORT -> "当前微信版本不支持分享卡片，请更新微信或扫码。"
            else -> "微信分享未完成，请重试或扫码。"
        }
        Toast.makeText(applicationContext, notice, Toast.LENGTH_LONG).show()
    }

    companion object {
        // A preview APK with an applicationId suffix has no matching callback.
        fun configuredAppId(packageName: String): String? =
            BuildConfig.ERP_WECHAT_APP_ID.takeIf {
                it.isNotBlank() && WXEntryActivity::class.java.name == "$packageName.wxapi.WXEntryActivity"
            }
    }
}
