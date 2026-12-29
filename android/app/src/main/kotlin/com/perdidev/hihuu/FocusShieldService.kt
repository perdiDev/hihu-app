package com.perdidev.hihuu

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import androidx.core.app.NotificationCompat

class FocusShieldService : Service() {
    companion object {
        private const val CHANNEL_ID = "hihuu_focus_shield_channel"
        private const val NOTIFICATION_ID = 4401
        private const val POLL_INTERVAL_MS = 600L
        private const val LOOKBACK_WINDOW_MS = 6000L

        const val ACTION_START_OR_UPDATE = "com.perdidev.hihuu.ACTION_FOCUS_SHIELD_START"
        const val ACTION_STOP = "com.perdidev.hihuu.ACTION_FOCUS_SHIELD_STOP"

        fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Focus Shield",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Menjaga mode fokus dengan memblokir aplikasi pengganggu."
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }

        fun startOrUpdate(context: Context) {
            if (!FocusShieldPrefs.isCurrentlyEnforced(context)) {
                stop(context)
                return
            }
            if (!FocusShieldPrefs.hasUsageStatsPermission(context) ||
                !FocusShieldPrefs.hasOverlayPermission(context)
            ) {
                return
            }
            ensureChannel(context)
            val intent = Intent(context, FocusShieldService::class.java).apply {
                action = ACTION_START_OR_UPDATE
            }
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.startForegroundService(intent)
                } else {
                    context.startService(intent)
                }
            } catch (_: Exception) {
                // Ignore background start restriction edge cases.
            }
        }

        fun stop(context: Context) {
            val intent = Intent(context, FocusShieldService::class.java)
            try {
                context.stopService(intent)
            } catch (_: Exception) {
                // Ignore if not running.
            }
        }

        fun reconcileAfterBoot(context: Context) {
            if (FocusShieldPrefs.isCurrentlyEnforced(context)) {
                startOrUpdate(context)
            } else if (FocusShieldPrefs.isActive(context)) {
                FocusShieldPrefs.setSessionActive(context, false, 0L, null)
            }
        }
    }

    private val handler = Handler(Looper.getMainLooper())
    private lateinit var overlay: FocusShieldOverlay
    private var lastForegroundPackage: String? = null
    private var isScreenInteractive = true
    private var receiverRegistered = false

    private val screenReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_OFF -> {
                    isScreenInteractive = false
                    overlay.hide()
                    handler.removeCallbacks(pollRunnable)
                }

                Intent.ACTION_SCREEN_ON -> {
                    isScreenInteractive = true
                    scheduleNextPoll(0L)
                }
            }
        }
    }

    private val pollRunnable = object : Runnable {
        override fun run() {
            if (!isScreenInteractive) return
            val keepRunning = evaluateForegroundApp()
            if (keepRunning) {
                scheduleNextPoll(POLL_INTERVAL_MS)
            } else {
                shutdownService()
            }
        }
    }

    override fun onCreate() {
        super.onCreate()
        ensureChannel(this)
        overlay = FocusShieldOverlay(this) {
            FocusShieldPrefs.markEmergencyExit(this)
            shutdownService()
        }

        val powerManager = getSystemService(Context.POWER_SERVICE) as? PowerManager
        isScreenInteractive = powerManager?.isInteractive ?: true

        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(screenReceiver, filter, RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("UnspecifiedRegisterReceiverFlag")
            registerReceiver(screenReceiver, filter)
        }
        receiverRegistered = true
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            shutdownService()
            return START_NOT_STICKY
        }

        startAsForeground()

        if (!FocusShieldPrefs.isCurrentlyEnforced(this)) {
            shutdownService()
            return START_NOT_STICKY
        }

        scheduleNextPoll(0L)
        return START_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        handler.removeCallbacks(pollRunnable)
        overlay.hide()
        if (receiverRegistered) {
            receiverRegistered = false
            try {
                unregisterReceiver(screenReceiver)
            } catch (_: Exception) {
                // Ignore unregister failures.
            }
        }
        super.onDestroy()
    }

    private fun startAsForeground() {
        val notification = buildNotification()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE,
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun buildNotification(): Notification {
        val openIntent = packageManager.getLaunchIntentForPackage(packageName)
            ?: Intent(this, MainActivity::class.java)
        val pendingIntent = PendingIntent.getActivity(
            this,
            0,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val endAt = FocusShieldPrefs.getEndAtMillis(this)
        val remainingMin = ((endAt - System.currentTimeMillis() + 59_999L) / 60_000L)
            .coerceAtLeast(1L)

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Focus Shield aktif")
            .setContentText("Aplikasi pengganggu diblokir (~$remainingMin menit tersisa)")
            .setOngoing(true)
            .setSilent(true)
            .setContentIntent(pendingIntent)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    private fun scheduleNextPoll(delayMs: Long) {
        handler.removeCallbacks(pollRunnable)
        if (!isScreenInteractive) return
        handler.postDelayed(pollRunnable, delayMs)
    }

    private fun evaluateForegroundApp(): Boolean {
        val now = System.currentTimeMillis()
        if (!FocusShieldPrefs.isCurrentlyEnforced(this, now)) {
            if (FocusShieldPrefs.isActive(this)) {
                FocusShieldPrefs.setSessionActive(this, false, 0L, null)
            }
            return false
        }

        if (!FocusShieldPrefs.hasUsageStatsPermission(this) ||
            !FocusShieldPrefs.hasOverlayPermission(this)
        ) {
            return false
        }

        val currentPkg = queryCurrentForegroundPackage(now)
        if (currentPkg != null) {
            lastForegroundPackage = currentPkg
        }

        val activePkg = lastForegroundPackage
        if (activePkg == null || activePkg == packageName) {
            overlay.hide()
            return true
        }

        if (FocusShieldPrefs.shouldBlockPackage(this, activePkg)) {
            val endAt = FocusShieldPrefs.getEndAtMillis(this)
            val remainingSec = ((endAt - now) / 1000L).toInt().coerceAtLeast(0)
            val appName = FocusShieldPrefs.getAppLabel(this, activePkg)
            val taskTitle = FocusShieldPrefs.getTaskTitle(this)
            if (overlay.isShowing) {
                overlay.update(appName, remainingSec, taskTitle)
            } else {
                overlay.show(appName, remainingSec, taskTitle)
            }
        } else {
            overlay.hide()
        }

        return true
    }

    private fun queryCurrentForegroundPackage(now: Long): String? {
        return try {
            val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
            val events = usm.queryEvents(now - LOOKBACK_WINDOW_MS, now)
            val event = UsageEvents.Event()
            var latestPkg: String? = null
            var latestTime = 0L

            while (events.hasNextEvent()) {
                events.getNextEvent(event)
                val isForeground = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    event.eventType == UsageEvents.Event.ACTIVITY_RESUMED
                } else {
                    @Suppress("DEPRECATION")
                    event.eventType == UsageEvents.Event.MOVE_TO_FOREGROUND
                }
                if (isForeground && event.timeStamp >= latestTime && !event.packageName.isNullOrBlank()) {
                    latestTime = event.timeStamp
                    latestPkg = event.packageName
                }
            }
            latestPkg
        } catch (_: Exception) {
            null
        }
    }

    private fun shutdownService() {
        handler.removeCallbacks(pollRunnable)
        overlay.hide()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }
}
