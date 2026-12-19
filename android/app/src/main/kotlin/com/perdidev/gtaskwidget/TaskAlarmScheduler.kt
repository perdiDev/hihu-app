package com.perdidev.gtaskwidget

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.ContextCompat
import kotlin.math.abs

object TaskAlarmScheduler {
    const val CHANNEL_ID = "task_alarms_channel"
    private const val CHANNEL_NAME = "Task Alarms & Reminders"
    private const val CHANNEL_DESC = "Reminders and alarms for scheduled to-do tasks"

    const val EXTRA_TASK_ID = "extra_task_id"
    const val EXTRA_TASK_LIST_ID = "extra_task_list_id"
    const val EXTRA_TITLE = "extra_title"
    const val EXTRA_BODY = "extra_body"
    const val EXTRA_PRIORITY = "extra_priority"
    const val EXTRA_SNOOZE_MINUTES = "extra_snooze_minutes"
    const val EXTRA_USE_ALARM_CLOCK = "extra_use_alarm_clock"
    const val EXTRA_NOTIFICATION_ID = "extra_notification_id"

    const val ACTION_FIRE_ALARM = "com.perdidev.gtaskwidget.ACTION_FIRE_ALARM"
    const val ACTION_SNOOZE = "com.perdidev.gtaskwidget.ACTION_SNOOZE"
    const val ACTION_DONE = "com.perdidev.gtaskwidget.ACTION_DONE"

    fun notificationIdFor(taskId: String): Int {
        // Keep IDs positive and well inside signed 32-bit int range, avoiding 0.
        val hash = abs(taskId.hashCode())
        return if (hash == 0) 1001 else (hash % 1_000_000) + 1000
    }

    private fun alarmRequestCode(taskId: String): Int = notificationIdFor(taskId)

    private fun actionRequestCode(taskId: String, salt: Int): Int =
        notificationIdFor(taskId) * 31 + salt

    fun ensureNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return

        val alarmSound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ALARM)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = CHANNEL_DESC
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 400, 200, 400)
            enableLights(true)
            setShowBadge(true)
            setSound(alarmSound, audioAttributes)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        }
        nm.createNotificationChannel(channel)
    }

    fun hasNotificationPermission(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
        } else {
            true
        }
    }

    fun canScheduleExactAlarms(context: Context): Boolean {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            alarmManager.canScheduleExactAlarms()
        } else {
            true
        }
    }

    fun openExactAlarmSettings(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM).apply {
                data = Uri.parse("package:${context.packageName}")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
    }

    fun openNotificationSettings(context: Context) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:${context.packageName}")
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        context.startActivity(intent)
    }

    private fun buildAlarmPendingIntent(
        context: Context,
        alarm: StoredTaskAlarm,
    ): PendingIntent {
        val intent = Intent(context, TaskAlarmReceiver::class.java).apply {
            action = ACTION_FIRE_ALARM
            putExtra(EXTRA_TASK_ID, alarm.taskId)
            putExtra(EXTRA_TASK_LIST_ID, alarm.taskListId)
            putExtra(EXTRA_TITLE, alarm.title)
            putExtra(EXTRA_BODY, alarm.body)
            putExtra(EXTRA_PRIORITY, alarm.priority)
            putExtra(EXTRA_SNOOZE_MINUTES, alarm.snoozeMinutes)
            putExtra(EXTRA_USE_ALARM_CLOCK, alarm.useAlarmClock)
        }
        return PendingIntent.getBroadcast(
            context,
            alarmRequestCode(alarm.taskId),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildShowAppPendingIntent(
        context: Context,
        taskId: String,
        taskListId: String,
    ): PendingIntent {
        val uri = Uri.Builder()
            .scheme("gtaskwidget")
            .authority("task")
            .appendQueryParameter("taskId", taskId)
            .appendQueryParameter("listId", taskListId)
            .build()
        val intent = Intent(Intent.ACTION_VIEW, uri, context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            context,
            actionRequestCode(taskId, 1),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun buildOpenTaskPendingIntent(
        context: Context,
        taskId: String,
        taskListId: String,
    ): PendingIntent = buildShowAppPendingIntent(context, taskId, taskListId)

    fun buildActionPendingIntent(
        context: Context,
        action: String,
        alarm: StoredTaskAlarm,
        notificationId: Int,
        salt: Int,
    ): PendingIntent {
        val intent = Intent(context, TaskAlarmActionReceiver::class.java).apply {
            this.action = action
            putExtra(EXTRA_TASK_ID, alarm.taskId)
            putExtra(EXTRA_TASK_LIST_ID, alarm.taskListId)
            putExtra(EXTRA_TITLE, alarm.title)
            putExtra(EXTRA_BODY, alarm.body)
            putExtra(EXTRA_PRIORITY, alarm.priority)
            putExtra(EXTRA_SNOOZE_MINUTES, alarm.snoozeMinutes)
            putExtra(EXTRA_USE_ALARM_CLOCK, alarm.useAlarmClock)
            putExtra(EXTRA_NOTIFICATION_ID, notificationId)
        }
        return PendingIntent.getBroadcast(
            context,
            actionRequestCode(alarm.taskId, salt),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun scheduleAlarm(context: Context, alarm: StoredTaskAlarm, persist: Boolean = true) {
        ensureNotificationChannel(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val pendingIntent = buildAlarmPendingIntent(context, alarm)
        val triggerAt = alarm.triggerAtMillis.coerceAtLeast(System.currentTimeMillis() + 1_000L)

        try {
            val canExact = canScheduleExactAlarms(context)
            if (alarm.useAlarmClock && canExact) {
                val showIntent = buildShowAppPendingIntent(context, alarm.taskId, alarm.taskListId)
                val info = AlarmManager.AlarmClockInfo(triggerAt, showIntent)
                alarmManager.setAlarmClock(info, pendingIntent)
            } else if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            } else {
                // Graceful fallback when exact alarm permission is revoked/not granted.
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            }
        } catch (_: SecurityException) {
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                triggerAt,
                pendingIntent,
            )
        }

        if (persist) {
            TaskAlarmStore.upsert(context, alarm.copy(triggerAtMillis = triggerAt))
        }
    }

    fun cancelAlarm(context: Context, taskId: String, persist: Boolean = true) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, TaskAlarmReceiver::class.java).apply {
            action = ACTION_FIRE_ALARM
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            alarmRequestCode(taskId),
            intent,
            PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
        )
        if (pendingIntent != null) {
            alarmManager.cancel(pendingIntent)
            pendingIntent.cancel()
        }
        if (persist) {
            TaskAlarmStore.remove(context, taskId)
        }
    }

    fun cancelAll(context: Context) {
        val existing = TaskAlarmStore.getAll(context)
        existing.forEach { cancelAlarm(context, it.taskId, persist = false) }
        TaskAlarmStore.clear(context)
    }

    /**
     * Atomically replaces the scheduled alarm set with [nextAlarms].
     */
    fun reconcileAlarms(context: Context, nextAlarms: List<StoredTaskAlarm>): Int {
        ensureNotificationChannel(context)
        val now = System.currentTimeMillis()
        val validNext = nextAlarms
            .filter { it.triggerAtMillis > now - 60_000L }
            .distinctBy { it.taskId }
            .sortedBy { it.triggerAtMillis }

        val existing = TaskAlarmStore.getAll(context)
        val nextIds = validNext.mapTo(hashSetOf()) { it.taskId }

        existing.forEach { old ->
            if (old.taskId !in nextIds) {
                cancelAlarm(context, old.taskId, persist = false)
            }
        }

        validNext.forEach { alarm ->
            scheduleAlarm(context, alarm, persist = false)
        }

        TaskAlarmStore.saveAll(context, validNext)
        return validNext.size
    }

    fun rescheduleAllFromStore(context: Context) {
        ensureNotificationChannel(context)
        val now = System.currentTimeMillis()
        val stored = TaskAlarmStore.getAll(context)
        val valid = stored.filter { it.triggerAtMillis > now }
        valid.forEach { alarm ->
            scheduleAlarm(context, alarm, persist = false)
        }
        TaskAlarmStore.saveAll(context, valid)
    }

    fun showTestNotification(context: Context) {
        ensureNotificationChannel(context)
        val testAlarm = StoredTaskAlarm(
            taskId = "__test_alarm__",
            taskListId = "",
            title = "Test task alarm",
            body = "Notifications and alarms are working properly.",
            triggerAtMillis = System.currentTimeMillis(),
            priority = "high",
            snoozeMinutes = 5,
            useAlarmClock = true,
        )
        TaskAlarmReceiver.postAlarmNotification(context, testAlarm)
    }
}
