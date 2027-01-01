package com.perdidev.hihuu

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import androidx.core.app.NotificationCompat

object FocusTimerScheduler {
    private const val PREFS_NAME = "hihuu_focus_timer"
    private const val KEY_END_AT = "end_at_millis"
    private const val KEY_MODE = "mode"
    private const val KEY_DURATION_MINUTES = "duration_minutes"
    private const val KEY_TASK_TITLE = "task_title"

    const val ONGOING_CHANNEL_ID = "focus_timer_ongoing_channel"
    const val COMPLETE_CHANNEL_ID = "focus_timer_complete_channel"

    private const val ONGOING_CHANNEL_NAME = "Focus Timer Running"
    private const val ONGOING_CHANNEL_DESC = "Silent countdown while a focus or break session is active"

    private const val COMPLETE_CHANNEL_NAME = "Focus Timer Complete"
    private const val COMPLETE_CHANNEL_DESC = "Alerts when a focus or break session finishes"

    const val ACTION_FOCUS_TIMER_COMPLETE = "com.perdidev.hihuu.ACTION_FOCUS_TIMER_COMPLETE"

    const val EXTRA_MODE = "extra_focus_mode"
    const val EXTRA_DURATION_MINUTES = "extra_focus_duration_minutes"
    const val EXTRA_TASK_TITLE = "extra_focus_task_title"

    private const val REQ_COMPLETE_ALARM = NotificationIds.FOCUS_COMPLETE_ALARM_REQUEST_CODE
    private const val REQ_OPEN_APP = NotificationIds.FOCUS_OPEN_APP_REQUEST_CODE

    const val NOTIFICATION_ID_ONGOING = NotificationIds.FOCUS_ONGOING_NOTIFICATION_ID
    const val NOTIFICATION_ID_COMPLETE = NotificationIds.FOCUS_COMPLETE_NOTIFICATION_ID

    fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (nm.getNotificationChannel(ONGOING_CHANNEL_ID) == null) {
            val ongoing = NotificationChannel(
                ONGOING_CHANNEL_ID,
                ONGOING_CHANNEL_NAME,
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = ONGOING_CHANNEL_DESC
                enableVibration(false)
                enableLights(false)
                setShowBadge(false)
                setSound(null, null)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(ongoing)
        }

        if (nm.getNotificationChannel(COMPLETE_CHANNEL_ID) == null) {
            val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_NOTIFICATION_EVENT)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val complete = NotificationChannel(
                COMPLETE_CHANNEL_ID,
                COMPLETE_CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = COMPLETE_CHANNEL_DESC
                enableVibration(true)
                vibrationPattern = longArrayOf(0, 350, 180, 350)
                enableLights(true)
                setShowBadge(true)
                setSound(sound, attrs)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            nm.createNotificationChannel(complete)
        }
    }

    fun schedule(
        context: Context,
        endAtMillis: Long,
        mode: String,
        durationMinutes: Int,
        taskTitle: String?,
        persist: Boolean = true,
    ) {
        ensureChannels(context)
        val now = System.currentTimeMillis()
        if (endAtMillis <= now) {
            cancel(context)
            return
        }

        val cleanTitle = taskTitle?.trim().takeUnless { it.isNullOrEmpty() }
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = buildAlarmPendingIntent(context, mode, durationMinutes, cleanTitle)

        try {
            if (TaskAlarmScheduler.canScheduleExactAlarms(context)) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endAtMillis,
                    pendingIntent,
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    endAtMillis,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                endAtMillis,
                pendingIntent,
            )
        }

        if (persist) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .putLong(KEY_END_AT, endAtMillis)
                .putString(KEY_MODE, mode)
                .putInt(KEY_DURATION_MINUTES, durationMinutes)
                .putString(KEY_TASK_TITLE, cleanTitle)
                .apply()
        }

        showOngoingNotification(context, endAtMillis, mode, durationMinutes, cleanTitle)
    }

    fun cancel(context: Context, clearStore: Boolean = true) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, FocusTimerReceiver::class.java).apply {
            action = ACTION_FOCUS_TIMER_COMPLETE
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            REQ_COMPLETE_ALARM,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pendingIntent != null) {
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID_ONGOING)

        if (clearStore) {
            clearStore(context)
        }
    }

    fun clearStore(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .apply()
    }

    fun dismissAllNotifications(context: Context) {
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(NOTIFICATION_ID_ONGOING)
        nm.cancel(NOTIFICATION_ID_COMPLETE)
    }

    fun rescheduleFromStore(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val endAtMillis = prefs.getLong(KEY_END_AT, 0L)
        if (endAtMillis <= 0L) return

        val now = System.currentTimeMillis()
        if (endAtMillis <= now) {
            clearStore(context)
            return
        }

        val mode = prefs.getString(KEY_MODE, "focus") ?: "focus"
        val durationMinutes = prefs.getInt(KEY_DURATION_MINUTES, 25)
        val taskTitle = prefs.getString(KEY_TASK_TITLE, null)

        schedule(
            context = context,
            endAtMillis = endAtMillis,
            mode = mode,
            durationMinutes = durationMinutes,
            taskTitle = taskTitle,
            persist = false,
        )
    }

    fun buildOpenAppPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            context,
            REQ_OPEN_APP,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildAlarmPendingIntent(
        context: Context,
        mode: String,
        durationMinutes: Int,
        taskTitle: String?,
    ): PendingIntent {
        val intent = Intent(context, FocusTimerReceiver::class.java).apply {
            action = ACTION_FOCUS_TIMER_COMPLETE
            putExtra(EXTRA_MODE, mode)
            putExtra(EXTRA_DURATION_MINUTES, durationMinutes)
            putExtra(EXTRA_TASK_TITLE, taskTitle)
        }
        return PendingIntent.getBroadcast(
            context,
            REQ_COMPLETE_ALARM,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun showOngoingNotification(
        context: Context,
        endAtMillis: Long,
        mode: String,
        durationMinutes: Int,
        taskTitle: String?,
    ) {
        val modeLabel = when (mode) {
            "shortBreak" -> "Short Break"
            "longBreak" -> "Long Break"
            else -> "Focus Session"
        }
        val title = if (taskTitle != null && mode == "focus") {
            "$modeLabel · $taskTitle"
        } else {
            modeLabel
        }
        val text = "$durationMinutes min timer running"

        val builder = NotificationCompat.Builder(context, ONGOING_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(text)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setSilent(true)
            .setShowWhen(true)
            .setWhen(endAtMillis)
            .setUsesChronometer(true)
            .setChronometerCountDown(true)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setCategory(NotificationCompat.CATEGORY_PROGRESS)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(buildOpenAppPendingIntent(context))

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            nm.notify(NOTIFICATION_ID_ONGOING, builder.build())
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS not granted on Android 13+.
        }
    }

    fun showCompleteNotification(
        context: Context,
        mode: String,
        durationMinutes: Int,
        taskTitle: String?,
    ) {
        ensureChannels(context)
        val isFocus = mode == "focus"
        val title = if (isFocus) {
            "Sesi fokus selesai!"
        } else {
            "Istirahat selesai!"
        }
        val body = if (isFocus) {
            val base = "Sesi fokus $durationMinutes menit selesai. Waktunya istirahat."
            if (!taskTitle.isNullOrBlank()) "$base ($taskTitle)" else base
        } else {
            "Istirahat $durationMinutes menit selesai. Siap fokus lagi?"
        }

        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)

        val builder = NotificationCompat.Builder(context, COMPLETE_CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setColor(Color.parseColor("#6366F1"))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setCategory(NotificationCompat.CATEGORY_ALARM)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setSound(sound)
            .setVibrate(longArrayOf(0, 350, 180, 350))
            .setContentIntent(buildOpenAppPendingIntent(context))

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        try {
            nm.cancel(NOTIFICATION_ID_ONGOING)
            nm.notify(NOTIFICATION_ID_COMPLETE, builder.build())
        } catch (_: SecurityException) {
            // POST_NOTIFICATIONS not granted on Android 13+.
        }
    }
}
