package com.rond.rond.alarms

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class AlarmSnoozeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val title = intent.getStringExtra(RondAlarmManager.EXTRA_ALARM_TITLE) ?: "Shift starts soon"
        val body = intent.getStringExtra(RondAlarmManager.EXTRA_ALARM_BODY) ?: "Your night watch is starting."
        val mins = AlarmStore.getSnoozeMinutes(context)
        context.stopService(Intent(context, AlarmRingService::class.java))
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(AlarmRingService.FOREGROUND_NOTIFICATION_ID)
        if (mins > 0) {
            RondAlarmManager.scheduleSnooze(context, title, body, mins)
        }
    }
}
