package com.perdidev.hihuu

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import java.util.Calendar

/**
 * Schedules a recurring daily journal reminder notification using the sound
 * configured in [NotificationSoundManager.CATEGORY_JOURNAL].
 */
object JournalReminderScheduler {
    private const val PREFS_NAME = "hihuu_journal_reminder_prefs"
    private const val KEY_ENABLED = "journal_reminder_enabled"
    private const val KEY_HOUR = "journal_reminder_hour"
    private const val KEY_MINUTE = "journal_reminder_minute"

    const val ACTION_FIRE_JOURNAL_REMINDER = "com.perdidev.hihuu.ACTION_FIRE_JOURNAL_REMINDER"
    const val NOTIFICATION_ID = NotificationIds.JOURNAL_NOTIFICATION_ID
    private const val REQUEST_CODE = NotificationIds.JOURNAL_ALARM_REQUEST_CODE

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun isEnabled(context: Context): Boolean = prefs(context).getBoolean(KEY_ENABLED, false)
    fun getHour(context: Context): Int = prefs(context).getInt(KEY_HOUR, 21).coerceIn(0, 23)
    fun getMinute(context: Context): Int = prefs(context).getInt(KEY_MINUTE, 0).coerceIn(0, 59)

    fun configure(context: Context, enabled: Boolean, hour: Int, minute: Int) {
        val h = hour.coerceIn(0, 23)
        val m = minute.coerceIn(0, 59)
        prefs(context).edit()
            .putBoolean(KEY_ENABLED, enabled)
            .putInt(KEY_HOUR, h)
            .putInt(KEY_MINUTE, m)
            .apply()

        if (enabled) {
            scheduleNext(context, h, m)
        } else {
            cancel(context)
        }
    }

    fun computeNextTriggerMillis(hour: Int, minute: Int, nowMillis: Long = System.currentTimeMillis()): Long {
        val cal = Calendar.getInstance().apply {
            timeInMillis = nowMillis
            set(Calendar.HOUR_OF_DAY, hour)
            set(Calendar.MINUTE, minute)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        if (cal.timeInMillis <= nowMillis + 1_000L) {
            cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return cal.timeInMillis
    }

    private fun buildPendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, JournalReminderReceiver::class.java).apply {
            action = ACTION_FIRE_JOURNAL_REMINDER
        }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun buildOpenJournalPendingIntent(context: Context): PendingIntent {
        val uri = Uri.Builder()
            .scheme("hihuu")
            .authority("journal")
            .build()
        val intent = Intent(Intent.ACTION_VIEW, uri, context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            context,
            REQUEST_CODE + 1,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun scheduleNext(context: Context, hour: Int = getHour(context), minute: Int = getMinute(context)) {
        NotificationSoundManager.ensureChannelForCategory(context, NotificationSoundManager.CATEGORY_JOURNAL)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAt = computeNextTriggerMillis(hour, minute)
        val pi = buildPendingIntent(context)
        try {
            if (TaskAlarmScheduler.canScheduleExactAlarms(context)) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            } else {
                alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAt, pi)
        }
    }

    fun cancel(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, JournalReminderReceiver::class.java).apply {
            action = ACTION_FIRE_JOURNAL_REMINDER
        }
        val pi = PendingIntent.getBroadcast(
            context,
            REQUEST_CODE,
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pi != null) {
            alarmManager.cancel(pi)
            pi.cancel()
        }
    }

    fun rescheduleIfEnabled(context: Context) {
        if (isEnabled(context)) {
            scheduleNext(context, getHour(context), getMinute(context))
        }
    }

    fun showTestNotification(context: Context) {
        JournalReminderReceiver.postNotification(
            context = context,
            title = "Journal reminder",
            body = "Take a quiet moment to write today's reflection.",
        )
    }
}
