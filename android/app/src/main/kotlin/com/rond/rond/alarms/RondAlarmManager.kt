package com.rond.rond.alarms

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.rond.rond.MainActivity

object RondAlarmManager {
    const val EXTRA_ALARM_ID = "rond_alarm_id"
    const val EXTRA_ALARM_TITLE = "rond_alarm_title"
    const val EXTRA_ALARM_BODY = "rond_alarm_body"
    private const val GRACE_MILLIS = 60_000L

    fun scheduleAll(context: Context, incoming: List<AlarmRecord>) {
        val now = System.currentTimeMillis()
        AlarmStore.upsertAll(context, incoming, now)
        for (item in incoming) {
            if (item.triggerAtMillis > now - GRACE_MILLIS) {
                scheduleSingle(context, item, now)
            }
        }
    }

    fun cancelAll(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (record in AlarmStore.load(context)) {
            val pending = triggerPendingIntent(context, record)
            alarmManager.cancel(pending)
            pending.cancel()
        }
        AlarmStore.clear(context)
        context.stopService(Intent(context, AlarmRingService::class.java))
    }

    fun rescheduleFromStore(context: Context) {
        val now = System.currentTimeMillis()
        val valid = AlarmStore.load(context).filter { it.triggerAtMillis > now - GRACE_MILLIS }
        AlarmStore.save(context, valid)
        for (item in valid) {
            scheduleSingle(context, item, now)
        }
    }

    fun scheduleSnooze(context: Context, title: String, body: String, snoozeMinutes: Int) {
        val now = System.currentTimeMillis()
        val triggerAt = now + snoozeMinutes * 60_000L
        val record = AlarmRecord(
            id = 900201,
            shiftId = "snooze",
            triggerAtMillis = triggerAt,
            title = title,
            body = body,
        )
        scheduleSingle(context, record, now)
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return true
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return alarmManager.canScheduleExactAlarms()
    }

    fun areNotificationsEnabled(context: Context): Boolean {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.areNotificationsEnabled()
    }

    fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return pm.isIgnoringBatteryOptimizations(context.packageName)
    }

    fun canUseFullScreenIntent(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) return true
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        return nm.canUseFullScreenIntent()
    }

    private val AUTOSTART_OEMS = setOf(
        "xiaomi",
        "redmi",
        "poco",
        "tecno",
        "infinix",
        "itel",
        "oppo",
        "realme",
        "oneplus",
        "vivo",
        "iqoo",
        "huawei",
        "honor",
        "meizu",
        "asus",
    )

    fun isAutostartRequired(): Boolean {
        val mfg = Build.MANUFACTURER.orEmpty().lowercase()
        val brand = Build.BRAND.orEmpty().lowercase()
        return AUTOSTART_OEMS.any { oem -> mfg.contains(oem) || brand.contains(oem) }
    }

    fun getAlarmSetupInfo(context: Context): Map<String, Any> = mapOf(
        "exactAlarm" to canScheduleExactAlarms(context),
        "exactAlarmRequired" to (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S),
        "notifications" to areNotificationsEnabled(context),
        "fullScreenIntent" to canUseFullScreenIntent(context),
        "batteryUnrestricted" to isIgnoringBatteryOptimizations(context),
        "autostartRequired" to isAutostartRequired(),
        "autostartConfirmed" to AlarmStore.isAutostartConfirmed(context),
    )

    fun openFullScreenIntentSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (tryStartActivity(context, intent)) return
        }
        openAppDetailsSettings(context)
    }

    fun openNotificationSettings(context: Context) {
        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
            putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (tryStartActivity(context, intent)) return
        openAppDetailsSettings(context)
    }

    fun openBatteryOptimizationSettings(context: Context) {
        val packageUri = Uri.parse("package:${context.packageName}")
        val requestIntent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
            data = packageUri
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (tryStartActivity(context, requestIntent)) return

        val listIntent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        if (tryStartActivity(context, listIntent)) return

        openAppDetailsSettings(context)
    }

    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (tryStartActivity(context, intent)) return
        }
        openAppDetailsSettings(context)
    }

    private fun openAppDetailsSettings(context: Context) {
        val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
            data = Uri.parse("package:${context.packageName}")
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        tryStartActivity(context, intent)
    }

    private fun tryStartActivity(context: Context, intent: Intent): Boolean = try {
        context.startActivity(intent)
        true
    } catch (_: Throwable) {
        false
    }

    private fun scheduleSingle(context: Context, record: AlarmRecord, nowMillis: Long) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAt = maxOf(record.triggerAtMillis, nowMillis + 1_000L)
        val triggerIntent = triggerPendingIntent(context, record)
        val showIntent = launchPendingIntent(context, record.id)

        if (canScheduleExactAlarms(context)) {
            try {
                alarmManager.setAlarmClock(
                    AlarmManager.AlarmClockInfo(triggerAt, showIntent),
                    triggerIntent,
                )
                return
            } catch (_: SecurityException) {
                // Fall back to inexact idle-safe alarm below if permission was revoked.
            }
        }
        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, triggerIntent)
    }

    private fun triggerPendingIntent(context: Context, record: AlarmRecord): PendingIntent {
        val intent = Intent(context, AlarmTriggerReceiver::class.java).apply {
            action = "com.rond.rond.ACTION_TRIGGER_ALARM"
            putExtra(EXTRA_ALARM_ID, record.id)
            putExtra(EXTRA_ALARM_TITLE, record.title)
            putExtra(EXTRA_ALARM_BODY, record.body)
        }
        return PendingIntent.getBroadcast(
            context,
            record.id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun launchPendingIntent(context: Context, requestCode: Int): PendingIntent {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        return PendingIntent.getActivity(
            context,
            requestCode,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
