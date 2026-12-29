package com.perdidev.hihuu

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import androidx.core.app.NotificationCompat

class HabitReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != HabitReminderScheduler.ACTION_FIRE_HABIT_REMINDER) return

        val habitId = intent.getStringExtra(HabitReminderScheduler.EXTRA_HABIT_ID) ?: return
        val title = intent.getStringExtra(HabitReminderScheduler.EXTRA_TITLE) ?: "Habit reminder"
        val body = intent.getStringExtra(HabitReminderScheduler.EXTRA_BODY).orEmpty()
        val colorHex = intent.getStringExtra(HabitReminderScheduler.EXTRA_COLOR_HEX) ?: "#4F7CAC"
        val isSnooze = intent.getBooleanExtra(HabitReminderScheduler.EXTRA_IS_SNOOZE, false)

        postNotification(context, habitId, title, body, colorHex)

        // Automatically schedule the next recurring occurrence for non-snooze triggers.
        if (!isSnooze) {
            val stored = HabitReminderStore.getById(context, habitId)
            if (stored != null) {
                val nextTrigger = HabitReminderScheduler.computeNextTriggerMillis(
                    hour = stored.hour,
                    minute = stored.minute,
                    daysOfWeek = stored.daysOfWeek,
                    nowMillis = System.currentTimeMillis() + 60_000L,
                )
                HabitReminderScheduler.scheduleReminder(
                    context = context,
                    reminder = stored.copy(triggerAtMillis = nextTrigger),
                    persist = true,
                )
            }
        }
    }

    companion object {
        fun postNotification(
            context: Context,
            habitId: String,
            title: String,
            body: String,
            colorHex: String,
        ) {
            val channelId = HabitReminderScheduler.ensureNotificationChannel(context)
            val soundUri = NotificationSoundManager.resolveCategorySoundUri(
                context,
                NotificationSoundManager.CATEGORY_HABIT,
            )
            val notificationId = HabitReminderScheduler.notificationIdFor(habitId)

            val contentIntent = HabitReminderScheduler.buildOpenHabitsPendingIntent(
                context = context,
                habitId = habitId,
            )

            val snoozeIntent = HabitReminderScheduler.buildActionPendingIntent(
                context = context,
                action = HabitReminderScheduler.ACTION_HABIT_SNOOZE,
                habitId = habitId,
                title = title,
                body = body,
                colorHex = colorHex,
                notificationId = notificationId,
                salt = 2,
            )

            val doneIntent = HabitReminderScheduler.buildActionPendingIntent(
                context = context,
                action = HabitReminderScheduler.ACTION_HABIT_DONE,
                habitId = habitId,
                title = title,
                body = body,
                colorHex = colorHex,
                notificationId = notificationId,
                salt = 3,
            )

            val accentColor = try {
                Color.parseColor(colorHex)
            } catch (_: Exception) {
                Color.parseColor("#4F7CAC")
            }

            val contentText = body.ifBlank { "Time for your habit" }

            val notification = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(contentText)
                .setStyle(NotificationCompat.BigTextStyle().bigText(contentText))
                .setColor(accentColor)
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setSound(soundUri)
                .setVibrate(longArrayOf(0, 250, 150, 250))
                .setContentIntent(contentIntent)
                .addAction(
                    0,
                    "Snooze ${HabitReminderScheduler.DEFAULT_SNOOZE_MINUTES}m",
                    snoozeIntent,
                )
                .addAction(0, "Done", doneIntent)
                .build()

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            try {
                nm.notify(notificationId, notification)
            } catch (_: SecurityException) {
                // POST_NOTIFICATIONS permission not granted on Android 13+.
            }
        }
    }
}
