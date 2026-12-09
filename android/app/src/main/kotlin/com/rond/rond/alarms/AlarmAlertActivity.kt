package com.rond.rond.alarms

import android.app.Activity
import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Bundle
import android.view.Gravity
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView

class AlarmAlertActivity : Activity() {
    private lateinit var titleView: TextView
    private lateinit var bodyView: TextView

    private val stopReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            finish()
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableLockScreenWake()
        registerStopReceiver()
        setContentView(buildContentView())
        bindIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        bindIntent(intent)
    }

    override fun onDestroy() {
        try {
            unregisterReceiver(stopReceiver)
        } catch (_: Throwable) {
        }
        super.onDestroy()
    }

    private fun bindIntent(intent: Intent?) {
        titleView.text = intent?.getStringExtra(RondAlarmManager.EXTRA_ALARM_TITLE) ?: "Shift starts soon"
        bodyView.text = intent?.getStringExtra(RondAlarmManager.EXTRA_ALARM_BODY) ?: "Your night watch is starting."
    }

    @Suppress("DEPRECATION")
    private fun enableLockScreenWake() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            val km = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            km.requestDismissKeyguard(this, null)
        } else {
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    private fun registerStopReceiver() {
        val filter = IntentFilter(AlarmRingService.ACTION_ALARM_STOPPED)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(stopReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(stopReceiver, filter)
        }
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()

    private fun buildContentView(): LinearLayout {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.parseColor("#0B1220"))
            setPadding(dp(28), dp(48), dp(28), dp(48))
        }

        val badge = TextView(this).apply {
            text = "ROND NIGHT WATCH"
            textSize = 13f
            letterSpacing = 0.12f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(Color.parseColor("#F59E0B"))
            gravity = Gravity.CENTER
        }

        titleView = TextView(this).apply {
            textSize = 30f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(Color.WHITE)
            gravity = Gravity.CENTER
            setPadding(0, dp(20), 0, dp(12))
        }

        bodyView = TextView(this).apply {
            textSize = 20f
            setTextColor(Color.parseColor("#CBD5E1"))
            gravity = Gravity.CENTER
            setPadding(0, 0, 0, dp(40))
        }

        val buttonBg = GradientDrawable().apply {
            setColor(Color.parseColor("#F59E0B"))
            cornerRadius = dp(16).toFloat()
        }

        val dismissButton = Button(this).apply {
            text = "Dismiss alarm"
            isAllCaps = false
            textSize = 18f
            setTypeface(typeface, Typeface.BOLD)
            setTextColor(Color.parseColor("#0B1220"))
            background = buttonBg
            setPadding(dp(24), dp(16), dp(24), dp(16))
            setOnClickListener {
                stopService(Intent(this@AlarmAlertActivity, AlarmRingService::class.java))
                val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(AlarmRingService.FOREGROUND_NOTIFICATION_ID)
                finish()
            }
        }

        val btnParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.WRAP_CONTENT,
        )
        root.addView(badge)
        root.addView(titleView)
        root.addView(bodyView)
        root.addView(dismissButton, btnParams)

        val snoozeMinutes = AlarmStore.getSnoozeMinutes(this)
        if (snoozeMinutes > 0) {
            val snoozeBg = GradientDrawable().apply {
                setColor(Color.parseColor("#162033"))
                setStroke(dp(1), Color.parseColor("#24324A"))
                cornerRadius = dp(16).toFloat()
            }
            val snoozeButton = Button(this).apply {
                text = "Snooze · $snoozeMinutes min"
                isAllCaps = false
                textSize = 16f
                setTypeface(typeface, Typeface.BOLD)
                setTextColor(Color.parseColor("#E6EAF2"))
                background = snoozeBg
                setPadding(dp(24), dp(14), dp(24), dp(14))
                setOnClickListener {
                    val title = titleView.text?.toString() ?: "Shift starts soon"
                    val body = bodyView.text?.toString() ?: "Your night watch is starting."
                    stopService(Intent(this@AlarmAlertActivity, AlarmRingService::class.java))
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                    nm.cancel(AlarmRingService.FOREGROUND_NOTIFICATION_ID)
                    RondAlarmManager.scheduleSnooze(this@AlarmAlertActivity, title, body, snoozeMinutes)
                    finish()
                }
            }
            val snoozeParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply {
                topMargin = dp(12)
            }
            root.addView(snoozeButton, snoozeParams)
        }
        return root
    }
}
