package com.example.smart_personal_safety_app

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
    private val channelName = "com.safety.app/direct_sms"
    private val sendTimeoutMs = 25_000L
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "sendDirectSms" -> handleSend(
                        call.argument<String>("phone"),
                        call.argument<String>("message"),
                        call.argument<Int>("subscriptionId"),
                        result
                    )
                    "getSimInfo" -> result.success(getSimInfo())
                    "isTelephonySupported" -> result.success(
                        packageManager.hasSystemFeature(PackageManager.FEATURE_TELEPHONY)
                    )
                    else -> result.notImplemented()
                }
            }
    }

    /** SmsManager for a specific SIM (subId) or the default SIM (null). */
    private fun resolveSmsManager(subId: Int?): SmsManager {
        if (subId != null && subId >= 0 &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP_MR1
        ) {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                getSystemService(SmsManager::class.java).createForSubscriptionId(subId)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getSmsManagerForSubscriptionId(subId)
            }
        }
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            getSystemService(SmsManager::class.java)
        } else {
            @Suppress("DEPRECATION")
            SmsManager.getDefault()
        }
    }

    /** Active SIM cards. Needs READ_PHONE_STATE, otherwise returns an empty list. */
    private fun getSimInfo(): List<Map<String, Any>> {
        val list = ArrayList<Map<String, Any>>()
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.LOLLIPOP_MR1) return list
        if (checkCallingOrSelfPermission(Manifest.permission.READ_PHONE_STATE)
            != PackageManager.PERMISSION_GRANTED
        ) return list

        try {
            val manager = getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE)
                    as? SubscriptionManager ?: return list
            val infos = manager.activeSubscriptionInfoList ?: return list
            val defaultId = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                SubscriptionManager.getDefaultSmsSubscriptionId()
            } else {
                -1
            }
            for (info in infos) {
                list.add(
                    mapOf(
                        "subscriptionId" to info.subscriptionId,
                        "slotIndex" to info.simSlotIndex,
                        "carrierName" to (info.carrierName?.toString() ?: ""),
                        "isDefault" to (info.subscriptionId == defaultId)
                    )
                )
            }
        } catch (e: Exception) {
            // Return whatever we have; SIM info is optional.
        }
        return list
    }

    private fun describeSmsError(code: Int): String = when (code) {
        SmsManager.RESULT_ERROR_GENERIC_FAILURE -> "GENERIC_FAILURE"
        SmsManager.RESULT_ERROR_RADIO_OFF -> "RADIO_OFF"
        SmsManager.RESULT_ERROR_NULL_PDU -> "NULL_PDU"
        SmsManager.RESULT_ERROR_NO_SERVICE -> "NO_SERVICE"
        else -> "ERROR_$code"
    }

    /**
     * Sends an SMS and reports the REAL outcome back to Flutter:
     * { success: Boolean, code: String }.
     * success = true only when the phone's radio accepted every SMS part.
     */
    private fun handleSend(
        phone: String?,
        message: String?,
        subId: Int?,
        result: MethodChannel.Result
    ) {
        if (phone.isNullOrBlank() || message.isNullOrBlank()) {
            result.success(mapOf("success" to false, "code" to "INVALID_ARGS"))
            return
        }
        if (checkCallingOrSelfPermission(Manifest.permission.SEND_SMS)
            != PackageManager.PERMISSION_GRANTED
        ) {
            result.success(mapOf("success" to false, "code" to "NO_PERMISSION"))
            return
        }

        var finished = false
        var receiver: BroadcastReceiver? = null
        var timeoutRunnable: Runnable? = null

        fun finish(success: Boolean, code: String) {
            if (finished) return
            finished = true
            timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            receiver?.let {
                try {
                    unregisterReceiver(it)
                } catch (e: Exception) {
                    // already unregistered
                }
            }
            result.success(mapOf("success" to success, "code" to code))
        }

        try {
            val manager = resolveSmsManager(subId)
            val parts = manager.divideMessage(message)
            val total = parts.size
            val action = "com.safety.app.SMS_SENT_${System.nanoTime()}"

            var received = 0
            var firstError: String? = null

            val smsReceiver = object : BroadcastReceiver() {
                override fun onReceive(context: Context?, intent: Intent?) {
                    received++
                    if (resultCode != Activity.RESULT_OK && firstError == null) {
                        firstError = describeSmsError(resultCode)
                    }
                    if (received >= total) {
                        val error = firstError
                        if (error == null) finish(true, "OK") else finish(false, error)
                    }
                }
            }

            receiver = smsReceiver

            val filter = IntentFilter(action)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                registerReceiver(smsReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
            } else {
                registerReceiver(smsReceiver, filter)
            }

            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }

            val sentIntents = ArrayList<PendingIntent>()
            for (i in 0 until total) {
                val intent = Intent(action).setPackage(packageName)
                sentIntents.add(PendingIntent.getBroadcast(this, i, intent, flags))
            }

            val timeout = Runnable { finish(false, "TIMEOUT") }
            timeoutRunnable = timeout
            mainHandler.postDelayed(timeout, sendTimeoutMs)

            manager.sendMultipartTextMessage(phone, null, parts, sentIntents, null)
        } catch (e: Exception) {
            finish(false, "GENERIC_FAILURE")
        }
    }
}
