package com.daftar.daftari

import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.view.WindowManager
import android.content.Intent
import android.net.Uri
import androidx.core.content.FileProvider
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "daftari/app_lock",
        ).setMethodCallHandler { call, result ->
            if (call.method == "setSecureWindow") {
                val enabled = call.argument<Boolean>("enabled") ?: false
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            } else {
                result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "daftari/whatsapp_share",
        ).setMethodCallHandler { call, result ->
            if (call.method != "shareToChat") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            try {
                val phone = call.argument<String>("phoneDigits") ?: ""
                val text = call.argument<String>("text") ?: ""
                val filePath = call.argument<String>("filePath") ?: ""
                val preferredPackage = call.argument<String>("preferredPackage")
                val mimeType = call.argument<String>("mimeType") ?: "application/pdf"
                val packages = listOf("com.whatsapp", "com.whatsapp.w4b")
                val packageName = preferredPackage?.takeIf { packages.contains(it) }
                    ?: packages.firstOrNull { packageManager.getLaunchIntentForPackage(it) != null }
                if (packageName == null) {
                    result.success("whatsapp_not_installed")
                    return@setMethodCallHandler
                }
                val file = File(filePath)
                val uri: Uri = FileProvider.getUriForFile(
                    this,
                    "${applicationContext.packageName}.daftari_share",
                    file,
                )
                val intent = Intent(Intent.ACTION_SEND).apply {
                    setPackage(packageName)
                    type = mimeType
                    putExtra(Intent.EXTRA_STREAM, uri)
                    putExtra(Intent.EXTRA_TEXT, text)
                    putExtra("jid", "$phone@s.whatsapp.net")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                startActivity(intent)
                result.success("ok")
            } catch (error: Exception) {
                result.success("error")
            }
        }
    }
}