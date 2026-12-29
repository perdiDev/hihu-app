package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject

data class FocusTimerWidgetSnapshot(
    val isSignedIn: Boolean = true,
    val mode: String = "focus",
    val modeLabel: String = "Focus",
    val remainingSeconds: Int = 25 * 60,
    val totalSeconds: Int = 25 * 60,
    val isRunning: Boolean = false,
    val targetEndAtMillis: Long? = null,
    val activeTaskTitle: String? = null,
    val todayFocusMinutes: Int = 0,
    val todaySessions: Int = 0,
    val streakDays: Int = 0,
) {
    fun effectiveRemainingSeconds(nowMillis: Long = System.currentTimeMillis()): Int {
        if (isRunning && targetEndAtMillis != null && targetEndAtMillis > 0L) {
            val rem = ((targetEndAtMillis - nowMillis) / 1000L).toInt()
            return rem.coerceIn(0, totalSeconds.coerceAtLeast(1))
        }
        return remainingSeconds.coerceIn(0, totalSeconds.coerceAtLeast(1))
    }

    fun progressPercent(nowMillis: Long = System.currentTimeMillis()): Int {
        val total = totalSeconds.coerceAtLeast(1)
        val rem = effectiveRemainingSeconds(nowMillis)
        return (((total - rem) * 100) / total).coerceIn(0, 100)
    }

    fun formattedClock(nowMillis: Long = System.currentTimeMillis()): String {
        val sec = effectiveRemainingSeconds(nowMillis)
        val mm = sec / 60
        val ss = sec % 60
        return String.format("%02d:%02d", mm, ss)
    }

    companion object {
        const val PAYLOAD_KEY = "hihuu_focus_timer_widget_payload"

        fun fromJson(raw: String?): FocusTimerWidgetSnapshot {
            if (raw.isNullOrBlank()) return FocusTimerWidgetSnapshot()
            return try {
                val root = JSONObject(raw)
                val targetEnd = if (root.isNull("targetEndAtMillis")) {
                    null
                } else {
                    root.optLong("targetEndAtMillis", -1L).takeIf { it > 0L }
                }
                FocusTimerWidgetSnapshot(
                    isSignedIn = root.optBoolean("isSignedIn", true),
                    mode = root.optString("mode", "focus"),
                    modeLabel = root.optString("modeLabel", "Focus"),
                    remainingSeconds = root.optInt("remainingSeconds", 25 * 60),
                    totalSeconds = root.optInt("totalSeconds", 25 * 60).coerceAtLeast(1),
                    isRunning = root.optBoolean("isRunning", false),
                    targetEndAtMillis = targetEnd,
                    activeTaskTitle = if (root.isNull("activeTaskTitle")) {
                        null
                    } else {
                        root.optString("activeTaskTitle").takeIf { it.isNotBlank() }
                    },
                    todayFocusMinutes = root.optInt("todayFocusMinutes", 0),
                    todaySessions = root.optInt("todaySessions", 0),
                    streakDays = root.optInt("streakDays", 0),
                )
            } catch (_: Exception) {
                FocusTimerWidgetSnapshot()
            }
        }
    }
}

class GTaskFocusTimerWidgetProvider : HomeWidgetProvider() {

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

        val focusSnapshot = FocusTimerWidgetSnapshot.fromJson(
            widgetData.getString(FocusTimerWidgetSnapshot.PAYLOAD_KEY, null),
        )

        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, taskSnapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 420,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.FOCUS_TIMER,
            accentColor = accentColor,
        )

        val nowMillis = System.currentTimeMillis()
        val isActivelyCounting = focusSnapshot.isRunning &&
            focusSnapshot.targetEndAtMillis != null &&
            focusSnapshot.targetEndAtMillis > nowMillis

        val openFocusIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://focus"),
        )
        val startPauseIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://focus-start"),
        )

        val statsText = buildString {
            append("${focusSnapshot.todayFocusMinutes}m today")
            if (focusSnapshot.todaySessions > 0) {
                append(" · ${focusSnapshot.todaySessions}x")
            }
        }

        val subtitle = focusSnapshot.activeTaskTitle
            ?: if (isActivelyCounting) "Stay in the zone" else "Ready for deep work"

        val btnFg = if (isLightColor(accentColor)) Color.parseColor("#151514") else Color.WHITE

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_focus_timer_widget)
            views.setImageViewBitmap(R.id.focus_timer_bg, cardBitmap)

            views.setInt(R.id.focus_timer_icon, "setColorFilter", accentColor)
            views.setTextViewText(R.id.focus_timer_mode, focusSnapshot.modeLabel.uppercase())
            views.setTextColor(R.id.focus_timer_mode, accentColor)
            views.setTextViewText(R.id.focus_timer_stats, statsText)
            views.setTextColor(R.id.focus_timer_stats, glassPalette.mutedText)

            views.setTextViewText(R.id.focus_timer_task, subtitle)
            views.setTextColor(R.id.focus_timer_task, glassPalette.secondaryText)

            if (isActivelyCounting && Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val remainingMs = (focusSnapshot.targetEndAtMillis!! - nowMillis).coerceAtLeast(0L)
                val base = SystemClock.elapsedRealtime() + remainingMs
                views.setViewVisibility(R.id.focus_timer_clock_static, View.GONE)
                views.setViewVisibility(R.id.focus_timer_chronometer, View.VISIBLE)
                views.setChronometerCountDown(R.id.focus_timer_chronometer, true)
                views.setChronometer(R.id.focus_timer_chronometer, base, null, true)
                views.setTextColor(R.id.focus_timer_chronometer, glassPalette.primaryText)
            } else {
                views.setViewVisibility(R.id.focus_timer_chronometer, View.GONE)
                views.setViewVisibility(R.id.focus_timer_clock_static, View.VISIBLE)
                views.setTextViewText(
                    R.id.focus_timer_clock_static,
                    focusSnapshot.formattedClock(nowMillis),
                )
                views.setTextColor(R.id.focus_timer_clock_static, glassPalette.primaryText)
            }

            views.setInt(R.id.focus_timer_action_btn, "setBackgroundColor", Color.TRANSPARENT)
            views.setImageViewResource(
                R.id.focus_timer_action_icon,
                if (isActivelyCounting) R.drawable.ic_widget_pause else R.drawable.ic_widget_play,
            )
            views.setInt(R.id.focus_timer_action_icon, "setColorFilter", btnFg)
            views.setTextViewText(
                R.id.focus_timer_action_label,
                if (isActivelyCounting) "Pause" else "Start",
            )
            views.setTextColor(R.id.focus_timer_action_label, btnFg)
            views.setInt(R.id.focus_timer_action_btn, "setBackgroundResource", R.drawable.widget_btn_rounded)

            views.setProgressBar(
                R.id.focus_timer_progress,
                100,
                focusSnapshot.progressPercent(nowMillis),
                false,
            )

            views.setOnClickPendingIntent(R.id.focus_timer_root, openFocusIntent)
            views.setOnClickPendingIntent(R.id.focus_timer_action_btn, startPauseIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun isLightColor(color: Int): Boolean {
        val luminance =
            (0.299 * Color.red(color) + 0.587 * Color.green(color) + 0.114 * Color.blue(color)) / 255.0
        return luminance > 0.62
    }
}
