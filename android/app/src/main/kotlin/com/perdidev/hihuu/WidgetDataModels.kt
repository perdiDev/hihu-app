package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.ComponentName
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
    val dueTime: String? = null,
    val repeatDays: List<Int> = emptyList(),
    val repeatLabel: String = "",
    val isStarred: Boolean = false,
    val remindBeforeMinutes: Int = 60,
    val isOverdue: Boolean,
    val overdueDays: Int,
    val isDueToday: Boolean,
    val subtaskTotal: Int,
    val subtaskDone: Int,
    val categoryTitle: String = "",
) {
    fun priorityColor(): Int = when (priority) {
        "high" -> Color.parseColor("#EF4444")
        "medium" -> Color.parseColor("#F59E0B")
        "low" -> Color.parseColor("#10B981")
        else -> Color.TRANSPARENT
    }

    companion object {
        private fun parseIntArray(array: JSONArray?): List<Int> {
            if (array == null) return emptyList()
            val list = mutableListOf<Int>()
            for (i in 0 until array.length()) {
                val value = array.optInt(i, -1)
                if (value in 1..7) list.add(value)
            }
            return list
        }

        fun fromJson(item: JSONObject): WidgetTaskItem = WidgetTaskItem(
            id = item.optString("id"),
            taskListId = item.optString("taskListId"),
            title = item.optString("title"),
            priority = item.optString("priority", "none"),
            isCompleted = item.optBoolean("isCompleted", false),
            due = if (item.isNull("due")) null else item.optString("due"),
            dueTime = if (item.isNull("dueTime")) null else item.optString("dueTime").takeIf { it.isNotBlank() },
            repeatDays = parseIntArray(item.optJSONArray("repeatDays")),
            repeatLabel = if (item.isNull("repeatLabel")) "" else item.optString("repeatLabel", ""),
            isStarred = item.optBoolean("isStarred", false),
            remindBeforeMinutes = item.optInt("remindBeforeMinutes", 60),
            isOverdue = item.optBoolean("isOverdue", false),
            overdueDays = item.optInt("overdueDays", 0),
            isDueToday = item.optBoolean("isDueToday", false),
            subtaskTotal = item.optInt("subtaskTotal", 0),
            subtaskDone = item.optInt("subtaskDone", 0),
            categoryTitle = if (item.isNull("categoryTitle")) "" else item.optString("categoryTitle", ""),
        )
    }
}

data class WidgetVisualConfig(
    val themePreference: String = "dark",
    val backgroundOpacity: Double = 0.88,
    val backgroundColorHex: String? = null,
    val accentColorHex: String = "#4F8CFF",
    val compactMode: Boolean = false,
    val showCompleted: Boolean = false,
    val showDueDate: Boolean = true,
    val showPriority: Boolean = true,
    val quietFocusCategoryId: String? = null,
    val quietCountdownTrigger: String = "within1h",
    val quietCustomTriggerMinutes: Int = 45,
    val quietCountdownFormat: String = "calmText",
    val quietAlignment: String = "left",
    val quietTypography: String = "sans",
    val quietShowCategoryLabel: Boolean = true,
    val timeNowFont: String = "sans",
    val themePreset: String = "minimal",
) {
    fun customBackgroundBaseColor(): Int? {
        val hex = backgroundColorHex?.trim()?.takeIf { it.isNotEmpty() } ?: return null
        return try {
            Color.parseColor(if (hex.startsWith("#")) hex else "#$hex")
        } catch (_: IllegalArgumentException) {
            null
        }
    }

    fun isDark(context: Context): Boolean {
        val custom = customBackgroundBaseColor()
        if (custom != null) {
            val luminance =
                (0.299 * Color.red(custom) + 0.587 * Color.green(custom) + 0.114 * Color.blue(custom)) / 255.0
            return luminance < 0.5
        }
        return when (themePreference) {
            "light" -> false
            "system" -> {
                val nightMode =
                    context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
                nightMode == Configuration.UI_MODE_NIGHT_YES
            }
            else -> true
        }
    }

    fun accentColor(): Int = try {
        Color.parseColor(accentColorHex)
    } catch (_: IllegalArgumentException) {
        Color.parseColor("#4F8CFF")
    }

    fun backgroundColor(context: Context): Int {
        val base = customBackgroundBaseColor()
            ?: if (isDark(context)) Color.parseColor("#16181D") else Color.WHITE
        val alpha = (backgroundOpacity.coerceIn(0.0, 1.0) * 255.0).roundToInt()
        return Color.argb(alpha, Color.red(base), Color.green(base), Color.blue(base))
    }

    fun urgentBackgroundColor(context: Context): Int {
        val base = if (isDark(context)) Color.parseColor("#2B1114") else Color.parseColor("#FEF2F2")
        val alpha = (backgroundOpacity.coerceIn(0.70, 1.0) * 255.0).roundToInt()
        return Color.argb(alpha, Color.red(base), Color.green(base), Color.blue(base))
    }
}

data class WidgetSnapshot(
    val isSignedIn: Boolean = false,
    val listId: String = "",
    val listTitle: String = "Google Tasks",
    val pendingCount: Int = 0,
    val completedCount: Int = 0,
    val overdueCount: Int = 0,
    val dueTodayCount: Int = 0,
    val totalCount: Int = 0,
    val lastSyncedAt: String? = null,
    val errorMessage: String? = null,
    val config: WidgetVisualConfig = WidgetVisualConfig(),
    val tasks: List<WidgetTaskItem> = emptyList(),
    val dueTasks: List<WidgetTaskItem> = emptyList(),
    val focusListId: String? = null,
    val focusListTitle: String? = null,
    val focusTask: WidgetTaskItem? = null,
    val focusQueue: List<WidgetTaskItem> = emptyList(),
    val quietFocusCategoryTitle: String? = null,
    val quietFocusTasks: List<WidgetTaskItem> = emptyList(),
) {
    val completionPercent: Int
        get() {
            val total = if (totalCount > 0) totalCount else pendingCount + completedCount
            if (total <= 0) return 0
            return ((completedCount.toDouble() / total.toDouble()) * 100.0).roundToInt().coerceIn(0, 100)
        }

    companion object {
        const val PAYLOAD_KEY = "hihuu_payload"

        fun fromJson(raw: String?): WidgetSnapshot {
            if (raw.isNullOrBlank()) return WidgetSnapshot()
            return try {
                val root = JSONObject(raw)
                val cfgObj = root.optJSONObject("config") ?: JSONObject()
                val config = WidgetVisualConfig(
                    themePreference = cfgObj.optString("themePreference", "dark"),
                    backgroundOpacity = cfgObj.optDouble("backgroundOpacity", 0.88),
                    backgroundColorHex = if (cfgObj.isNull("backgroundColorHex")) null else cfgObj.optString("backgroundColorHex").takeIf { it.isNotBlank() },
                    accentColorHex = cfgObj.optString("accentColorHex", "#4F8CFF"),
                    compactMode = cfgObj.optBoolean("compactMode", false),
                    showCompleted = cfgObj.optBoolean("showCompleted", false),
                    showDueDate = cfgObj.optBoolean("showDueDate", true),
                    showPriority = cfgObj.optBoolean("showPriority", true),
                    quietFocusCategoryId = if (cfgObj.isNull("quietFocusCategoryId")) null else cfgObj.optString("quietFocusCategoryId").takeIf { it.isNotBlank() },
                    quietCountdownTrigger = cfgObj.optString("quietCountdownTrigger", "within1h"),
                    quietCustomTriggerMinutes = cfgObj.optInt("quietCustomTriggerMinutes", 45).coerceIn(1, 10080),
                    quietCountdownFormat = cfgObj.optString("quietCountdownFormat", "calmText"),
                    quietAlignment = cfgObj.optString("quietAlignment", "left"),
                    quietTypography = cfgObj.optString("quietTypography", "sans"),
                    quietShowCategoryLabel = cfgObj.optBoolean("quietShowCategoryLabel", true),
                    timeNowFont = cfgObj.optString("timeNowFont", "sans"),
                    themePreset = cfgObj.optString(
                        "themePreset",
                        root.optString("themePreset", "minimal"),
                    ),
                )

                val tasks = parseTaskArray(root.optJSONArray("tasks"))
                val rawDueTasks = root.optJSONArray("dueTasks")
                val dueTasks = if (rawDueTasks != null) {
                    parseTaskArray(rawDueTasks)
                } else {
                    tasks
                        .filter { !it.isCompleted && (it.isOverdue || it.isDueToday) }
                        .sortedBy { if (it.isOverdue) 0 else 1 }
                }

                val focusQueue = parseTaskArray(root.optJSONArray("focusQueue"))
                val focusObj = root.optJSONObject("focusTask")
                val focusTask = focusObj?.let { WidgetTaskItem.fromJson(it) }
                    ?: focusQueue.firstOrNull { !it.isCompleted }
                val quietFocusTasks = parseTaskArray(root.optJSONArray("quietFocusTasks"))

                val pending = root.optInt("pendingCount", 0)
                val completed = root.optInt("completedCount", 0)
                val overdue = root.optInt(
                    "overdueCount",
                    dueTasks.count { !it.isCompleted && it.isOverdue }
                )
                val dueToday = root.optInt(
                    "dueTodayCount",
                    dueTasks.count { !it.isCompleted && it.isDueToday && !it.isOverdue }
                )

                WidgetSnapshot(
                    isSignedIn = root.optBoolean("isSignedIn", false),
                    listId = root.optString("listId", ""),
                    listTitle = root.optString("listTitle", "Google Tasks"),
                    pendingCount = pending,
                    completedCount = completed,
                    overdueCount = overdue,
                    dueTodayCount = dueToday,
                    totalCount = root.optInt("totalCount", pending + completed),
                    lastSyncedAt = if (root.isNull("lastSyncedAt")) null else root.optString("lastSyncedAt"),
                    errorMessage = if (root.isNull("errorMessage")) null else root.optString("errorMessage"),
                    config = config,
                    tasks = tasks,
                    dueTasks = dueTasks,
                    focusListId = if (root.isNull("focusListId")) null else root.optString("focusListId"),
                    focusListTitle = if (root.isNull("focusListTitle")) null else root.optString("focusListTitle"),
                    focusTask = focusTask,
                    focusQueue = focusQueue,
                    quietFocusCategoryTitle = if (root.isNull("quietFocusCategoryTitle")) null else root.optString("quietFocusCategoryTitle"),
                    quietFocusTasks = quietFocusTasks,
                )
            } catch (_: Exception) {
                WidgetSnapshot()
            }
        }

        private fun parseTaskArray(array: JSONArray?): List<WidgetTaskItem> {
            if (array == null) return emptyList()
            val list = mutableListOf<WidgetTaskItem>()
            for (i in 0 until array.length()) {
                val item = array.optJSONObject(i) ?: continue
                list.add(WidgetTaskItem.fromJson(item))
            }
            return list
        }

        /**
         * Optimistically flips a task's `isCompleted` flag across `tasks`,
         * `dueTasks`, and `focusTask`, and adjusts summary counts immediately
         * before the background Google Tasks sync finishes.
         */
        fun toggleTaskInJson(raw: String?, taskId: String, nextCompleted: Boolean): String? {
            if (raw.isNullOrBlank()) return null
            return try {
                val root = JSONObject(raw)
                var updated = false
                var wasCompleted: Boolean? = null
                var wasOverdue = false

                fun updateArray(key: String) {
                    val array = root.optJSONArray(key) ?: return
                    for (i in 0 until array.length()) {
                        val item = array.optJSONObject(i) ?: continue
                        if (item.optString("id") == taskId) {
                            if (wasCompleted == null) {
                                wasCompleted = item.optBoolean("isCompleted", false)
                                wasOverdue = item.optBoolean("isOverdue", false)
                            }
                            item.put("isCompleted", nextCompleted)
                            if (nextCompleted) {
                                item.put("isOverdue", false)
                            }
                            updated = true
                        }
                    }
                }

                updateArray("tasks")
                updateArray("dueTasks")
                updateArray("focusQueue")
                updateArray("quietFocusTasks")

                val focusObj = root.optJSONObject("focusTask")
                if (focusObj != null && focusObj.optString("id") == taskId) {
                    if (wasCompleted == null) {
                        wasCompleted = focusObj.optBoolean("isCompleted", false)
                        wasOverdue = focusObj.optBoolean("isOverdue", false)
                    }
                    focusObj.put("isCompleted", nextCompleted)
                    if (nextCompleted) {
                        focusObj.put("isOverdue", false)
                        // Optimistically promote the next pending task in the focus queue
                        val nextFocus = findNextPendingInQueue(root, taskId)
                        if (nextFocus != null) {
                            root.put("focusTask", JSONObject(nextFocus.toString()))
                        } else {
                            root.put("focusTask", JSONObject.NULL)
                        }
                    }
                    updated = true
                }

                if (!updated) return null
                // Already in the requested completion state -> treat as no-op to prevent duplicate API calls.
                if (wasCompleted != null && wasCompleted == nextCompleted) return null

                if (wasCompleted != null && wasCompleted != nextCompleted) {
                    val prevPending = root.optInt("pendingCount", 0)
                    val prevCompleted = root.optInt("completedCount", 0)
                    val prevOverdue = root.optInt("overdueCount", 0)

                    if (nextCompleted) {
                        root.put("pendingCount", (prevPending - 1).coerceAtLeast(0))
                        root.put("completedCount", prevCompleted + 1)
                        if (wasOverdue) {
                            root.put("overdueCount", (prevOverdue - 1).coerceAtLeast(0))
                        }
                    } else {
                        root.put("pendingCount", prevPending + 1)
                        root.put("completedCount", (prevCompleted - 1).coerceAtLeast(0))
                    }
                }

                root.toString()
            } catch (_: Exception) {
                null
            }
        }

        private fun findNextPendingInQueue(root: JSONObject, completedTaskId: String): JSONObject? {
            val queue = root.optJSONArray("focusQueue")
            if (queue != null) {
                for (i in 0 until queue.length()) {
                    val item = queue.optJSONObject(i) ?: continue
                    if (item.optString("id") != completedTaskId && !item.optBoolean("isCompleted", false)) {
                        return item
                    }
                }
                return null
            }

            // Fallback for older payloads without focusQueue when monitoring the same list.
            val focusListId = if (root.isNull("focusListId")) null else root.optString("focusListId")
            val activeListId = root.optString("listId", "")
            if (focusListId.isNullOrBlank() || focusListId == activeListId) {
                val tasks = root.optJSONArray("tasks") ?: return null
                for (i in 0 until tasks.length()) {
                    val item = tasks.optJSONObject(i) ?: continue
                    if (item.optString("id") != completedTaskId && !item.optBoolean("isCompleted", false)) {
                        return item
                    }
                }
            }
            return null
        }

        fun refreshAllWidgetProviders(context: Context) {
            val prefs = es.antonborri.home_widget.HomeWidgetPlugin.getData(context)
            val manager = AppWidgetManager.getInstance(context)

            val taskListIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskWidgetProvider::class.java)
            )
            if (taskListIds.isNotEmpty()) {
                GTaskWidgetProvider().onUpdate(context, manager, taskListIds, prefs)
            }

            val focusIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskFocusWidgetProvider::class.java)
            )
            if (focusIds.isNotEmpty()) {
                GTaskFocusWidgetProvider().onUpdate(context, manager, focusIds, prefs)
            }

            val quietFocusIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskQuietFocusWidgetProvider::class.java)
            )
            if (quietFocusIds.isNotEmpty()) {
                GTaskQuietFocusWidgetProvider().onUpdate(context, manager, quietFocusIds, prefs)
            }

            val todayIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskTodayWidgetProvider::class.java)
            )
            if (todayIds.isNotEmpty()) {
                GTaskTodayWidgetProvider().onUpdate(context, manager, todayIds, prefs)
            }

            val progressIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskProgressWidgetProvider::class.java)
            )
            if (progressIds.isNotEmpty()) {
                GTaskProgressWidgetProvider().onUpdate(context, manager, progressIds, prefs)
            }

            val quickIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskQuickAddWidgetProvider::class.java)
            )
            if (quickIds.isNotEmpty()) {
                GTaskQuickAddWidgetProvider().onUpdate(context, manager, quickIds, prefs)
            }

            val calendarIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskCalendarWidgetProvider::class.java)
            )
            if (calendarIds.isNotEmpty()) {
                GTaskCalendarWidgetProvider().onUpdate(context, manager, calendarIds, prefs)
            }

            val notesIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskNotesWidgetProvider::class.java)
            )
            if (notesIds.isNotEmpty()) {
                GTaskNotesWidgetProvider().onUpdate(context, manager, notesIds, prefs)
            }

            val timeDateIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskTimeDateWidgetProvider::class.java)
            )
            if (timeDateIds.isNotEmpty()) {
                GTaskTimeDateWidgetProvider().onUpdate(context, manager, timeDateIds, prefs)
            }

            val timeNowIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskTimeWidgetProvider::class.java)
            )
            if (timeNowIds.isNotEmpty()) {
                GTaskTimeWidgetProvider().onUpdate(context, manager, timeNowIds, prefs)
            }

            val timeDateSqIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskTimeDateSquareWidgetProvider::class.java)
            )
            if (timeDateSqIds.isNotEmpty()) {
                GTaskTimeDateSquareWidgetProvider().onUpdate(context, manager, timeDateSqIds, prefs)
            }

            val timeNowSqIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskTimeSquareWidgetProvider::class.java)
            )
            if (timeNowSqIds.isNotEmpty()) {
                GTaskTimeSquareWidgetProvider().onUpdate(context, manager, timeNowSqIds, prefs)
            }

            val musicIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskMusicWidgetProvider::class.java)
            )
            if (musicIds.isNotEmpty()) {
                GTaskMusicWidgetProvider().onUpdate(context, manager, musicIds, prefs)
            }

            val musicSqIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskMusicSquareWidgetProvider::class.java)
            )
            if (musicSqIds.isNotEmpty()) {
                GTaskMusicSquareWidgetProvider().onUpdate(context, manager, musicSqIds, prefs)
            }

            val habitsIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskHabitsWidgetProvider::class.java)
            )
            if (habitsIds.isNotEmpty()) {
                GTaskHabitsWidgetProvider().onUpdate(context, manager, habitsIds, prefs)
            }

            val habitStreakIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskHabitStreakWidgetProvider::class.java)
            )
            if (habitStreakIds.isNotEmpty()) {
                GTaskHabitStreakWidgetProvider().onUpdate(context, manager, habitStreakIds, prefs)
            }

            val focusTimerIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskFocusTimerWidgetProvider::class.java)
            )
            if (focusTimerIds.isNotEmpty()) {
                GTaskFocusTimerWidgetProvider().onUpdate(context, manager, focusTimerIds, prefs)
            }

            val dailyBriefIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskDailyBriefWidgetProvider::class.java)
            )
            if (dailyBriefIds.isNotEmpty()) {
                GTaskDailyBriefWidgetProvider().onUpdate(context, manager, dailyBriefIds, prefs)
            }

            val quickActionsIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskQuickActionsWidgetProvider::class.java)
            )
            if (quickActionsIds.isNotEmpty()) {
                GTaskQuickActionsWidgetProvider().onUpdate(context, manager, quickActionsIds, prefs)
            }
        }
    }
}
