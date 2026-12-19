package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskQuickAddWidgetProvider : HomeWidgetProvider() {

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
        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, snapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 480,
            height = 120,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 36f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.QUICK_ADD,
            accentColor = cfg.accentColor(),
        )
        val primaryText = glassPalette.primaryText
        val secondaryText = glassPalette.secondaryText

        val listParam = Uri.encode(snapshot.listId)
        val addNormalIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://quick-add?listId=$listParam")
        )
        val addUrgentIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://quick-add?listId=$listParam&priority=high")
        )
        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("gtaskwidget://refresh")
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_quick_add_widget)
            views.setImageViewBitmap(R.id.quick_bg, cardBitmap)
            views.setTextViewText(
                R.id.quick_add_label,
                if (snapshot.isSignedIn) "Add to ${snapshot.listTitle}..." else "Sign in to add tasks"
            )
            views.setTextColor(R.id.quick_add_label, primaryText)
            views.setInt(R.id.quick_add_icon, "setColorFilter", cfg.accentColor())
            views.setInt(R.id.quick_btn_urgent_bg, "setColorFilter", Color.parseColor("#DC2626"))
            views.setInt(R.id.quick_btn_refresh, "setColorFilter", secondaryText)

            views.setOnClickPendingIntent(R.id.quick_add_bar, addNormalIntent)
            views.setOnClickPendingIntent(R.id.quick_btn_urgent, addUrgentIntent)
            views.setOnClickPendingIntent(R.id.quick_btn_refresh, refreshIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
