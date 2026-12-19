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
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_TOGGLE_TASK = "com.perdidev.gtaskwidget.ACTION_TOGGLE_TASK"
        private const val HOME_WIDGET_BACKGROUND_ACTION =
            "es.antonborri.home_widget.action.BACKGROUND"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TOGGLE_TASK) {
            val uri = intent.data
            val taskId = uri?.getQueryParameter("taskId")
            val nextCompleted = uri?.getQueryParameter("completed") == "true"

            var shouldBroadcast = true
            if (!taskId.isNullOrBlank()) {
                // 1) Optimistically update local snapshot so checkbox & strikethrough flip immediately
                val prefs = HomeWidgetPlugin.getData(context)
                val raw = prefs.getString(WidgetSnapshot.PAYLOAD_KEY, null)
                val updatedJson = WidgetSnapshot.toggleTaskInJson(
                    raw,
                    taskId,
                    nextCompleted,
                )
                if (updatedJson != null) {
                    prefs.edit().putString(WidgetSnapshot.PAYLOAD_KEY, updatedJson).commit()
                    WidgetSnapshot.refreshAllWidgetProviders(context)
                } else if (!raw.isNullOrBlank()) {
                    // Already toggled (rapid double-tap) -> ignore duplicate broadcast.
                    shouldBroadcast = false
                }
            }

            // 2) Forward the toggle URI to home_widget's background receiver to sync with Google Tasks
            if (shouldBroadcast && uri != null) {
                val bgIntent = Intent(context, HomeWidgetBackgroundReceiver::class.java).apply {
                    action = HOME_WIDGET_BACKGROUND_ACTION
                    data = uri
                }
                context.sendBroadcast(bgIntent)
            }
            return
        }

        super.onReceive(context, intent)
    }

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
        val accentColor = cfg.accentColor()
        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, snapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 480,
            height = 360,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.TASK_LIST,
            accentColor = accentColor,
        )
        val primaryText = glassPalette.primaryText
        val secondaryText = glassPalette.secondaryText

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_widget)

            // Frosted glass background matching Calendar widget (true alpha, no white wash-out)
            views.setImageViewBitmap(R.id.widget_container, cardBitmap)
            views.setInt(R.id.widget_accent_dot, "setColorFilter", accentColor)
            views.setInt(R.id.widget_btn_add_bg, "setColorFilter", accentColor)

            // Header text & colors
            views.setTextViewText(R.id.widget_title, snapshot.listTitle)
            views.setTextColor(R.id.widget_title, primaryText)
            views.setTextColor(R.id.widget_count, secondaryText)
            views.setTextViewText(
                R.id.widget_count,
                if (snapshot.isSignedIn) "${snapshot.pendingCount} pending" else "Sign in required"
            )
            views.setInt(R.id.widget_btn_refresh, "setColorFilter", secondaryText)
            views.setInt(R.id.widget_btn_settings, "setColorFilter", secondaryText)

            // Divider tint
            views.setInt(R.id.widget_divider, "setBackgroundColor", glassPalette.divider)

            // Empty view
            views.setEmptyView(R.id.widget_task_list, R.id.widget_empty_view)
            views.setTextColor(R.id.widget_empty_view, secondaryText)
            views.setTextViewText(
                R.id.widget_empty_view,
                when {
                    !snapshot.isSignedIn -> "Tap here to sign in with Google Tasks"
                    snapshot.errorMessage != null -> snapshot.errorMessage
                    else -> "All caught up! Tap + to add a task."
                }
            )

            // Bind RemoteViewsService for scrollable list
            val serviceIntent = Intent(context, GTaskWidgetService::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                // Unique URI forces Android to recreate the factory when data updates
                data = Uri.parse(toUri(Intent.URI_INTENT_SCHEME))
            }
            views.setRemoteAdapter(R.id.widget_task_list, serviceIntent)

            // Click template for interactive rows: route through GTaskWidgetProvider first for an
            // instant optimistic UI flip, then forward to HomeWidgetBackgroundReceiver for API sync.
            // Keep `data` null and mark mutable (API 31+) so each row's fill-in Intent supplies its URI.
            val toggleIntent = Intent(context, GTaskWidgetProvider::class.java).apply {
                action = ACTION_TOGGLE_TASK
            }
            val mutableFlag = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_MUTABLE
            } else {
                0
            }
            val toggleTemplate = PendingIntent.getBroadcast(
                context,
                appWidgetId,
                toggleIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or mutableFlag
            )
            views.setPendingIntentTemplate(R.id.widget_task_list, toggleTemplate)

            // Refresh button -> background sync via home_widget callback
            val refreshIntent = HomeWidgetBackgroundIntent.getBroadcast(
                context,
                Uri.parse("gtaskwidget://refresh")
            )
            views.setOnClickPendingIntent(R.id.widget_btn_refresh, refreshIntent)

            // Quick-add button -> opens Flutter app straight into TaskEditorSheet
            val quickAddUri = Uri.parse("gtaskwidget://quick-add?listId=${snapshot.listId}")
            val quickAddIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                quickAddUri
            )
            views.setOnClickPendingIntent(R.id.widget_btn_add, quickAddIntent)

            // Settings button -> opens Widget Customization screen
            val settingsIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("gtaskwidget://settings")
            )
            views.setOnClickPendingIntent(R.id.widget_btn_settings, settingsIntent)

            // Header / empty click -> launch app
            val openAppIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("gtaskwidget://open")
            )
            views.setOnClickPendingIntent(R.id.widget_title, openAppIntent)
            views.setOnClickPendingIntent(R.id.widget_empty_view, openAppIntent)

            // Toggle visibility of quick add when signed out
            views.setViewVisibility(
                R.id.widget_btn_add,
                if (snapshot.isSignedIn) View.VISIBLE else View.GONE
            )

            appWidgetManager.updateAppWidget(appWidgetId, views)
            appWidgetManager.notifyAppWidgetViewDataChanged(appWidgetId, R.id.widget_task_list)
        }
    }
}
