package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskHabitStreakWidgetProvider : HomeWidgetProvider() {

    companion object {
        private val DAY_DOT_IDS = intArrayOf(
            R.id.habit_day_dot_0,
            R.id.habit_day_dot_1,
            R.id.habit_day_dot_2,
            R.id.habit_day_dot_3,
            R.id.habit_day_dot_4,
            R.id.habit_day_dot_5,
            R.id.habit_day_dot_6,
        )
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
            width = 240,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.HABIT_STREAK,
            accentColor = accentColor,
        )

        val inactiveDotColor = if (glassPalette.useLightText) {
            Color.argb(56, 255, 255, 255)
        } else {
            Color.argb(46, 20, 20, 22)
        }
        val streakColor = if (habitsSnapshot.topStreak > 0) {
            Color.parseColor("#F59E0B")
        } else {
            glassPalette.mutedText
        }

        val openHabitsIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://habits"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_habit_streak_widget)
            views.setImageViewBitmap(R.id.habit_streak_bg, cardBitmap)

            views.setTextColor(R.id.habit_streak_label, glassPalette.mutedText)
            views.setTextViewText(
                R.id.habit_streak_badge,
                if (habitsSnapshot.topStreak > 0) "${habitsSnapshot.topStreak}d" else "0d",
            )
            views.setTextColor(R.id.habit_streak_badge, streakColor)

            views.setTextViewText(
                R.id.habit_streak_ratio,
                "${habitsSnapshot.completedToday}/${habitsSnapshot.totalToday}",
            )
            views.setTextColor(R.id.habit_streak_ratio, glassPalette.primaryText)

            val caption = when {
                !habitsSnapshot.isSignedIn -> "Sign in"
                habitsSnapshot.totalToday == 0 -> "No habits today"
                habitsSnapshot.completedToday >= habitsSnapshot.totalToday -> "All done!"
                else -> "done today"
            }
            views.setTextViewText(R.id.habit_streak_caption, caption)
            views.setTextColor(R.id.habit_streak_caption, glassPalette.secondaryText)

            views.setProgressBar(
                R.id.habit_streak_progress,
                100,
                habitsSnapshot.completionPercent,
                false,
            )

            for (i in DAY_DOT_IDS.indices) {
                val active = habitsSnapshot.last7Days.getOrNull(i) == true
                views.setInt(
                    DAY_DOT_IDS[i],
                    "setColorFilter",
                    if (active) accentColor else inactiveDotColor,
                )
            }

            views.setOnClickPendingIntent(R.id.habit_streak_root, openHabitsIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
