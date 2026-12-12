package com.example.aran

import android.Manifest
import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.telephony.SmsManager
import android.telephony.SubscriptionManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Sends the SOS SMS straight from the phone's SIM (no SMS app, no Send tap).
        // Replies with how many recipients the carrier actually accepted, so the app
        // can fall back to the SMS app when sending fails.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aran/sos_sms")
            .setMethodCallHandler { call, result ->
                if (call.method != "send") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val recipients = call.argument<List<String>>("recipients").orEmpty().filter { it.isNotBlank() }
                val message = call.argument<String>("message").orEmpty()
                if (checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                    result.error("permission", "SEND_SMS permission not granted", null)
                    return@setMethodCallHandler
                }
                try {
                    sendAll(recipients, message) { accepted -> result.success(accepted) }
                } catch (error: Exception) {
                    result.error("send_failed", error.message, null)
                }
            }
    }

    /** Dual-SIM phones: use the SIM chosen for SMS in the phone settings. */
    private fun smsManager(): SmsManager {
        val subId = SubscriptionManager.getDefaultSmsSubscriptionId()
        val valid = subId != SubscriptionManager.INVALID_SUBSCRIPTION_ID
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val base = getSystemService(SmsManager::class.java)
            if (valid) base.createForSubscriptionId(subId) else base
        } else {
            @Suppress("DEPRECATION")
            if (valid) SmsManager.getSmsManagerForSubscriptionId(subId) else SmsManager.getDefault()
        }
    }

    /** Sends to every recipient and reports how many the carrier accepted (30 s timeout). */
    private fun sendAll(recipients: List<String>, message: String, done: (Int) -> Unit) {
        if (recipients.isEmpty()) { done(0); return }
        val sms = smsManager()
        val action = "$packageName.SOS_SMS_SENT"
        val partsLeft = mutableMapOf<String, Int>()
        val failed = mutableSetOf<String>()
        var finished = false
        lateinit var receiver: BroadcastReceiver

        fun finish() {
            if (finished) return
            finished = true
            try { unregisterReceiver(receiver) } catch (_: Exception) {}
            // A recipient whose parts were not all confirmed counts as not sent.
            failed.addAll(partsLeft.filterValues { it > 0 }.keys)
            done(recipients.size - failed.size)
        }

        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                val to = intent.getStringExtra("to") ?: return
                if (resultCode != Activity.RESULT_OK) failed.add(to)
                partsLeft[to] = (partsLeft[to] ?: 1) - 1
                if (partsLeft.values.all { it <= 0 }) finish()
            }
        }
        val filter = IntentFilter(action)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(receiver, filter)
        }

        var requestCode = 0
        for (to in recipients) {
            val parts = sms.divideMessage(message)
            partsLeft[to] = parts.size
            val sentIntents = ArrayList<PendingIntent>()
            for (i in parts.indices) {
                val intent = Intent(action).setPackage(packageName).putExtra("to", to)
                sentIntents.add(
                    PendingIntent.getBroadcast(
                        this, requestCode++, intent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    ),
                )
            }
            sms.sendMultipartTextMessage(to, null, parts, sentIntents, null)
        }
        Handler(Looper.getMainLooper()).postDelayed({ finish() }, 30_000)
    }
}
