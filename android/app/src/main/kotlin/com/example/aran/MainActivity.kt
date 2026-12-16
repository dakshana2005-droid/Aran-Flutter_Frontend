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
     * Sends the same SOS to every recipient and reports each one: "sent" when the
     * carrier accepted every part, "failed:<SmsManager result code>", or "timeout"
     * when not every part was confirmed within 30 s. "sent" does not mean delivered.
     *
     * The phone's modem sends one SMS at a time. Handing it several multipart SMS at
     * once made the later recipients fail with a generic error, so each recipient is
     * sent the moment the previous one is accepted (no fixed delay: all go out within
     * seconds), and a transient failure is retried once after a short pause.
     */
    private fun sendEach(recipients: List<String>, message: String, done: (Map<String, String>) -> Unit) {
        if (recipients.isEmpty()) { done(emptyMap()); return }
        SosSmsBatch(recipients, message, done).start()
    }

    private inner class SosSmsBatch(
        private val recipients: List<String>,
        message: String,
        private val done: (Map<String, String>) -> Unit,
    ) {
        private val sms = smsManager()
        private val parts = sms.divideMessage(message)
        private val action = "$packageName.SOS_SMS_SENT"
        private val batch = System.nanoTime().toString()
        private val handler = Handler(Looper.getMainLooper())
        private val statuses = mutableMapOf<String, String>()
        private var index = 0
        private var retried = false
        private var attempt = 0
        private var active = false
        private var partsLeft = 0
        private var failure: String? = null

        private val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.getStringExtra("batch") != batch) return
                if (!active || intent.getIntExtra("attempt", -1) != attempt) return
                if (resultCode != Activity.RESULT_OK && failure == null) failure = "failed:$resultCode"
                partsLeft--
                if (partsLeft <= 0) settle(failure ?: "sent")
            }
        }

        fun start() {
            val filter = IntentFilter(action)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                @Suppress("UnspecifiedRegisterReceiverFlag")
                registerReceiver(receiver, filter)
            }
            sendCurrent()
        }

        private fun sendCurrent() {
            val to = recipients[index]
            val id = ++attempt
            active = true
            failure = null
            partsLeft = parts.size
            try {
                val sentIntents = ArrayList<PendingIntent>()
                for (i in parts.indices) {
                    val intent = Intent(action).setPackage(packageName)
                        .putExtra("batch", batch)
                        .putExtra("attempt", id)
                    sentIntents.add(
                        PendingIntent.getBroadcast(
                            this@MainActivity, nextRequestCode++, intent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        ),
                    )
                }
                sms.sendMultipartTextMessage(to, null, parts, sentIntents, null)
            } catch (_: Exception) {
                // Failed before reaching the carrier (e.g. invalid number): not retried.
                settle("failed:exception")
                return
            }
            handler.postDelayed({
                if (active && attempt == id) settle(failure ?: "timeout")
            }, RECIPIENT_TIMEOUT_MS)
        }

        private fun settle(status: String) {
            if (!active) return
            active = false
            if (!retried && isRetryable(status)) {
                retried = true
                handler.postDelayed({ sendCurrent() }, RETRY_PAUSE_MS)
                return
            }
            statuses[recipients[index]] = status
            index++
            retried = false
            if (index < recipients.size) {
                sendCurrent()
            } else {
                try { unregisterReceiver(receiver) } catch (_: Exception) {}
                done(recipients.associateWith { statuses[it] ?: "timeout" })
            }
        }

        /** Network hiccups are worth one more try; a bad number or the SMS limit are not. */
        private fun isRetryable(status: String): Boolean =
            status.startsWith("failed:") &&
                status != "failed:exception" &&
                status != "failed:${SmsManager.RESULT_ERROR_NULL_PDU}" &&
                status != "failed:${SmsManager.RESULT_ERROR_LIMIT_EXCEEDED}"
    }

    private companion object {
        const val RECIPIENT_TIMEOUT_MS = 30_000L
        const val RETRY_PAUSE_MS = 2_500L
    }
}
