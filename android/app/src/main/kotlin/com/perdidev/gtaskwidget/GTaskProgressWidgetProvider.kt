package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskProgressWidgetProvider : HomeWidgetProvider() {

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
        val accent = cfg.accentColor()
        val bgColor = cfg.backgroundColor(context)
        val primaryText = if (isDark) Color.parseColor("#F2F2F0") else Color.parseColor("#151514")
        val secondaryText = if (isDark) Color.parseColor("#9EA3AE") else Color.parseColor("#5E5D58")
        val dangerText = if (snapshot.overdueCount > 0) Color.parseColor("#EF4444") else secondaryText

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open")
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_progress_widget)
            views.setInt(R.id.progress_bg, "setColorFilter", bgColor)
            views.setInt(R.id.progress_dot, "setColorFilter", accent)
            views.setTextViewText(
                R.id.progress_list_title,
                if (snapshot.isSignedIn) snapshot.listTitle else "Google Tasks"
            )
            views.setTextColor(R.id.progress_list_title, primaryText)
            views.setTextViewText(R.id.progress_percent, "${snapshot.completionPercent}%")
            views.setTextColor(R.id.progress_percent, primaryText)
            views.setProgressBar(R.id.progress_bar, 100, snapshot.completionPercent, false)

            views.setTextViewText(R.id.progress_pending, "${snapshot.pendingCount} pending")
            views.setTextColor(R.id.progress_pending, secondaryText)
            views.setTextViewText(R.id.progress_overdue, "${snapshot.overdueCount} overdue")
            views.setTextColor(R.id.progress_overdue, dangerText)
            views.setTextViewText(R.id.progress_done, "${snapshot.completedCount} done")
            views.setTextColor(R.id.progress_done, secondaryText)

            views.setOnClickPendingIntent(R.id.progress_root, openAppIntent)
            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
