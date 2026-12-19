package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskTimeDateSquareWidgetProvider : HomeWidgetProvider() {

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
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TIME_DATE_SQUARE,
            accentColor = accent,
        )

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_time_date_square_widget)
            views.setImageViewBitmap(R.id.time_date_sq_bg, cardBitmap)
            views.setTextColor(R.id.time_date_sq_day, glassPalette.secondaryText)
            views.setTextColor(R.id.time_date_sq_clock, glassPalette.primaryText)
            views.setTextColor(R.id.time_date_sq_date, glassPalette.secondaryText)
            views.setInt(R.id.time_date_sq_dot_1, "setColorFilter", accent)
            views.setInt(R.id.time_date_sq_dot_2, "setColorFilter", accent)
            views.setInt(R.id.time_date_sq_dot_3, "setColorFilter", accent)
            views.setOnClickPendingIntent(R.id.time_date_sq_root, openAppIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
