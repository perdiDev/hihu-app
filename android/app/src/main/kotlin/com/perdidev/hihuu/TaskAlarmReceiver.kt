package com.perdidev.hihuu

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.RingtoneManager
import androidx.core.app.NotificationCompat

class TaskAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != TaskAlarmScheduler.ACTION_FIRE_ALARM) return

        val taskId = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TASK_ID) ?: return
        val taskListId = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TASK_LIST_ID).orEmpty()
        val title = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TITLE) ?: "Task reminder"
        val body = intent.getStringExtra(TaskAlarmScheduler.EXTRA_BODY).orEmpty()
        val priority = intent.getStringExtra(TaskAlarmScheduler.EXTRA_PRIORITY) ?: "none"
        val snoozeMinutes = intent.getIntExtra(TaskAlarmScheduler.EXTRA_SNOOZE_MINUTES, 10)
            .coerceIn(1, 180)
        val useAlarmClock = intent.getBooleanExtra(TaskAlarmScheduler.EXTRA_USE_ALARM_CLOCK, true)

        val alarm = StoredTaskAlarm(
            taskId = taskId,
            taskListId = taskListId,
            title = title,
            body = body,
            triggerAtMillis = System.currentTimeMillis(),
            priority = priority,
            snoozeMinutes = snoozeMinutes,
            useAlarmClock = useAlarmClock,
        )

        // Remove one-shot record from store after it fires.
        TaskAlarmStore.remove(context, taskId)
        postAlarmNotification(context, alarm)
    }

    companion object {
        fun postAlarmNotification(context: Context, alarm: StoredTaskAlarm) {
            val channelId = TaskAlarmScheduler.ensureNotificationChannel(context)
            val notificationId = TaskAlarmScheduler.notificationIdFor(alarm.taskId)

            val contentIntent = TaskAlarmScheduler.buildOpenTaskPendingIntent(
                context = context,
                taskId = alarm.taskId,
                taskListId = alarm.taskListId,
            )

            val snoozeIntent = TaskAlarmScheduler.buildActionPendingIntent(
                context = context,
                action = TaskAlarmScheduler.ACTION_SNOOZE,
                alarm = alarm,
                notificationId = notificationId,
                salt = 2,
            )

            val doneIntent = TaskAlarmScheduler.buildActionPendingIntent(
                context = context,
                action = TaskAlarmScheduler.ACTION_DONE,
                alarm = alarm,
                notificationId = notificationId,
                salt = 3,
            )

            val accentColor = when (alarm.priority) {
                "high" -> Color.parseColor("#EF4444")
                "medium" -> Color.parseColor("#F59E0B")
                "low" -> Color.parseColor("#3B82F6")
                else -> Color.parseColor("#6366F1")
            }

            val soundUri = NotificationSoundManager.resolveCategorySoundUri(
                context,
                NotificationSoundManager.CATEGORY_TODO,
            ) ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)

            val contentText = alarm.body.ifBlank { "Scheduled to-do reminder" }

            val builder = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(alarm.title)
                .setContentText(contentText)
                .setStyle(NotificationCompat.BigTextStyle().bigText(contentText))
                .setColor(accentColor)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(
                    if (alarm.useAlarmClock) {
                        NotificationCompat.CATEGORY_ALARM
                    } else {
                        NotificationCompat.CATEGORY_REMINDER
                    }
                )
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setSound(soundUri)
                .setVibrate(longArrayOf(0, 400, 200, 400))
                .setContentIntent(contentIntent)
                .addAction(0, "Snooze ${alarm.snoozeMinutes}m", snoozeIntent)

            if (alarm.taskId != "__test_alarm__") {
                builder.addAction(0, "Done", doneIntent)
            }

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            try {
                nm.notify(notificationId, builder.build())
            } catch (_: SecurityException) {
                // POST_NOTIFICATIONS permission not granted on Android 13+.
            }
        }
    }
}
