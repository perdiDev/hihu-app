package com.perdidev.gtaskwidget

import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.Paint
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import es.antonborri.home_widget.HomeWidgetPlugin

class GTaskWidgetService : RemoteViewsService() {
    companion object {
        const val EXTRA_MODE = "com.perdidev.gtaskwidget.EXTRA_MODE"
        const val MODE_ALL = "all"
        const val MODE_DUE = "due"
    }

    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory {
        val mode = intent.getStringExtra(EXTRA_MODE) ?: MODE_ALL
        return GTaskRemoteViewsFactory(applicationContext, mode)
    }
}

private class GTaskRemoteViewsFactory(
    private val context: Context,
    private val mode: String,
) : RemoteViewsService.RemoteViewsFactory {

    private var snapshot: WidgetSnapshot = WidgetSnapshot()
    private var visibleTasks: List<WidgetTaskItem> = emptyList()

    override fun onCreate() {
        loadSnapshot()
    }

    override fun onDataSetChanged() {
        loadSnapshot()
    }

    private fun loadSnapshot() {
        val prefs = HomeWidgetPlugin.getData(context)
        val raw = prefs.getString(WidgetSnapshot.PAYLOAD_KEY, null)
        snapshot = WidgetSnapshot.fromJson(raw)
        visibleTasks = if (mode == GTaskWidgetService.MODE_DUE) {
            snapshot.dueTasks.filter { !it.isCompleted }
        } else {
            snapshot.tasks
        }
    }

    override fun onDestroy() {}

    override fun getCount(): Int = if (snapshot.isSignedIn) visibleTasks.size else 0

    override fun getViewAt(position: Int): RemoteViews? {
        if (position < 0 || position >= visibleTasks.size) return null
        val task = visibleTasks[position]
        val cfg = snapshot.config
        val isDark = cfg.isDark(context)
        val accent = cfg.accentColor()
        val primaryText = if (isDark) Color.WHITE else Color.parseColor("#0F172A")
        val secondaryText = if (isDark) Color.parseColor("#94A3B8") else Color.parseColor("#64748B")

        val layoutRes = if (cfg.compactMode) {
            R.layout.gtask_widget_item_compact
        } else {
            R.layout.gtask_widget_item
        }
        val views = RemoteViews(context.packageName, layoutRes)

        // Checkbox state
        views.setImageViewResource(
            R.id.item_checkbox,
            if (task.isCompleted) R.drawable.ic_widget_checked else R.drawable.ic_widget_unchecked
        )
        views.setInt(
            R.id.item_checkbox,
            "setColorFilter",
            if (task.isCompleted) accent else secondaryText
        )

        // Title + strikethrough when completed
        views.setTextViewText(R.id.item_title, task.title)
        views.setTextColor(R.id.item_title, if (task.isCompleted) secondaryText else primaryText)
        val flags = if (task.isCompleted) {
            Paint.STRIKE_THRU_TEXT_FLAG or Paint.ANTI_ALIAS_FLAG
        } else {
            Paint.ANTI_ALIAS_FLAG
        }
        views.setInt(R.id.item_title, "setPaintFlags", flags)

        // Priority dot
        val showPrio = cfg.showPriority && task.priority != "none"
        views.setViewVisibility(R.id.item_priority_dot, if (showPrio) View.VISIBLE else View.GONE)
        if (showPrio) {
            views.setInt(R.id.item_priority_dot, "setColorFilter", task.priorityColor())
        }

        // Due date badge
        val hasDue = cfg.showDueDate && !task.due.isNullOrBlank()
        if (!cfg.compactMode) {
            val metaParts = mutableListOf<String>()
            if (hasDue) {
                metaParts.add(if (task.isDueToday) "Today" else task.due!!)
            }
            if (task.subtaskTotal > 0) {
                metaParts.add("${task.subtaskDone}/${task.subtaskTotal} subtasks")
            }
            if (metaParts.isNotEmpty()) {
                views.setViewVisibility(R.id.item_meta, View.VISIBLE)
                views.setTextViewText(R.id.item_meta, metaParts.joinToString("  •  "))
                views.setTextColor(
                    R.id.item_meta,
                    if (task.isOverdue) Color.parseColor("#EF4444") else secondaryText
                )
            } else {
                views.setViewVisibility(R.id.item_meta, View.GONE)
            }
        }

        // Fill-in intent to toggle completion in background via HomeWidgetBackgroundIntent
        val toggleUri = Uri.parse(
            "gtaskwidget://toggle?listId=${Uri.encode(task.taskListId)}" +
                "&taskId=${Uri.encode(task.id)}" +
                "&completed=${!task.isCompleted}"
        )
        val fillInIntent = Intent().apply { data = toggleUri }
        views.setOnClickFillInIntent(R.id.item_root, fillInIntent)

        return views
    }

    override fun getLoadingView(): RemoteViews? = null

    override fun getViewTypeCount(): Int = 2

    override fun getItemId(position: Int): Long = position.toLong()

    override fun hasStableIds(): Boolean = true
}
