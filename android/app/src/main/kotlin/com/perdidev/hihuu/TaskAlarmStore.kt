package com.perdidev.hihuu

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

data class StoredTaskAlarm(
    val taskId: String,
    val taskListId: String,
    val title: String,
    val body: String,
    val triggerAtMillis: Long,
    val priority: String = "none",
    val snoozeMinutes: Int = 10,
    val useAlarmClock: Boolean = true,
    val triggerYear: Int = -1,
    val triggerMonth: Int = -1,
    val triggerDay: Int = -1,
    val triggerHour: Int = -1,
    val triggerMinute: Int = -1,
) {
    val hasLocalWallClock: Boolean
        get() = triggerYear > 0 && triggerMonth in 1..12 && triggerDay in 1..31 &&
            triggerHour in 0..23 && triggerMinute in 0..59

    fun toJson(): JSONObject = JSONObject().apply {
        put("taskId", taskId)
        put("taskListId", taskListId)
        put("title", title)
        put("body", body)
        put("triggerAtMillis", triggerAtMillis)
        put("priority", priority)
        put("snoozeMinutes", snoozeMinutes)
        put("useAlarmClock", useAlarmClock)
        if (hasLocalWallClock) {
            put("triggerYear", triggerYear)
            put("triggerMonth", triggerMonth)
            put("triggerDay", triggerDay)
            put("triggerHour", triggerHour)
            put("triggerMinute", triggerMinute)
        }
    }

    companion object {
        fun fromJson(obj: JSONObject): StoredTaskAlarm? {
            val taskId = obj.optString("taskId").takeIf { it.isNotEmpty() } ?: return null
            val taskListId = obj.optString("taskListId")
            val title = obj.optString("title").ifEmpty { "Task reminder" }
            val body = obj.optString("body")
            val triggerAtMillis = obj.optLong("triggerAtMillis", 0L)
            if (triggerAtMillis <= 0L) return null
            val priority = obj.optString("priority", "none")
            val snoozeMinutes = obj.optInt("snoozeMinutes", 10).coerceIn(1, 180)
            val useAlarmClock = obj.optBoolean("useAlarmClock", true)
            return StoredTaskAlarm(
                taskId = taskId,
                taskListId = taskListId,
                title = title,
                body = body,
                triggerAtMillis = triggerAtMillis,
                priority = priority,
                snoozeMinutes = snoozeMinutes,
                useAlarmClock = useAlarmClock,
                triggerYear = obj.optInt("triggerYear", -1),
                triggerMonth = obj.optInt("triggerMonth", -1),
                triggerDay = obj.optInt("triggerDay", -1),
                triggerHour = obj.optInt("triggerHour", -1),
                triggerMinute = obj.optInt("triggerMinute", -1),
            )
        }

        private fun optIntFromMap(map: Map<*, *>, key: String): Int = when (val v = map[key]) {
            is Int -> v
            is Long -> v.toInt()
            is Double -> v.toInt()
            else -> -1
        }

        fun fromMap(map: Map<*, *>): StoredTaskAlarm? {
            val taskId = (map["taskId"] as? String)?.takeIf { it.isNotEmpty() } ?: return null
            val taskListId = (map["taskListId"] as? String).orEmpty()
            val title = (map["title"] as? String)?.takeIf { it.isNotBlank() } ?: "Task reminder"
            val body = (map["body"] as? String).orEmpty()
            val triggerRaw = map["triggerAtMillis"]
            val triggerAtMillis = when (triggerRaw) {
                is Long -> triggerRaw
                is Int -> triggerRaw.toLong()
                is Double -> triggerRaw.toLong()
                else -> 0L
            }
            if (triggerAtMillis <= 0L) return null
            val priority = (map["priority"] as? String) ?: "none"
            val snoozeRaw = map["snoozeMinutes"]
            val snoozeMinutes = when (snoozeRaw) {
                is Int -> snoozeRaw
                is Long -> snoozeRaw.toInt()
                is Double -> snoozeRaw.toInt()
                else -> 10
            }.coerceIn(1, 180)
            val useAlarmClock = (map["useAlarmClock"] as? Boolean) ?: true
            return StoredTaskAlarm(
                taskId = taskId,
                taskListId = taskListId,
                title = title,
                body = body,
                triggerAtMillis = triggerAtMillis,
                priority = priority,
                snoozeMinutes = snoozeMinutes,
                useAlarmClock = useAlarmClock,
                triggerYear = optIntFromMap(map, "triggerYear"),
                triggerMonth = optIntFromMap(map, "triggerMonth"),
                triggerDay = optIntFromMap(map, "triggerDay"),
                triggerHour = optIntFromMap(map, "triggerHour"),
                triggerMinute = optIntFromMap(map, "triggerMinute"),
            )
        }
    }
}

data class PendingDoneAction(
    val taskId: String,
    val taskListId: String,
)

/**
 * Persists scheduled task alarms and pending notification "Done" actions in
 * SharedPreferences so alarms survive process death, reboots, and updates.
 */
object TaskAlarmStore {
    private const val PREFS_NAME = "gtask_alarm_prefs"
    private const val KEY_ALARMS = "scheduled_alarms_json"
    private const val KEY_PENDING_DONE = "pending_done_actions_json"

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    @Synchronized
    fun getAll(context: Context): List<StoredTaskAlarm> {
        val raw = prefs(context).getString(KEY_ALARMS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    StoredTaskAlarm.fromJson(obj)?.let(::add)
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    fun saveAll(context: Context, alarms: List<StoredTaskAlarm>) {
        val array = JSONArray()
        alarms.forEach { array.put(it.toJson()) }
        prefs(context).edit().putString(KEY_ALARMS, array.toString()).apply()
    }

    @Synchronized
    fun upsert(context: Context, alarm: StoredTaskAlarm) {
        val remaining = getAll(context).filterNot { it.taskId == alarm.taskId }
        saveAll(context, remaining + alarm)
    }

    @Synchronized
    fun remove(context: Context, taskId: String) {
        val remaining = getAll(context).filterNot { it.taskId == taskId }
        saveAll(context, remaining)
    }

    @Synchronized
    fun clear(context: Context) {
        prefs(context).edit().remove(KEY_ALARMS).apply()
    }

    @Synchronized
    fun enqueuePendingDone(context: Context, taskId: String, taskListId: String) {
        val existing = getPendingDone(context).filterNot { it.taskId == taskId }
        val updated = existing + PendingDoneAction(taskId = taskId, taskListId = taskListId)
        val array = JSONArray()
        updated.forEach { action ->
            array.put(
                JSONObject().apply {
                    put("taskId", action.taskId)
                    put("taskListId", action.taskListId)
                }
            )
        }
        prefs(context).edit().putString(KEY_PENDING_DONE, array.toString()).apply()
    }

    @Synchronized
    fun getPendingDone(context: Context): List<PendingDoneAction> {
        val raw = prefs(context).getString(KEY_PENDING_DONE, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val taskId = obj.optString("taskId").takeIf { it.isNotEmpty() } ?: continue
                    add(
                        PendingDoneAction(
                            taskId = taskId,
                            taskListId = obj.optString("taskListId"),
                        )
                    )
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    fun drainPendingDone(context: Context): List<PendingDoneAction> {
        val actions = getPendingDone(context)
        if (actions.isNotEmpty()) {
            prefs(context).edit().remove(KEY_PENDING_DONE).apply()
        }
        return actions
    }
}
