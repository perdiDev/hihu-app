package com.perdidev.hihuu

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject

data class WidgetHabitItem(
    val id: String,
    val title: String,
    val colorHex: String,
    val completedCount: Int,
    val targetCount: Int,
    val isCompleted: Boolean,
    val streak: Int,
) {
    fun parsedColor(fallback: Int): Int = try {
        Color.parseColor(if (colorHex.startsWith("#")) colorHex else "#$colorHex")
    } catch (_: Exception) {
        fallback
    }
}

data class HabitsWidgetSnapshot(
    val isSignedIn: Boolean = true,
    val dateKey: String = "",
    val completedToday: Int = 0,
    val totalToday: Int = 0,
    val topStreak: Int = 0,
    val last7Days: List<Boolean> = List(7) { false },
    val habits: List<WidgetHabitItem> = emptyList(),
) {
    val completionPercent: Int
        get() = if (totalToday <= 0) 0 else ((completedToday * 100) / totalToday).coerceIn(0, 100)

    companion object {
        const val PAYLOAD_KEY = "hihuu_habits_widget_payload"

        fun fromJson(raw: String?): HabitsWidgetSnapshot {
            if (raw.isNullOrBlank()) return HabitsWidgetSnapshot()
            return try {
                val root = JSONObject(raw)
                val itemsArray = root.optJSONArray("habits") ?: JSONArray()
                val items = mutableListOf<WidgetHabitItem>()
                for (i in 0 until itemsArray.length()) {
                    val obj = itemsArray.optJSONObject(i) ?: continue
                    items.add(
                        WidgetHabitItem(
                            id = obj.optString("id"),
                            title = obj.optString("title", "Habit"),
                            colorHex = obj.optString("colorHex", "#10B981"),
                            completedCount = obj.optInt("completedCount", 0),
                            targetCount = obj.optInt("targetCount", 1).coerceAtLeast(1),
                            isCompleted = obj.optBoolean("isCompleted", false),
                            streak = obj.optInt("streak", 0),
                        ),
                    )
                }
                val daysArr = root.optJSONArray("last7Days")
                val days = MutableList(7) { idx ->
                    daysArr?.optBoolean(idx, false) ?: false
                }
                HabitsWidgetSnapshot(
                    isSignedIn = root.optBoolean("isSignedIn", true),
                    dateKey = root.optString("dateKey", ""),
                    completedToday = root.optInt("completedToday", items.count { it.isCompleted }),
                    totalToday = root.optInt("totalToday", items.size),
                    topStreak = root.optInt("topStreak", items.maxOfOrNull { it.streak } ?: 0),
                    last7Days = days,
                    habits = items,
                )
            } catch (_: Exception) {
                HabitsWidgetSnapshot()
            }
        }

        /**
         * Optimistically toggles or increments a habit in cached JSON so the
         * home-screen widget responds immediately before the background SQLite
         * write finishes.
         */
        fun toggleHabitInJson(raw: String?, habitId: String): String? {
            if (raw.isNullOrBlank()) return null
            return try {
                val root = JSONObject(raw)
                val array = root.optJSONArray("habits") ?: return null
                var updated = false
                var completedToday = 0
                for (i in 0 until array.length()) {
                    val item = array.optJSONObject(i) ?: continue
                    if (item.optString("id") == habitId) {
                        val target = item.optInt("targetCount", 1).coerceAtLeast(1)
                        val cur = item.optInt("completedCount", 0)
                        val next = if (cur >= target) 0 else cur + 1
                        val done = next >= target
                        item.put("completedCount", next)
                        item.put("isCompleted", done)
                        updated = true
                    }
                    if (item.optBoolean("isCompleted", false)) {
                        completedToday++
                    }
                }
                if (!updated) return null
                root.put("completedToday", completedToday)
                val totalToday = root.optInt("totalToday", array.length())
                val daysArr = root.optJSONArray("last7Days")
                if (daysArr != null && daysArr.length() == 7 && totalToday > 0) {
                    daysArr.put(6, completedToday >= totalToday)
                }
                root.toString()
            } catch (_: Exception) {
                null
            }
        }
    }
}

class GTaskHabitsWidgetProvider : HomeWidgetProvider() {

    private data class HabitSlotIds(
        val row: Int,
        val check: Int,
        val title: Int,
        val meta: Int,
    )

    companion object {
        const val ACTION_TOGGLE_HABIT = "com.perdidev.hihuu.ACTION_TOGGLE_HABIT"
        private const val HOME_WIDGET_BACKGROUND_ACTION =
            "es.antonborri.home_widget.action.BACKGROUND"

        private val HABIT_SLOTS = listOf(
            HabitSlotIds(R.id.habit_row_0, R.id.habit_check_0, R.id.habit_title_0, R.id.habit_meta_0),
            HabitSlotIds(R.id.habit_row_1, R.id.habit_check_1, R.id.habit_title_1, R.id.habit_meta_1),
            HabitSlotIds(R.id.habit_row_2, R.id.habit_check_2, R.id.habit_title_2, R.id.habit_meta_2),
            HabitSlotIds(R.id.habit_row_3, R.id.habit_check_3, R.id.habit_title_3, R.id.habit_meta_3),
        )
        private val DIVIDERS = listOf(
            R.id.habit_divider_0,
            R.id.habit_divider_1,
            R.id.habit_divider_2,
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TOGGLE_HABIT) {
            val uri = intent.data
            val habitId = uri?.getQueryParameter("habitId")
            if (!habitId.isNullOrBlank()) {
                val prefs = HomeWidgetPlugin.getData(context)
                val raw = prefs.getString(HabitsWidgetSnapshot.PAYLOAD_KEY, null)
                val updatedJson = HabitsWidgetSnapshot.toggleHabitInJson(raw, habitId)
                if (updatedJson != null) {
                    prefs.edit().putString(HabitsWidgetSnapshot.PAYLOAD_KEY, updatedJson).commit()
                    WidgetSnapshot.refreshAllWidgetProviders(context)
                }
            }
            if (uri != null) {
                val bgIntent = Intent(context, HomeWidgetBackgroundReceiver::class.java).apply {
                    action = HOME_WIDGET_BACKGROUND_ACTION
                    data = uri
                }
                context.sendBroadcast(bgIntent)
            }
            return
        }
        super.onReceive(context, intent)
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val taskSnapshot = WidgetSnapshot.fromJson(
            widgetData.getString(WidgetSnapshot.PAYLOAD_KEY, null),
        )
        val cfg = taskSnapshot.config
        val customBase = cfg.customBackgroundBaseColor()
        val glassPalette = WidgetSurfaceRenderer.paletteForGlass(customBase)
        val accentColor = cfg.accentColor()

        val habitsSnapshot = HabitsWidgetSnapshot.fromJson(
            widgetData.getString(HabitsWidgetSnapshot.PAYLOAD_KEY, null),
        )

        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, taskSnapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 420,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.HABITS,
            accentColor = accentColor,
        )

        val dividerColor = if (glassPalette.useLightText) {
            Color.argb(30, 255, 255, 255)
        } else {
            Color.argb(26, 20, 20, 22)
        }

        val openHabitsIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://habits"),
        )
        val newHabitIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://new-habit"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_habits_widget)
            views.setImageViewBitmap(R.id.habits_bg, cardBitmap)
            views.setInt(R.id.habits_dot, "setColorFilter", accentColor)
            views.setTextColor(R.id.habits_title, glassPalette.primaryText)
            views.setTextColor(R.id.habits_count, glassPalette.mutedText)
            views.setInt(R.id.habits_btn_add, "setColorFilter", accentColor)
            views.setInt(R.id.habits_header_divider, "setBackgroundColor", dividerColor)

            views.setOnClickPendingIntent(R.id.habits_header, openHabitsIntent)
            views.setOnClickPendingIntent(R.id.habits_btn_add, newHabitIntent)

            if (habitsSnapshot.totalToday > 0 && habitsSnapshot.isSignedIn) {
                views.setTextViewText(
                    R.id.habits_count,
                    "${habitsSnapshot.completedToday}/${habitsSnapshot.totalToday}",
                )
            } else {
                views.setTextViewText(R.id.habits_count, "")
            }

            if (!habitsSnapshot.isSignedIn) {
                views.setViewVisibility(R.id.habits_list_container, View.GONE)
                views.setViewVisibility(R.id.habits_empty_container, View.VISIBLE)
                views.setTextViewText(R.id.habits_empty_title, "Sign in required")
                views.setTextColor(R.id.habits_empty_title, glassPalette.primaryText)
                views.setTextViewText(R.id.habits_empty_subtitle, "Tap to open hihuu")
                views.setTextColor(R.id.habits_empty_subtitle, glassPalette.mutedText)
                views.setOnClickPendingIntent(R.id.habits_empty_container, openHabitsIntent)
            } else if (habitsSnapshot.habits.isEmpty()) {
                views.setViewVisibility(R.id.habits_list_container, View.GONE)
                views.setViewVisibility(R.id.habits_empty_container, View.VISIBLE)
                views.setTextViewText(R.id.habits_empty_title, "No habits today")
                views.setTextColor(R.id.habits_empty_title, glassPalette.primaryText)
                views.setTextViewText(R.id.habits_empty_subtitle, "Tap + to build a daily habit")
                views.setTextColor(R.id.habits_empty_subtitle, glassPalette.mutedText)
                views.setOnClickPendingIntent(R.id.habits_empty_container, newHabitIntent)
            } else {
                views.setViewVisibility(R.id.habits_empty_container, View.GONE)
                views.setViewVisibility(R.id.habits_list_container, View.VISIBLE)

                val visible = habitsSnapshot.habits.take(HABIT_SLOTS.size)
                for (i in HABIT_SLOTS.indices) {
                    val slot = HABIT_SLOTS[i]
                    if (i < visible.size) {
                        val item = visible[i]
                        val itemColor = item.parsedColor(accentColor)
                        views.setViewVisibility(slot.row, View.VISIBLE)
                        views.setTextViewText(slot.title, item.title)
                        views.setTextColor(
                            slot.title,
                            if (item.isCompleted) glassPalette.mutedText else glassPalette.primaryText,
                        )
                        views.setImageViewResource(
                            slot.check,
                            if (item.isCompleted) R.drawable.ic_widget_checked else R.drawable.ic_widget_unchecked,
                        )
                        views.setInt(
                            slot.check,
                            "setColorFilter",
                            if (item.isCompleted) itemColor else glassPalette.mutedText,
                        )

                        val meta = buildString {
                            if (item.targetCount > 1) {
                                append("${item.completedCount}/${item.targetCount}")
                            }
                            if (item.streak > 0) {
                                if (isNotEmpty()) append(" · ")
                                append("${item.streak}d")
                            }
                        }
                        views.setTextViewText(slot.meta, meta)
                        views.setTextColor(
                            slot.meta,
                            if (item.streak > 0) accentColor else glassPalette.mutedText,
                        )

                        val toggleUri = Uri.parse(
                            "hihuu://toggle-habit?habitId=${Uri.encode(item.id)}",
                        )
                        val toggleIntent = Intent(context, GTaskHabitsWidgetProvider::class.java).apply {
                            action = ACTION_TOGGLE_HABIT
                            data = toggleUri
                        }
                        val togglePending = PendingIntent.getBroadcast(
                            context,
                            (appWidgetId * 31) + i + 700,
                            toggleIntent,
                            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                        )
                        views.setOnClickPendingIntent(slot.row, togglePending)
                    } else {
                        views.setViewVisibility(slot.row, View.GONE)
                    }
                }

                for (d in DIVIDERS.indices) {
                    val show = d < visible.size - 1
                    views.setViewVisibility(DIVIDERS[d], if (show) View.VISIBLE else View.GONE)
                    if (show) {
                        views.setInt(DIVIDERS[d], "setBackgroundColor", dividerColor)
                    }
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
