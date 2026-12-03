package com.rond.rond

import com.rond.rond.alarms.AlarmRecord
import com.rond.rond.alarms.AlarmStore
import com.rond.rond.alarms.RondAlarmManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ALARMS_CHANNEL = "com.rond.rond/alarms"
    }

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
                    "getAlarmSetupInfo" -> {
                        result.success(RondAlarmManager.getAlarmSetupInfo(applicationContext))
                    }
                    "setAutostartConfirmed" -> {
                        val confirmed = call.arguments as? Boolean ?: true
                        AlarmStore.setAutostartConfirmed(applicationContext, confirmed)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
