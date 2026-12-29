package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskQuickActionsWidgetProvider : HomeWidgetProvider() {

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

        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, taskSnapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 480,
            height = 130,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 38f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.QUICK_ACTIONS,
            accentColor = accentColor,
        )

        val addTaskIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://quick-add"),
        )
        val addHabitIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://new-habit"),
        )
        val startFocusIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://focus"),
        )
        val addNoteIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://new-note"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_quick_actions_widget)
            views.setImageViewBitmap(R.id.quick_actions_bg, cardBitmap)

            views.setInt(R.id.qa_icon_task, "setColorFilter", accentColor)
            views.setInt(R.id.qa_icon_habit, "setColorFilter", accentColor)
            views.setInt(R.id.qa_icon_focus, "setColorFilter", accentColor)
            views.setInt(R.id.qa_icon_note, "setColorFilter", accentColor)

            views.setTextColor(R.id.qa_label_task, glassPalette.primaryText)
            views.setTextColor(R.id.qa_label_habit, glassPalette.primaryText)
            views.setTextColor(R.id.qa_label_focus, glassPalette.primaryText)
            views.setTextColor(R.id.qa_label_note, glassPalette.primaryText)

            views.setOnClickPendingIntent(R.id.qa_btn_task, addTaskIntent)
            views.setOnClickPendingIntent(R.id.qa_btn_habit, addHabitIntent)
            views.setOnClickPendingIntent(R.id.qa_btn_focus, startFocusIntent)
            views.setOnClickPendingIntent(R.id.qa_btn_note, addNoteIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
