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
    /** Unique across sends, so a later SMS never reuses an earlier one's PendingIntent. */
    private var nextRequestCode = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Sends the SOS SMS straight from the phone's SIM (no SMS app, no Send tap).
        // "send" replies with how many recipients the carrier actually accepted, so the
        // app can fall back to the SMS app when sending fails. "sendEach" replies with
        // the result for every recipient: "sent", "failed:<code>" or "timeout".
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "aran/sos_sms")
            .setMethodCallHandler { call, result ->
                if (call.method != "send" && call.method != "sendEach") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val recipients = call.argument<List<String>>("recipients").orEmpty()
                    .filter { it.isNotBlank() }
                    .distinct()
                val message = call.argument<String>("message").orEmpty()
                if (checkSelfPermission(Manifest.permission.SEND_SMS) != PackageManager.PERMISSION_GRANTED) {
                    result.error("permission", "SEND_SMS permission not granted", null)
                    return@setMethodCallHandler
                }
                try {
                    sendEach(recipients, message) { statuses ->
                        if (call.method == "send") {
                            result.success(statuses.values.count { it == "sent" })
                        } else {
                            result.success(statuses)
                        }
                    }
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

    /**
     * Sends to every recipient and reports each one (30 s timeout): "sent" when the
     * carrier accepted every part, "failed:<SmsManager result code>", or "timeout"
     * when not every part was confirmed in time. "sent" does not mean delivered.
     */
    private fun sendEach(recipients: List<String>, message: String, done: (Map<String, String>) -> Unit) {
        if (recipients.isEmpty()) { done(emptyMap()); return }
        val sms = smsManager()
        val action = "$packageName.SOS_SMS_SENT"
        val batch = System.nanoTime().toString()
        val partsLeft = mutableMapOf<String, Int>()
        val failures = mutableMapOf<String, String>()
        var finished = false
        lateinit var receiver: BroadcastReceiver

        fun finish() {
            if (finished) return
            finished = true
            try { unregisterReceiver(receiver) } catch (_: Exception) {}
            // A recipient whose parts were not all confirmed counts as not sent.
            done(recipients.associateWith { to ->
                failures[to] ?: if ((partsLeft[to] ?: 0) > 0) "timeout" else "sent"
            })
        }

        receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.getStringExtra("batch") != batch) return
                val to = intent.getStringExtra("to") ?: return
                if (resultCode != Activity.RESULT_OK && to !in failures) failures[to] = "failed:$resultCode"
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

        for (to in recipients) {
            try {
                val parts = sms.divideMessage(message)
                partsLeft[to] = parts.size
                val sentIntents = ArrayList<PendingIntent>()
                for (i in parts.indices) {
                    val intent = Intent(action).setPackage(packageName)
                        .putExtra("to", to)
                        .putExtra("batch", batch)
                    sentIntents.add(
                        PendingIntent.getBroadcast(
                            this, nextRequestCode++, intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
                }
                sms.sendMultipartTextMessage(to, null, parts, sentIntents, null)
            } catch (_: Exception) {
                // This recipient failed before reaching the carrier; still try the others.
                partsLeft[to] = 0
                failures[to] = "failed:exception"
            }
        }
        if (partsLeft.values.all { it <= 0 }) {
            finish()
        } else {
            Handler(Looper.getMainLooper()).postDelayed({ finish() }, 30_000)
        }
    }
}
