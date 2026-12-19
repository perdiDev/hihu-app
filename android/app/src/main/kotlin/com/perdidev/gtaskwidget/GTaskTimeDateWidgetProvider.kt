package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskTimeDateWidgetProvider : HomeWidgetProvider() {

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
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TIME_DATE,
            accentColor = accent,
        )

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_time_date_widget)
            views.setImageViewBitmap(R.id.time_date_bg, cardBitmap)
            views.setTextColor(R.id.time_date_day, glassPalette.secondaryText)
            views.setTextColor(R.id.time_date_ampm, glassPalette.mutedText)
            views.setTextColor(R.id.time_date_clock, glassPalette.primaryText)
            views.setTextColor(R.id.time_date_full_date, glassPalette.secondaryText)
            views.setInt(R.id.time_date_dot_1, "setColorFilter", accent)
            views.setInt(R.id.time_date_dot_2, "setColorFilter", accent)
            views.setInt(R.id.time_date_dot_3, "setColorFilter", accent)
            views.setOnClickPendingIntent(R.id.time_date_root, openAppIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
