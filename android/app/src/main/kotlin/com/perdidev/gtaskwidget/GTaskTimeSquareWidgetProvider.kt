package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskTimeSquareWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = WidgetSnapshot.fromJson(
            widgetData.getString(WidgetSnapshot.PAYLOAD_KEY, null)
        )
        val cfg = snapshot.config
        val customBase = cfg.customBackgroundBaseColor()
        val glassPalette = WidgetSurfaceRenderer.paletteForGlass(customBase)
        val accent = cfg.accentColor()
        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, snapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 280,
            height = 280,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TIME_NOW_SQUARE,
            accentColor = accent,
        )

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open"),
        )

        val hourVariants = mapOf(
            "sans" to R.id.time_sq_hour,
            "serif" to R.id.time_sq_hour_serif,
            "mono" to R.id.time_sq_hour_mono,
            "condensed" to R.id.time_sq_hour_condensed,
            "light" to R.id.time_sq_hour_light,
            "thin" to R.id.time_sq_hour_thin,
            "medium" to R.id.time_sq_hour_medium,
            "black" to R.id.time_sq_hour_black,
            "italic" to R.id.time_sq_hour_italic,
            "serifLight" to R.id.time_sq_hour_serif_light,
            "serifItalic" to R.id.time_sq_hour_serif_italic,
            "serifMono" to R.id.time_sq_hour_serif_mono,
            "condensedLight" to R.id.time_sq_hour_condensed_light,
            "casual" to R.id.time_sq_hour_casual,
            "cursive" to R.id.time_sq_hour_cursive,
        )
        val minuteVariants = mapOf(
            "sans" to R.id.time_sq_minute,
            "serif" to R.id.time_sq_minute_serif,
            "mono" to R.id.time_sq_minute_mono,
            "condensed" to R.id.time_sq_minute_condensed,
            "light" to R.id.time_sq_minute_light,
            "thin" to R.id.time_sq_minute_thin,
            "medium" to R.id.time_sq_minute_medium,
            "black" to R.id.time_sq_minute_black,
            "italic" to R.id.time_sq_minute_italic,
            "serifLight" to R.id.time_sq_minute_serif_light,
            "serifItalic" to R.id.time_sq_minute_serif_italic,
            "serifMono" to R.id.time_sq_minute_serif_mono,
            "condensedLight" to R.id.time_sq_minute_condensed_light,
            "casual" to R.id.time_sq_minute_casual,
            "cursive" to R.id.time_sq_minute_cursive,
        )
        val activeFont = if (hourVariants.containsKey(cfg.timeNowFont)) cfg.timeNowFont else "sans"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_time_square_widget)
            views.setImageViewBitmap(R.id.time_sq_bg, cardBitmap)
            for ((fontKey, viewId) in hourVariants) {
                val isActive = fontKey == activeFont
                views.setViewVisibility(viewId, if (isActive) View.VISIBLE else View.GONE)
                if (isActive) {
                    views.setTextColor(viewId, glassPalette.primaryText)
                }
            }
            for ((fontKey, viewId) in minuteVariants) {
                val isActive = fontKey == activeFont
                views.setViewVisibility(viewId, if (isActive) View.VISIBLE else View.GONE)
                if (isActive) {
                    views.setTextColor(viewId, glassPalette.secondaryText)
                }
            }
            views.setInt(R.id.time_sq_dot_1, "setColorFilter", accent)
            views.setInt(R.id.time_sq_dot_2, "setColorFilter", accent)
            views.setInt(R.id.time_sq_dot_3, "setColorFilter", accent)
            views.setOnClickPendingIntent(R.id.time_sq_root, openAppIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
