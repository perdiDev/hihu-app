package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskTimeWidgetProvider : HomeWidgetProvider() {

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
            width = 480,
            height = 150,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 40f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TIME_NOW,
            accentColor = accent,
        )

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open"),
        )

        val clockVariants = mapOf(
            "sans" to R.id.time_now_clock,
            "serif" to R.id.time_now_clock_serif,
            "mono" to R.id.time_now_clock_mono,
            "condensed" to R.id.time_now_clock_condensed,
            "light" to R.id.time_now_clock_light,
            "thin" to R.id.time_now_clock_thin,
            "medium" to R.id.time_now_clock_medium,
            "black" to R.id.time_now_clock_black,
            "italic" to R.id.time_now_clock_italic,
            "serifLight" to R.id.time_now_clock_serif_light,
            "serifItalic" to R.id.time_now_clock_serif_italic,
            "serifMono" to R.id.time_now_clock_serif_mono,
            "condensedLight" to R.id.time_now_clock_condensed_light,
            "casual" to R.id.time_now_clock_casual,
            "cursive" to R.id.time_now_clock_cursive,
        )
        val metaVariants = mapOf(
            "sans" to R.id.time_now_meta,
            "serif" to R.id.time_now_meta_serif,
            "mono" to R.id.time_now_meta_mono,
            "condensed" to R.id.time_now_meta_condensed,
            "light" to R.id.time_now_meta_light,
            "thin" to R.id.time_now_meta_thin,
            "medium" to R.id.time_now_meta_medium,
            "black" to R.id.time_now_meta_black,
            "italic" to R.id.time_now_meta_italic,
            "serifLight" to R.id.time_now_meta_serif_light,
            "serifItalic" to R.id.time_now_meta_serif_italic,
            "serifMono" to R.id.time_now_meta_serif_mono,
            "condensedLight" to R.id.time_now_meta_condensed_light,
            "casual" to R.id.time_now_meta_casual,
            "cursive" to R.id.time_now_meta_cursive,
        )
        val activeFont = if (clockVariants.containsKey(cfg.timeNowFont)) cfg.timeNowFont else "sans"

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_time_widget)
            views.setImageViewBitmap(R.id.time_now_bg, cardBitmap)
            for ((fontKey, viewId) in clockVariants) {
                val isActive = fontKey == activeFont
                views.setViewVisibility(viewId, if (isActive) View.VISIBLE else View.GONE)
                if (isActive) {
                    views.setTextColor(viewId, glassPalette.primaryText)
                }
            }
            for ((fontKey, viewId) in metaVariants) {
                val isActive = fontKey == activeFont
                views.setViewVisibility(viewId, if (isActive) View.VISIBLE else View.GONE)
                if (isActive) {
                    views.setTextColor(viewId, glassPalette.secondaryText)
                }
            }
            views.setInt(R.id.time_now_dot_1, "setColorFilter", accent)
            views.setInt(R.id.time_now_dot_2, "setColorFilter", accent)
            views.setInt(R.id.time_now_dot_3, "setColorFilter", accent)
            views.setOnClickPendingIntent(R.id.time_now_root, openAppIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
