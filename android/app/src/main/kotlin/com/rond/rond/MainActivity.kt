package com.rond.rond

import android.app.Activity
import android.content.Intent
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import com.rond.rond.alarms.AlarmRecord
import com.rond.rond.alarms.AlarmStore
import com.rond.rond.alarms.AlarmTonePlayer
import com.rond.rond.alarms.RondAlarmManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ALARMS_CHANNEL = "com.rond.rond/alarms"
        private const val REQ_PICK_RINGTONE = 9401
    }

    private var pendingRingtoneResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARMS_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cancelAll" -> {
                        RondAlarmManager.cancelAll(applicationContext)
                        result.success(null)
                    }
                    "scheduleAll" -> {
                        val rawList = call.arguments as? List<*> ?: emptyList<Any?>()
                        val records = rawList.mapNotNull { entry ->
                            val map = entry as? Map<*, *> ?: return@mapNotNull null
                            val id = (map["id"] as? Number)?.toInt() ?: return@mapNotNull null
                            val triggerAtMillis = (map["triggerAtMillis"] as? Number)?.toLong()
                                ?: return@mapNotNull null
                            val title = map["title"] as? String ?: return@mapNotNull null
                            val body = map["body"] as? String ?: ""
                            val shiftId = map["shiftId"] as? String ?: ""
                            AlarmRecord(
                                id = id,
                                shiftId = shiftId,
                                triggerAtMillis = triggerAtMillis,
                                title = title,
                                body = body,
                            )
                        }
                        RondAlarmManager.scheduleAll(applicationContext, records)
                        result.success(null)
                    }
                    "canScheduleExactAlarms" -> {
                        result.success(RondAlarmManager.canScheduleExactAlarms(applicationContext))
                    }
                    "areNotificationsEnabled" -> {
                        result.success(RondAlarmManager.areNotificationsEnabled(applicationContext))
                    }
                    "canUseFullScreenIntent" -> {
                        result.success(RondAlarmManager.canUseFullScreenIntent(applicationContext))
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        result.success(
                            RondAlarmManager.isIgnoringBatteryOptimizations(applicationContext),
                        )
                    }
                    "openBatteryOptimizationSettings" -> {
                        RondAlarmManager.openBatteryOptimizationSettings(this)
                        result.success(null)
                    }
                    "openExactAlarmSettings" -> {
                        RondAlarmManager.openExactAlarmSettings(this)
                        result.success(null)
                    }
                    "openNotificationSettings" -> {
                        RondAlarmManager.openNotificationSettings(this)
                        result.success(null)
                    }
                    "openFullScreenIntentSettings" -> {
                        RondAlarmManager.openFullScreenIntentSettings(this)
                        result.success(null)
                    }
                    "getAlarmSetupInfo" -> {
                        result.success(RondAlarmManager.getAlarmSetupInfo(applicationContext))
                    }
                    "setAutostartConfirmed" -> {
                        val confirmed = call.arguments as? Boolean ?: true
                        AlarmStore.setAutostartConfirmed(applicationContext, confirmed)
                        result.success(null)
                    }
                    "setAlarmPreferences" -> {
                        val args = call.arguments as? Map<*, *>
                        val snooze = (args?.get("snoozeMinutes") as? Number)?.toInt() ?: 5
                        val key = args?.get("ringtoneKey") as? String ?: "beacon"
                        val uri = args?.get("ringtoneUri") as? String
                        AlarmStore.setSnoozeMinutes(applicationContext, snooze)
                        AlarmStore.setRingtone(applicationContext, key, uri)
                        result.success(null)
                    }
                    "previewRingtone" -> {
                        val args = call.arguments as? Map<*, *>
                        val key = args?.get("ringtoneKey") as? String ?: "beacon"
                        val uri = args?.get("ringtoneUri") as? String
                        AlarmTonePlayer.preview(applicationContext, key, uri)
                        result.success(null)
                    }
                    "stopRingtonePreview" -> {
                        AlarmTonePlayer.stopPreview()
                        result.success(null)
                    }
                    "pickRingtone" -> {
                        val existing = call.arguments as? String
                        val intent = Intent(RingtoneManager.ACTION_RINGTONE_PICKER).apply {
                            putExtra(RingtoneManager.EXTRA_RINGTONE_TYPE, RingtoneManager.TYPE_ALARM)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_SILENT, false)
                            putExtra(RingtoneManager.EXTRA_RINGTONE_SHOW_DEFAULT, true)
                            if (!existing.isNullOrBlank()) {
                                putExtra(RingtoneManager.EXTRA_RINGTONE_EXISTING_URI, Uri.parse(existing))
                            }
                        }
                        pendingRingtoneResult?.success(null)
                        pendingRingtoneResult = result
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, REQ_PICK_RINGTONE)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == REQ_PICK_RINGTONE) {
            val res = pendingRingtoneResult
            pendingRingtoneResult = null
            if (resultCode == Activity.RESULT_OK && data != null) {
                val uri: Uri? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI, Uri::class.java)
                } else {
                    data.getParcelableExtra(RingtoneManager.EXTRA_RINGTONE_PICKED_URI)
                }
                if (uri != null) {
                    val title = RingtoneManager.getRingtone(this, uri)?.getTitle(this) ?: "Phone ringtone"
                    res?.success(mapOf("uri" to uri.toString(), "name" to title))
                    return
                }
            }
            res?.success(null)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }
}
