package com.perdidev.gtaskwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskTodayWidgetProvider : HomeWidgetProvider() {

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
            height = 260,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 42f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TODAY,
            accentColor = cfg.accentColor(),
        )
        val primaryText = glassPalette.primaryText
        val secondaryText = glassPalette.secondaryText
        val dividerColor = glassPalette.divider

        val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("gtaskwidget://refresh")
        )
        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open")
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_today_widget)
            views.setImageViewBitmap(R.id.today_bg, cardBitmap)
            views.setTextColor(R.id.today_title, primaryText)
            views.setInt(R.id.today_divider, "setBackgroundColor", dividerColor)
            views.setInt(R.id.today_btn_refresh, "setColorFilter", secondaryText)
            views.setOnClickPendingIntent(R.id.today_btn_refresh, refreshIntent)
            views.setOnClickPendingIntent(R.id.today_title, openAppIntent)

            if (snapshot.isSignedIn && snapshot.overdueCount > 0) {
                views.setViewVisibility(R.id.today_overdue_badge, View.VISIBLE)
                views.setTextViewText(R.id.today_overdue_badge, "${snapshot.overdueCount} OVERDUE")
            } else {
                views.setViewVisibility(R.id.today_overdue_badge, View.GONE)
            }

            views.setEmptyView(R.id.today_task_list, R.id.today_empty_view)
            views.setTextColor(R.id.today_empty_view, secondaryText)
            views.setTextViewText(
                R.id.today_empty_view,
                if (!snapshot.isSignedIn) "Tap to sign in with Google Tasks"
                else "Nothing overdue or due today"
            )
            views.setOnClickPendingIntent(R.id.today_empty_view, openAppIntent)

            val serviceIntent = Intent(context, GTaskWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                putExtra(GTaskWidgetService.EXTRA_MODE, GTaskWidgetService.MODE_DUE)
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.today_task_list, serviceIntent)

            val toggleIntent = Intent(context, GTaskWidgetProvider::class.java).apply {
                action = GTaskWidgetProvider.ACTION_TOGGLE_TASK
            }
            val mutableFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_MUTABLE
            } else {
                0
            }
            val toggleTemplate = PendingIntent.getBroadcast(
                context,
                appWidgetId + 2000,
                toggleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or mutableFlag
            )
            views.setPendingIntentTemplate(R.id.today_task_list, toggleTemplate)

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.today_task_list)
        }
    }
}
