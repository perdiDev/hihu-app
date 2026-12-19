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
        val isDark = cfg.isDark(context)
        val bgColor = cfg.backgroundColor(context)
        val primaryText = if (isDark) Color.parseColor("#F2F2F0") else Color.parseColor("#151514")
        val secondaryText = if (isDark) Color.parseColor("#9EA3AE") else Color.parseColor("#5E5D58")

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
            views.setInt(R.id.quick_bg, "setColorFilter", bgColor)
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
