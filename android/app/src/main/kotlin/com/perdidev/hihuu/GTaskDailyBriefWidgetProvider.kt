package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class GTaskDailyBriefWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val taskSnapshot = WidgetSnapshot.fromJson(
            widgetData.getString(WidgetSnapshot.PAYLOAD_KEY, null),
        )
        val habitsSnapshot = HabitsWidgetSnapshot.fromJson(
            widgetData.getString(HabitsWidgetSnapshot.PAYLOAD_KEY, null),
        )
        val focusSnapshot = FocusTimerWidgetSnapshot.fromJson(
            widgetData.getString(FocusTimerWidgetSnapshot.PAYLOAD_KEY, null),
        )

        val cfg = taskSnapshot.config
        val customBase = cfg.customBackgroundBaseColor()
        val glassPalette = WidgetSurfaceRenderer.paletteForGlass(customBase)
        val accentColor = cfg.accentColor()

        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, taskSnapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 420,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.DAILY_BRIEF,
            accentColor = accentColor,
        )

        val dividerColor = if (glassPalette.useLightText) {
            Color.argb(30, 255, 255, 255)
        } else {
            Color.argb(26, 20, 20, 22)
        }

        val dateLabel = SimpleDateFormat("EEE, d MMM", Locale.getDefault()).format(Date())
        val nextTask = taskSnapshot.dueTasks.firstOrNull { !it.isCompleted }
            ?: taskSnapshot.tasks.firstOrNull { !it.isCompleted }
        val nextHighlight = when {
            nextTask != null -> "Next: ${nextTask.title}"
            habitsSnapshot.totalToday > habitsSnapshot.completedToday -> {
                val left = habitsSnapshot.totalToday - habitsSnapshot.completedToday
                "$left habit${if (left == 1) "" else "s"} left today"
            }
            else -> "All clear for today"
        }

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://open"),
        )
        val openHabitsIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://habits"),
        )
        val openFocusIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://focus"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_daily_brief_widget)
            views.setImageViewBitmap(R.id.daily_brief_bg, cardBitmap)

            views.setTextViewText(R.id.daily_brief_date, dateLabel)
            views.setTextColor(R.id.daily_brief_date, glassPalette.primaryText)

            views.setTextViewText(
                R.id.daily_brief_focus_pill,
                if (focusSnapshot.isRunning) focusSnapshot.formattedClock() else "Focus",
            )
            views.setTextColor(R.id.daily_brief_focus_pill, accentColor)

            views.setTextViewText(R.id.daily_brief_tasks_value, "${taskSnapshot.pendingCount}")
            views.setTextColor(
                R.id.daily_brief_tasks_value,
                if (taskSnapshot.overdueCount > 0) Color.parseColor("#EF4444") else glassPalette.primaryText,
            )
            views.setTextColor(R.id.daily_brief_tasks_label, glassPalette.mutedText)

            views.setTextViewText(
                R.id.daily_brief_habits_value,
                "${habitsSnapshot.completedToday}/${habitsSnapshot.totalToday}",
            )
            views.setTextColor(R.id.daily_brief_habits_value, glassPalette.primaryText)
            views.setTextColor(R.id.daily_brief_habits_label, glassPalette.mutedText)

            views.setTextViewText(
                R.id.daily_brief_focus_value,
                "${focusSnapshot.todayFocusMinutes}m",
            )
            views.setTextColor(R.id.daily_brief_focus_value, accentColor)
            views.setTextColor(R.id.daily_brief_focus_label, glassPalette.mutedText)

            views.setInt(R.id.daily_brief_divider, "setBackgroundColor", dividerColor)
            views.setTextViewText(R.id.daily_brief_next, nextHighlight)
            views.setTextColor(R.id.daily_brief_next, glassPalette.secondaryText)

            views.setOnClickPendingIntent(R.id.daily_brief_root, openAppIntent)
            views.setOnClickPendingIntent(R.id.daily_brief_tasks_col, openAppIntent)
            views.setOnClickPendingIntent(R.id.daily_brief_habits_col, openHabitsIntent)
            views.setOnClickPendingIntent(R.id.daily_brief_focus_col, openFocusIntent)
            views.setOnClickPendingIntent(R.id.daily_brief_focus_pill, openFocusIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
