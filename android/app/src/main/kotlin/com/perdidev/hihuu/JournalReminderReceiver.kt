package com.perdidev.hihuu

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import androidx.core.app.NotificationCompat

class JournalReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != JournalReminderScheduler.ACTION_FIRE_JOURNAL_REMINDER) return
        postNotification(
            context = context,
            title = "Daily Journal",
            body = "Time to reflect on your day and capture your thoughts.",
        )
        // Schedule the next day's reminder if still enabled.
        JournalReminderScheduler.rescheduleIfEnabled(context)
    }

    companion object {
        fun postNotification(
            context: Context,
            title: String,
            body: String,
        ) {
            val channelId = NotificationSoundManager.ensureChannelForCategory(
                context,
                NotificationSoundManager.CATEGORY_JOURNAL,
            )
            val soundUri = NotificationSoundManager.resolveCategorySoundUri(
                context,
                NotificationSoundManager.CATEGORY_JOURNAL,
            )
            val contentIntent = JournalReminderScheduler.buildOpenJournalPendingIntent(context)

            val notification = NotificationCompat.Builder(context, channelId)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setStyle(NotificationCompat.BigTextStyle().bigText(body))
                .setColor(Color.parseColor("#8B5CF6"))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setCategory(NotificationCompat.CATEGORY_REMINDER)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setAutoCancel(true)
                .setSound(soundUri)
                .setVibrate(longArrayOf(0, 200, 120, 200))
                .setContentIntent(contentIntent)
                .build()

            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            try {
                nm.notify(JournalReminderScheduler.NOTIFICATION_ID, notification)
            } catch (_: SecurityException) {
                // POST_NOTIFICATIONS permission not granted on Android 13+.
            }
        }
    }
}
