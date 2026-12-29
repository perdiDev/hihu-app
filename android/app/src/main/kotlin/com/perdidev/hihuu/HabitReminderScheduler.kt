package com.perdidev.hihuu

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.abs

data class StoredHabitReminder(
    val habitId: String,
    val title: String,
    val body: String,
    val hour: Int,
    val minute: Int,
    val daysOfWeek: List<Int>,
    val triggerAtMillis: Long,
    val colorHex: String = "#4F7CAC",
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("habitId", habitId)
        put("title", title)
        put("body", body)
        put("hour", hour)
        put("minute", minute)
        put("daysOfWeek", JSONArray(daysOfWeek))
        put("triggerAtMillis", triggerAtMillis)
        put("colorHex", colorHex)
    }

    companion object {
        fun fromJson(obj: JSONObject): StoredHabitReminder? {
            val habitId = obj.optString("habitId").takeIf { it.isNotEmpty() } ?: return null
            val title = obj.optString("title").ifEmpty { "Habit reminder" }
            val body = obj.optString("body")
            val hour = obj.optInt("hour", 8).coerceIn(0, 23)
            val minute = obj.optInt("minute", 0).coerceIn(0, 59)
            val daysArr = obj.optJSONArray("daysOfWeek")
            val days = buildList {
                if (daysArr != null) {
                    for (i in 0 until daysArr.length()) {
                        val d = daysArr.optInt(i, -1)
                        if (d in 1..7) add(d)
                    }
                }
            }.ifEmpty { listOf(1, 2, 3, 4, 5, 6, 7) }
            val triggerAtMillis = obj.optLong("triggerAtMillis", 0L)
            val colorHex = obj.optString("colorHex", "#4F7CAC")
            return StoredHabitReminder(
                habitId = habitId,
                title = title,
                body = body,
                hour = hour,
                minute = minute,
                daysOfWeek = days,
                triggerAtMillis = triggerAtMillis,
                colorHex = colorHex,
            )
        }

        fun fromMap(map: Map<*, *>): StoredHabitReminder? {
            val habitId = (map["habitId"] as? String)?.takeIf { it.isNotEmpty() } ?: return null
            val title = (map["title"] as? String)?.takeIf { it.isNotBlank() } ?: "Habit reminder"
            val body = (map["body"] as? String).orEmpty()
            val hour = ((map["hour"] as? Number)?.toInt() ?: 8).coerceIn(0, 23)
            val minute = ((map["minute"] as? Number)?.toInt() ?: 0).coerceIn(0, 59)
            val rawDays = map["daysOfWeek"] as? List<*>
            val days = rawDays
                ?.mapNotNull { (it as? Number)?.toInt() }
                ?.filter { it in 1..7 }
                ?.distinct()
                ?.sorted()
                ?.takeIf { it.isNotEmpty() }
                ?: listOf(1, 2, 3, 4, 5, 6, 7)
            val triggerAtMillis = (map["triggerAtMillis"] as? Number)?.toLong() ?: 0L
            val colorHex = (map["colorHex"] as? String)?.takeIf { it.isNotBlank() } ?: "#4F7CAC"
            return StoredHabitReminder(
                habitId = habitId,
                title = title,
                body = body,
                hour = hour,
                minute = minute,
                daysOfWeek = days,
                triggerAtMillis = triggerAtMillis,
                colorHex = colorHex,
            )
        }
    }
}

object HabitReminderStore {
    private const val PREFS_NAME = "hihuu_habit_reminder_prefs"
    private const val KEY_REMINDERS = "scheduled_habit_reminders_json"
    private const val KEY_PENDING_DONE = "pending_done_habit_ids_json"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun getAll(context: Context): List<StoredHabitReminder> {
        val raw = prefs(context).getString(KEY_REMINDERS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    StoredHabitReminder.fromJson(obj)?.let(::add)
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    fun getById(context: Context, habitId: String): StoredHabitReminder? =
        getAll(context).firstOrNull { it.habitId == habitId }

    @Synchronized
    fun saveAll(context: Context, reminders: List<StoredHabitReminder>) {
        val array = JSONArray()
        reminders.forEach { array.put(it.toJson()) }
        prefs(context).edit().putString(KEY_REMINDERS, array.toString()).apply()
    }

    @Synchronized
    fun upsert(context: Context, reminder: StoredHabitReminder) {
        val remaining = getAll(context).filterNot { it.habitId == reminder.habitId }
        saveAll(context, remaining + reminder)
    }

    @Synchronized
    fun clear(context: Context) {
        prefs(context).edit().remove(KEY_REMINDERS).apply()
    }

    @Synchronized
    fun enqueuePendingDone(context: Context, habitId: String) {
        val existing = getPendingDone(context).filterNot { it == habitId }
        val updated = existing + habitId
        prefs(context).edit().putString(KEY_PENDING_DONE, JSONArray(updated).toString()).apply()
    }

    @Synchronized
    fun getPendingDone(context: Context): List<String> {
        val raw = prefs(context).getString(KEY_PENDING_DONE, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val id = array.optString(i)
                    if (id.isNotEmpty()) add(id)
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    fun drainPendingDone(context: Context): List<String> {
        val ids = getPendingDone(context)
        if (ids.isNotEmpty()) {
            prefs(context).edit().remove(KEY_PENDING_DONE).apply()
        }
        return ids
    }
}

object HabitReminderScheduler {
    const val CHANNEL_ID = "habit_reminders_channel"
    private const val CHANNEL_NAME = "Habit Reminders"
    private const val CHANNEL_DESC = "Daily and scheduled reminders for your habits"

    const val EXTRA_HABIT_ID = "extra_habit_id"
    const val EXTRA_TITLE = "extra_habit_title"
    const val EXTRA_BODY = "extra_habit_body"
    const val EXTRA_COLOR_HEX = "extra_habit_color_hex"
    const val EXTRA_NOTIFICATION_ID = "extra_habit_notification_id"
    const val EXTRA_IS_SNOOZE = "extra_habit_is_snooze"

    const val ACTION_FIRE_HABIT_REMINDER = "com.perdidev.hihuu.ACTION_FIRE_HABIT_REMINDER"
    const val ACTION_HABIT_SNOOZE = "com.perdidev.hihuu.ACTION_HABIT_SNOOZE"
    const val ACTION_HABIT_DONE = "com.perdidev.hihuu.ACTION_HABIT_DONE"

    const val DEFAULT_SNOOZE_MINUTES = 15

    fun notificationIdFor(habitId: String): Int {
        val hash = abs(habitId.hashCode())
        return 2_000_000 + (hash % 1_000_000)
    }

    private fun alarmRequestCode(habitId: String, isSnooze: Boolean = false): Int =
        if (isSnooze) notificationIdFor(habitId) + 1_000_000 else notificationIdFor(habitId)

    private fun actionRequestCode(habitId: String, salt: Int): Int =
        (notificationIdFor(habitId) % 100_000) * 31 + salt + 5_000_000

    fun ensureNotificationChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (nm.getNotificationChannel(CHANNEL_ID) != null) return

        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = CHANNEL_DESC
            enableVibration(true)
            vibrationPattern = longArrayOf(0, 250, 150, 250)
            setShowBadge(true)
            lockscreenVisibility = android.app.Notification.VISIBILITY_PUBLIC
        }
        nm.createNotificationChannel(channel)
    }

    /**
     * Computes the next strictly-future trigger time in millis for [hour]:[minute]
     * on one of [daysOfWeek] (ISO 1=Mon .. 7=Sun).
     */
    fun computeNextTriggerMillis(
        hour: Int,
        minute: Int,
        daysOfWeek: List<Int>,
        nowMillis: Long = System.currentTimeMillis(),
    ): Long {
        val validDays = daysOfWeek.filter { it in 1..7 }.toSet().ifEmpty { setOf(1, 2, 3, 4, 5, 6, 7) }
        for (offset in 0..7) {
            val cal = Calendar.getInstance().apply {
                timeInMillis = nowMillis
                add(Calendar.DAY_OF_YEAR, offset)
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val isoDay = when (cal.get(Calendar.DAY_OF_WEEK)) {
                Calendar.MONDAY -> 1
                Calendar.TUESDAY -> 2
                Calendar.WEDNESDAY -> 3
                Calendar.THURSDAY -> 4
                Calendar.FRIDAY -> 5
                Calendar.SATURDAY -> 6
                Calendar.SUNDAY -> 7
                else -> 1
            }
            if (isoDay in validDays && cal.timeInMillis > nowMillis + 1_000L) {
                return cal.timeInMillis
            }
        }
        return nowMillis + 24L * 60L * 60L * 1000L
    }

    fun buildOpenHabitsPendingIntent(context: Context, habitId: String): PendingIntent {
        val uri = Uri.Builder()
            .scheme("hihuu")
            .authority("habits")
            .appendQueryParameter("habitId", habitId)
            .build()
        val intent = Intent(Intent.ACTION_VIEW, uri, context, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        return PendingIntent.getActivity(
            context,
            actionRequestCode(habitId, 1),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun buildActionPendingIntent(
        context: Context,
        action: String,
        habitId: String,
        title: String,
        body: String,
        colorHex: String,
        notificationId: Int,
        salt: Int,
    ): PendingIntent {
        val intent = Intent(context, HabitReminderActionReceiver::class.java).apply {
            this.action = action
            putExtra(EXTRA_HABIT_ID, habitId)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
            putExtra(EXTRA_COLOR_HEX, colorHex)
            putExtra(EXTRA_NOTIFICATION_ID, notificationId)
        }
        return PendingIntent.getBroadcast(
            context,
            actionRequestCode(habitId, salt),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun buildAlarmPendingIntent(
        context: Context,
        habitId: String,
        title: String,
        body: String,
        colorHex: String,
        isSnooze: Boolean = false,
    ): PendingIntent {
        val intent = Intent(context, HabitReminderReceiver::class.java).apply {
            action = ACTION_FIRE_HABIT_REMINDER
            putExtra(EXTRA_HABIT_ID, habitId)
            putExtra(EXTRA_TITLE, title)
            putExtra(EXTRA_BODY, body)
            putExtra(EXTRA_COLOR_HEX, colorHex)
            putExtra(EXTRA_IS_SNOOZE, isSnooze)
        }
        return PendingIntent.getBroadcast(
            context,
            alarmRequestCode(habitId, isSnooze),
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    fun scheduleReminder(
        context: Context,
        reminder: StoredHabitReminder,
        persist: Boolean = true,
    ) {
        ensureNotificationChannel(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAt = reminder.triggerAtMillis.coerceAtLeast(System.currentTimeMillis() + 1_000L)
        val pendingIntent = buildAlarmPendingIntent(
            context = context,
            habitId = reminder.habitId,
            title = reminder.title,
            body = reminder.body,
            colorHex = reminder.colorHex,
            isSnooze = false,
        )

        scheduleAt(context, alarmManager, triggerAt, pendingIntent)

        if (persist) {
            HabitReminderStore.upsert(context, reminder.copy(triggerAtMillis = triggerAt))
        }
    }

    fun scheduleSnooze(
        context: Context,
        habitId: String,
        title: String,
        body: String,
        colorHex: String,
        delayMinutes: Int = DEFAULT_SNOOZE_MINUTES,
    ) {
        ensureNotificationChannel(context)
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val triggerAt = System.currentTimeMillis() + delayMinutes * 60_000L
        val pendingIntent = buildAlarmPendingIntent(
            context = context,
            habitId = habitId,
            title = title,
            body = body,
            colorHex = colorHex,
            isSnooze = true,
        )
        scheduleAt(context, alarmManager, triggerAt, pendingIntent)
    }

    private fun scheduleAt(
        context: Context,
        alarmManager: AlarmManager,
        triggerAt: Long,
        pendingIntent: PendingIntent,
    ) {
        try {
            if (TaskAlarmScheduler.canScheduleExactAlarms(context)) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    triggerAt,
                    pendingIntent,
                )
            } else {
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
    }

    fun cancelReminder(context: Context, habitId: String) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (isSnooze in listOf(false, true)) {
            val intent = Intent(context, HabitReminderReceiver::class.java).apply {
                action = ACTION_FIRE_HABIT_REMINDER
            }
            val pi = PendingIntent.getBroadcast(
                context,
                alarmRequestCode(habitId, isSnooze),
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE,
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }
    }

    fun cancelAll(context: Context) {
        val existing = HabitReminderStore.getAll(context)
        existing.forEach { cancelReminder(context, it.habitId) }
        HabitReminderStore.clear(context)
    }

    fun reconcileReminders(context: Context, nextReminders: List<StoredHabitReminder>): Int {
        ensureNotificationChannel(context)
        val existing = HabitReminderStore.getAll(context)
        val distinctNext = nextReminders.distinctBy { it.habitId }
        val nextIds = distinctNext.mapTo(hashSetOf()) { it.habitId }

        existing.forEach { old ->
            if (old.habitId !in nextIds) {
                cancelReminder(context, old.habitId)
            }
        }

        val now = System.currentTimeMillis()
        val updated = distinctNext.map { r ->
            val trigger = if (r.triggerAtMillis > now + 1_000L) {
                r.triggerAtMillis
            } else {
                computeNextTriggerMillis(r.hour, r.minute, r.daysOfWeek, now)
            }
            val scheduled = r.copy(triggerAtMillis = trigger)
            scheduleReminder(context, scheduled, persist = false)
            scheduled
        }

        HabitReminderStore.saveAll(context, updated)
        return updated.size
    }

    fun rescheduleAllFromStore(context: Context) {
        ensureNotificationChannel(context)
        val now = System.currentTimeMillis()
        val stored = HabitReminderStore.getAll(context)
        val updated = stored.map { r ->
            val nextTrigger = computeNextTriggerMillis(r.hour, r.minute, r.daysOfWeek, now)
            val next = r.copy(triggerAtMillis = nextTrigger)
            scheduleReminder(context, next, persist = false)
            next
        }
        HabitReminderStore.saveAll(context, updated)
    }
}
