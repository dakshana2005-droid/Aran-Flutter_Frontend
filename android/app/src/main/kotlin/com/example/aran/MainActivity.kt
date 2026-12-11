package com.example.aran

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Sends the SOS SMS straight from the phone's SIM (no SMS app, no Send tap).
        // The SEND_SMS permission is requested from Dart before this is called.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aran/sos_sms")
            .setMethodCallHandler { call, result ->
                if (call.method != "send") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val recipients = call.argument<List<String>>("recipients").orEmpty()
                val message = call.argument<String>("message").orEmpty()
                if (checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                    result.error("permission", "SEND_SMS permission not granted", null)
                    return@setMethodCallHandler
                }
                try {
                    val sms = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        getSystemService(SmsManager::class.java)
                    } else {
                        @Suppress("DEPRECATION") SmsManager.getDefault()
                    }
                    var sent = 0
                    for (to in recipients) {
                        if (to.isBlank()) continue
                        val parts = sms.divideMessage(message)
                        sms.sendMultipartTextMessage(to, null, parts, null, null)
                        sent++
                    }
                    result.success(sent)
                } catch (error: Exception) {
                    result.error("send_failed", error.message, null)
                }
            }
    }
}
