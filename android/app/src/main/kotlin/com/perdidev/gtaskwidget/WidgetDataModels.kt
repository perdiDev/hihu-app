package com.perdidev.gtaskwidget

import android.content.Context
import android.content.res.Configuration
import android.graphics.Color
import org.json.JSONArray
import org.json.JSONObject
import kotlin.math.roundToInt

data class WidgetTaskItem(
    val id: String,
    val taskListId: String,
    val title: String,
    val priority: String,
    val isCompleted: Boolean,
    val due: String?,
    val isOverdue: Boolean,
    val isDueToday: Boolean,
    val subtaskTotal: Int,
    val subtaskDone: Int,
) {
    fun priorityColor(): Int = when (priority) {
        "high" -> Color.parseColor("#EF4444")
        "medium" -> Color.parseColor("#F59E0B")
        "low" -> Color.parseColor("#10B981")
        else -> Color.TRANSPARENT
    }
}

data class WidgetVisualConfig(
    val themePreference: String = "dark",
    val backgroundOpacity: Double = 0.88,
    val accentColorHex: String = "#4F8CFF",
    val compactMode: Boolean = false,
    val showCompleted: Boolean = false,
    val showDueDate: Boolean = true,
    val showPriority: Boolean = true,
) {
    fun isDark(context: Context): Boolean = when (themePreference) {
        "light" -> false
        "system" -> {
            val nightMode =
                context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
            nightMode == Configuration.UI_MODE_NIGHT_YES
        }
        else -> true
    }

    fun accentColor(): Int = try {
        Color.parseColor(accentColorHex)
    } catch (_: IllegalArgumentException) {
        Color.parseColor("#4F8CFF")
    }

    fun backgroundColor(context: Context): Int {
        val base = if (isDark(context)) Color.parseColor("#141820") else Color.WHITE
        val alpha = (backgroundOpacity.coerceIn(0.25, 1.0) * 255.0).roundToInt()
        return Color.argb(alpha, Color.red(base), Color.green(base), Color.blue(base))
    }
}

data class WidgetSnapshot(
    val isSignedIn: Boolean = false,
    val listId: String = "",
    val listTitle: String = "Google Tasks",
    val pendingCount: Int = 0,
    val lastSyncedAt: String? = null,
    val errorMessage: String? = null,
    val config: WidgetVisualConfig = WidgetVisualConfig(),
    val tasks: List<WidgetTaskItem> = emptyList(),
) {
    companion object {
        const val PAYLOAD_KEY = "gtask_widget_payload"

        fun fromJson(raw: String?): WidgetSnapshot {
            if (raw.isNullOrBlank()) return WidgetSnapshot()
            return try {
                val root = JSONObject(raw)
                val cfgObj = root.optJSONObject("config") ?: JSONObject()
                val config = WidgetVisualConfig(
                    themePreference = cfgObj.optString("themePreference", "dark"),
                    backgroundOpacity = cfgObj.optDouble("backgroundOpacity", 0.88),
                    accentColorHex = cfgObj.optString("accentColorHex", "#4F8CFF"),
                    compactMode = cfgObj.optBoolean("compactMode", false),
                    showCompleted = cfgObj.optBoolean("showCompleted", false),
                    showDueDate = cfgObj.optBoolean("showDueDate", true),
                    showPriority = cfgObj.optBoolean("showPriority", true),
                )

                val tasksArray: JSONArray = root.optJSONArray("tasks") ?: JSONArray()
                val tasks = mutableListOf<WidgetTaskItem>()
                for (i in 0 until tasksArray.length()) {
                    val item = tasksArray.optJSONObject(i) ?: continue
                    tasks.add(
                        WidgetTaskItem(
                            id = item.optString("id"),
                            taskListId = item.optString("taskListId"),
                            title = item.optString("title"),
                            priority = item.optString("priority", "none"),
                            isCompleted = item.optBoolean("isCompleted", false),
                            due = if (item.isNull("due")) null else item.optString("due"),
                            isOverdue = item.optBoolean("isOverdue", false),
                            isDueToday = item.optBoolean("isDueToday", false),
                            subtaskTotal = item.optInt("subtaskTotal", 0),
                            subtaskDone = item.optInt("subtaskDone", 0),
                        )
                    )
                }

                WidgetSnapshot(
                    isSignedIn = root.optBoolean("isSignedIn", false),
                    listId = root.optString("listId", ""),
                    listTitle = root.optString("listTitle", "Google Tasks"),
                    pendingCount = root.optInt("pendingCount", 0),
                    lastSyncedAt = if (root.isNull("lastSyncedAt")) null else root.optString("lastSyncedAt"),
                    errorMessage = if (root.isNull("errorMessage")) null else root.optString("errorMessage"),
                    config = config,
                    tasks = tasks,
                )
            } catch (_: Exception) {
                WidgetSnapshot()
            }
        }

        /**
         * Optimistically flips a task's `isCompleted` flag and updates `pendingCount`
         * directly inside the cached JSON payload so the widget reflects taps immediately
         * before the background Google Tasks sync finishes.
         */
        fun toggleTaskInJson(raw: String?, taskId: String, nextCompleted: Boolean): String? {
            if (raw.isNullOrBlank()) return null
            return try {
                val root = JSONObject(raw)
                val tasksArray = root.optJSONArray("tasks") ?: return null
                var updated = false
                var pendingCount = 0

                for (i in 0 until tasksArray.length()) {
                    val item = tasksArray.optJSONObject(i) ?: continue
                    if (item.optString("id") == taskId) {
                        item.put("isCompleted", nextCompleted)
                        updated = true
                    }
                    if (!item.optBoolean("isCompleted", false)) {
                        pendingCount++
                    }
                }

                if (!updated) return null
                root.put("pendingCount", pendingCount)
                root.toString()
            } catch (_: Exception) {
                null
            }
        }
    }
}
