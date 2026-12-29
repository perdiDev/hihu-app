package com.perdidev.hihuu

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class HabitReminderActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val habitId = intent.getStringExtra(HabitReminderScheduler.EXTRA_HABIT_ID) ?: return
        val notificationId = intent.getIntExtra(
            HabitReminderScheduler.EXTRA_NOTIFICATION_ID,
            HabitReminderScheduler.notificationIdFor(habitId),
        )

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(notificationId)

        when (intent.action) {
            HabitReminderScheduler.ACTION_HABIT_SNOOZE -> {
                val title = intent.getStringExtra(HabitReminderScheduler.EXTRA_TITLE) ?: "Habit reminder"
                val body = intent.getStringExtra(HabitReminderScheduler.EXTRA_BODY).orEmpty()
                val colorHex = intent.getStringExtra(HabitReminderScheduler.EXTRA_COLOR_HEX) ?: "#4F7CAC"
                HabitReminderScheduler.scheduleSnooze(
                    context = context,
                    habitId = habitId,
                    title = title,
                    body = body,
                    colorHex = colorHex,
                )
            }

            HabitReminderScheduler.ACTION_HABIT_DONE -> {
                HabitReminderStore.enqueuePendingDone(context, habitId)
            }
        }
    }
}
