package com.rond.rond.alarms

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager

class AlarmRingService : Service() {
    companion object {
        const val CHANNEL_ID = "rond_shift_alarm_ringing_v2"
        const val FOREGROUND_NOTIFICATION_ID = 900101
        const val ACTION_ALARM_STOPPED = "com.rond.rond.ACTION_ALARM_STOPPED"
        private const val AUTO_STOP_MILLIS = 3 * 60 * 1000L
    }

    private val handler = Handler(Looper.getMainLooper())
    private var vibrator: Vibrator? = null
    private val autoStopRunnable = Runnable { stopSelf() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        val title = intent?.getStringExtra(RondAlarmManager.EXTRA_ALARM_TITLE) ?: "Shift starts soon"
        val body = intent?.getStringExtra(RondAlarmManager.EXTRA_ALARM_BODY) ?: "Your night watch is starting."

        ensureNotificationChannel()
        val notification = buildNotification(title, body)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(
                FOREGROUND_NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PLAYBACK,
            )
        } else {
            startForeground(FOREGROUND_NOTIFICATION_ID, notification)
        }

        startAlarmSound()
        startVibration()
        launchAlertActivity(title, body)

        handler.removeCallbacks(autoStopRunnable)
        handler.postDelayed(autoStopRunnable, AUTO_STOP_MILLIS)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(autoStopRunnable)
        stopAlarmSound()
        stopVibration()
        sendBroadcast(
            Intent(ACTION_ALARM_STOPPED).apply { setPackage(packageName) },
        )
        super.onDestroy()
    }

    private fun ensureNotificationChannel() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "Shift alarms",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Persistent alarms before scheduled night watch shifts."
            setSound(null, null)
            enableVibration(false)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setBypassDnd(true)
        }
        nm.createNotificationChannel(channel)
    }

    private fun buildNotification(title: String, body: String): Notification {
        val alertIntent = Intent(this, AlarmAlertActivity::class.java).apply {
            putExtra(RondAlarmManager.EXTRA_ALARM_TITLE, title)
            putExtra(RondAlarmManager.EXTRA_ALARM_BODY, body)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        }
        val fullScreenPi = PendingIntent.getActivity(
            this,
            FOREGROUND_NOTIFICATION_ID,
            alertIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val dismissIntent = Intent(this, AlarmDismissReceiver::class.java).apply {
            action = "com.rond.rond.ACTION_DISMISS_ALARM"
        }
        val dismissPi = PendingIntent.getBroadcast(
            this,
            FOREGROUND_NOTIFICATION_ID + 1,
            dismissIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val dismissAction = Notification.Action.Builder(null, "Dismiss alarm", dismissPi).build()
        val snoozeMins = AlarmStore.getSnoozeMinutes(this)
        val builder = Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(applicationInfo.icon)
            .setContentTitle(title)
            .setContentText(body)
            .setCategory(Notification.CATEGORY_ALARM)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPi)
            .setFullScreenIntent(fullScreenPi, true)
            .addAction(dismissAction)
        if (snoozeMins > 0) {
            val snoozeIntent = Intent(this, AlarmSnoozeReceiver::class.java).apply {
                action = "com.rond.rond.ACTION_SNOOZE_ALARM"
                putExtra(RondAlarmManager.EXTRA_ALARM_TITLE, title)
                putExtra(RondAlarmManager.EXTRA_ALARM_BODY, body)
            }
            val snoozePi = PendingIntent.getBroadcast(
                this,
                FOREGROUND_NOTIFICATION_ID + 2,
                snoozeIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            builder.addAction(Notification.Action.Builder(null, "Snooze $snoozeMins min", snoozePi).build())
        }
        return builder.build()
    }

    private fun launchAlertActivity(title: String, body: String) {
        val alertIntent = Intent(this, AlarmAlertActivity::class.java).apply {
            putExtra(RondAlarmManager.EXTRA_ALARM_TITLE, title)
            putExtra(RondAlarmManager.EXTRA_ALARM_BODY, body)
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        }
        try {
            startActivity(alertIntent)
        } catch (_: Throwable) {
            // System full-screen intent / notification handles background restrictions.
        }
    }

    private fun startAlarmSound() {
        AlarmTonePlayer.startAlarm(
            applicationContext,
            AlarmStore.getRingtoneKey(applicationContext),
            AlarmStore.getRingtoneUri(applicationContext),
        )
    }

    private fun stopAlarmSound() {
        AlarmTonePlayer.stopAlarm()
    }

    @Suppress("DEPRECATION")
    private fun startVibration() {
        stopVibration()
        vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vm.defaultVibrator
        } else {
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }
        val pattern = longArrayOf(0L, 600L, 400L)
        val effect = VibrationEffect.createWaveform(pattern, 0)
        try {
            vibrator?.vibrate(
                effect,
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
        } catch (_: Throwable) {
        }
    }

    private fun stopVibration() {
        try {
            vibrator?.cancel()
        } catch (_: Throwable) {
        }
        vibrator = null
    }
}
