package com.rond.rond.alarms

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager

class AlarmTriggerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra(RondAlarmManager.EXTRA_ALARM_ID, 0)
        val title = intent.getStringExtra(RondAlarmManager.EXTRA_ALARM_TITLE) ?: "Shift starts soon"
        val body = intent.getStringExtra(RondAlarmManager.EXTRA_ALARM_BODY) ?: "Your night watch is starting."

        if (id != 0) {
            AlarmStore.removeById(context, id)
        }

        val pm = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val wakeLock = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "rond:AlarmTriggerWakeLock")
        wakeLock.setReferenceCounted(false)
        wakeLock.acquire(10_000L)

        val serviceIntent = Intent(context, AlarmRingService::class.java).apply {
            putExtra(RondAlarmManager.EXTRA_ALARM_ID, id)
            putExtra(RondAlarmManager.EXTRA_ALARM_TITLE, title)
            putExtra(RondAlarmManager.EXTRA_ALARM_BODY, body)
        }
        context.startForegroundService(serviceIntent)
    }
}
