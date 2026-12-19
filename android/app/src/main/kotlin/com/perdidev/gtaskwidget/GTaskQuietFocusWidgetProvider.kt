package com.perdidev.gtaskwidget

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.view.Gravity
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import kotlin.math.abs

class GTaskQuietFocusWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_QUIET_FOCUS_TICK = "com.perdidev.gtaskwidget.ACTION_QUIET_FOCUS_TICK"
        private const val ALARM_REQUEST_CODE = 8421

        fun refreshAndReschedule(context: Context) {
            val prefs = HomeWidgetPlugin.getData(context)
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, GTaskQuietFocusWidgetProvider::class.java)
            )
            if (ids.isNotEmpty()) {
                GTaskQuietFocusWidgetProvider().onUpdate(context, manager, ids, prefs)
            } else {
                cancelNextTick(context)
            }
        }

        private fun buildTickPendingIntent(context: Context): PendingIntent {
            val intent = Intent(context, GTaskQuietFocusWidgetProvider::class.java).apply {
                action = ACTION_QUIET_FOCUS_TICK
            }
            return PendingIntent.getBroadcast(
                context,
                ALARM_REQUEST_CODE,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        }

        fun cancelNextTick(context: Context) {
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            alarmManager.cancel(buildTickPendingIntent(context))
        }

        private fun scheduleTickAt(context: Context, triggerAtMillis: Long) {
            val now = System.currentTimeMillis()
            val safeTrigger = triggerAtMillis.coerceAtLeast(now + 2_000L)
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val pending = buildTickPendingIntent(context)

            alarmManager.cancel(pending)
            val canExact = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                alarmManager.canScheduleExactAlarms()
            } else {
                true
            }

            if (canExact) {
                alarmManager.setExactAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    safeTrigger,
                    pending
                )
            } else {
                alarmManager.setAndAllowWhileIdle(
                    AlarmManager.RTC_WAKEUP,
                    safeTrigger,
                    pending
                )
            }
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_QUIET_FOCUS_TICK) {
            refreshAndReschedule(context)
            return
        }
        super.onReceive(context, intent)
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        cancelNextTick(context)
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
            width = 420,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.QUIET_FOCUS,
            accentColor = accentColor,
        )
        val primaryText = glassPalette.primaryText
        val mutedText = Color.argb(
            (0.62 * 255).toInt(),
            Color.red(primaryText),
            Color.green(primaryText),
            Color.blue(primaryText),
        )
        val emptyTitleColor = Color.argb(
            (0.78 * 255).toInt(),
            Color.red(primaryText),
            Color.green(primaryText),
            Color.blue(primaryText),
        )

        val nowMillis = System.currentTimeMillis()
        val elapsedNow = SystemClock.elapsedRealtime()
        val selectedTask = selectTopTask(snapshot, nowMillis)
        val isSerif = cfg.quietTypography == "serif"
        val isCentered = cfg.quietAlignment == "center"
        val gravity = if (isCentered) Gravity.CENTER else (Gravity.CENTER_VERTICAL or Gravity.START)
        val footerGravity = if (isCentered) Gravity.CENTER else (Gravity.CENTER_VERTICAL or Gravity.START)

        val fallbackCategory = snapshot.quietFocusCategoryTitle?.takeIf { it.isNotBlank() }
            ?: if (cfg.quietFocusCategoryId.isNullOrBlank()) "All Categories" else snapshot.listTitle

        var nextAlarmAt: Long? = null

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_quiet_focus_widget)
            views.setImageViewBitmap(R.id.quiet_focus_bg, cardBitmap)
            views.setViewVisibility(R.id.quiet_focus_border, View.GONE)

            // Alignment
            views.setInt(R.id.quiet_focus_content, "setGravity", gravity)
            views.setInt(R.id.quiet_focus_footer, "setGravity", footerGravity)
            val textGravity = if (isCentered) Gravity.CENTER_HORIZONTAL else Gravity.START
            views.setInt(R.id.quiet_focus_title_sans, "setGravity", textGravity)
            views.setInt(R.id.quiet_focus_title_serif, "setGravity", textGravity)

            // Typography toggle (Sans-serif vs Editorial Serif)
            val activeTitleId = if (isSerif) R.id.quiet_focus_title_serif else R.id.quiet_focus_title_sans
            val hiddenTitleId = if (isSerif) R.id.quiet_focus_title_sans else R.id.quiet_focus_title_serif
            views.setViewVisibility(activeTitleId, View.VISIBLE)
            views.setViewVisibility(hiddenTitleId, View.GONE)

            // Reset chronometer safely before binding new state
            views.setChronometer(R.id.quiet_focus_chrono, elapsedNow, null, false)
            views.setViewVisibility(R.id.quiet_focus_chrono, View.GONE)
            views.setViewVisibility(R.id.quiet_focus_time_text, View.GONE)
            views.setViewVisibility(R.id.quiet_focus_sep, View.GONE)
            views.setViewVisibility(R.id.quiet_focus_category, View.GONE)

            views.setTextColor(R.id.quiet_focus_chrono, accentColor)
            views.setTextColor(R.id.quiet_focus_time_text, accentColor)
            views.setTextColor(R.id.quiet_focus_sep, mutedText)
            views.setTextColor(R.id.quiet_focus_category, mutedText)

            if (!snapshot.isSignedIn) {
                views.setTextViewText(activeTitleId, "Sign in required")
                views.setTextColor(activeTitleId, emptyTitleColor)
                views.setViewVisibility(R.id.quiet_focus_time_text, View.VISIBLE)
                views.setTextViewText(R.id.quiet_focus_time_text, "Tap to open")

                val openIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("gtaskwidget://open")
                )
                views.setOnClickPendingIntent(R.id.quiet_focus_content, openIntent)
            } else if (selectedTask == null) {
                views.setTextViewText(activeTitleId, "All clear for now.")
                views.setTextColor(activeTitleId, emptyTitleColor)

                if (cfg.quietShowCategoryLabel && fallbackCategory.isNotBlank()) {
                    views.setViewVisibility(R.id.quiet_focus_category, View.VISIBLE)
                    views.setTextViewText(R.id.quiet_focus_category, fallbackCategory)
                }

                val listUri = if (!cfg.quietFocusCategoryId.isNullOrBlank()) {
                    Uri.parse("gtaskwidget://list?listId=${Uri.encode(cfg.quietFocusCategoryId)}")
                } else {
                    Uri.parse("gtaskwidget://open")
                }
                val openIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    listUri
                )
                views.setOnClickPendingIntent(R.id.quiet_focus_content, openIntent)
            } else {
                views.setTextViewText(activeTitleId, selectedTask.title)
                views.setTextColor(activeTitleId, primaryText)

                val dueTargetMillis = parseDueTargetMillis(selectedTask.due, selectedTask.dueTime)
                val inCountdown = shouldShowCountdown(
                    dueTargetMillis = dueTargetMillis,
                    trigger = cfg.quietCountdownTrigger,
                    customMinutes = cfg.quietCustomTriggerMinutes,
                    nowMillis = nowMillis,
                )
                val useLiveTimer = inCountdown &&
                    cfg.quietCountdownFormat == "liveTimer" &&
                    dueTargetMillis != null
                val twoDaysMillis = 48L * 3600_000L
                val deltaMillis = if (dueTargetMillis != null) dueTargetMillis - nowMillis else Long.MAX_VALUE

                var hasTimeLabel = false
                if (useLiveTimer && dueTargetMillis != null && abs(deltaMillis) < twoDaysMillis) {
                    hasTimeLabel = true
                    views.setViewVisibility(R.id.quiet_focus_chrono, View.VISIBLE)
                    if (deltaMillis >= 0L) {
                        val base = elapsedNow + deltaMillis
                        views.setChronometerCountDown(R.id.quiet_focus_chrono, true)
                        views.setChronometer(R.id.quiet_focus_chrono, base, "%s", true)
                    } else {
                        val overdueMillis = (nowMillis - dueTargetMillis).coerceAtLeast(0L)
                        val base = elapsedNow - overdueMillis
                        views.setChronometerCountDown(R.id.quiet_focus_chrono, false)
                        views.setChronometer(R.id.quiet_focus_chrono, base, "+%s", true)
                    }
                } else {
                    val timeLabel = if (inCountdown && dueTargetMillis != null) {
                        formatCalmCountdown(dueTargetMillis, nowMillis)
                    } else {
                        formatStaticTime(selectedTask, nowMillis)
                    }
                    if (timeLabel.isNotBlank()) {
                        hasTimeLabel = true
                        views.setViewVisibility(R.id.quiet_focus_time_text, View.VISIBLE)
                        views.setTextViewText(R.id.quiet_focus_time_text, timeLabel)
                    }
                }

                val categoryLabel = selectedTask.categoryTitle.ifBlank { fallbackCategory }
                val showCategory = cfg.quietShowCategoryLabel && categoryLabel.isNotBlank()
                if (hasTimeLabel && showCategory) {
                    views.setViewVisibility(R.id.quiet_focus_sep, View.VISIBLE)
                }
                if (showCategory) {
                    views.setViewVisibility(R.id.quiet_focus_category, View.VISIBLE)
                    views.setTextViewText(R.id.quiet_focus_category, categoryLabel)
                }

                // Compute next exact alarm transition moment for this task
                if (dueTargetMillis != null) {
                    val candidateTick = computeNextTransitionMillis(
                        dueTargetMillis = dueTargetMillis,
                        trigger = cfg.quietCountdownTrigger,
                        customMinutes = cfg.quietCustomTriggerMinutes,
                        format = cfg.quietCountdownFormat,
                        nowMillis = nowMillis,
                    )
                    if (candidateTick != null && (nextAlarmAt == null || candidateTick < nextAlarmAt)) {
                        nextAlarmAt = candidateTick
                    }
                }

                // Tap opens task detail directly (never conflicts with Focus Pin's tap-to-complete)
                val taskUri = Uri.parse(
                    "gtaskwidget://task?listId=${Uri.encode(selectedTask.taskListId)}" +
                        "&taskId=${Uri.encode(selectedTask.id)}"
                )
                val openTaskIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    taskUri
                )
                views.setOnClickPendingIntent(R.id.quiet_focus_content, openTaskIntent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }

        if (nextAlarmAt != null) {
            scheduleTickAt(context, nextAlarmAt)
        } else {
            cancelNextTick(context)
        }
    }

    private fun selectTopTask(snapshot: WidgetSnapshot, nowMillis: Long): WidgetTaskItem? {
        val filterCategory = snapshot.config.quietFocusCategoryId?.trim()?.takeIf { it.isNotEmpty() }
        val pool = if (snapshot.quietFocusTasks.isNotEmpty()) {
            snapshot.quietFocusTasks
        } else {
            snapshot.tasks.map { it.copy(categoryTitle = it.categoryTitle.ifBlank { snapshot.listTitle }) }
        }

        val candidates = pool.filter { item ->
            !item.isCompleted && (filterCategory == null || item.taskListId == filterCategory)
        }
        if (candidates.isEmpty()) return null

        return candidates.minWithOrNull { a, b ->
            val aTarget = parseDueTargetMillis(a.due, a.dueTime)
            val bTarget = parseDueTargetMillis(b.due, b.dueTime)
            when {
                aTarget != null && bTarget != null -> {
                    val aDelta = aTarget - nowMillis
                    val bDelta = bTarget - nowMillis
                    val byAbs = abs(aDelta).compareTo(abs(bDelta))
                    if (byAbs != 0) byAbs
                    else {
                        val aOverdue = aDelta < 0
                        val bOverdue = bDelta < 0
                        if (aOverdue != bOverdue) (if (aOverdue) -1 else 1)
                        else priorityWeight(a.priority).compareTo(priorityWeight(b.priority))
                    }
                }
                aTarget != null -> -1
                bTarget != null -> 1
                else -> priorityWeight(a.priority).compareTo(priorityWeight(b.priority))
            }
        }
    }

    private fun priorityWeight(priority: String): Int = when (priority) {
        "high" -> 0
        "medium" -> 1
        "low" -> 2
        else -> 3
    }

    private fun triggerWindowMinutes(trigger: String, customMinutes: Int): Int? = when (trigger) {
        "within15m" -> 15
        "within30m" -> 30
        "within1h" -> 60
        "within3h" -> 180
        "within6h" -> 360
        "custom" -> customMinutes.coerceIn(1, 10080)
        else -> null
    }

    private fun shouldShowCountdown(
        dueTargetMillis: Long?,
        trigger: String,
        customMinutes: Int,
        nowMillis: Long,
    ): Boolean {
        if (dueTargetMillis == null) return false
        return when (trigger) {
            "never" -> false
            "always" -> true
            "sameDay" -> {
                if (dueTargetMillis <= nowMillis) return true
                val nowCal = Calendar.getInstance().apply { timeInMillis = nowMillis }
                val dueCal = Calendar.getInstance().apply { timeInMillis = dueTargetMillis }
                nowCal.get(Calendar.YEAR) == dueCal.get(Calendar.YEAR) &&
                    nowCal.get(Calendar.DAY_OF_YEAR) == dueCal.get(Calendar.DAY_OF_YEAR)
            }
            else -> {
                val mins = triggerWindowMinutes(trigger, customMinutes) ?: 60
                val delta = dueTargetMillis - nowMillis
                delta <= mins.toLong() * 60_000L
            }
        }
    }

    private fun computeNextTransitionMillis(
        dueTargetMillis: Long,
        trigger: String,
        customMinutes: Int,
        format: String,
        nowMillis: Long,
    ): Long? {
        if (trigger == "never") return null

        val inCountdown = shouldShowCountdown(dueTargetMillis, trigger, customMinutes, nowMillis)
        val candidates = mutableListOf<Long>()

        // 1. Threshold transition moment (time -> countdown)
        if (!inCountdown) {
            when (trigger) {
                "sameDay" -> {
                    val startOfDueDay = Calendar.getInstance().apply {
                        timeInMillis = dueTargetMillis
                        set(Calendar.HOUR_OF_DAY, 0)
                        set(Calendar.MINUTE, 0)
                        set(Calendar.SECOND, 0)
                        set(Calendar.MILLISECOND, 0)
                    }.timeInMillis
                    if (startOfDueDay > nowMillis) candidates.add(startOfDueDay)
                }
                else -> {
                    val mins = triggerWindowMinutes(trigger, customMinutes)
                    if (mins != null) {
                        val threshold = dueTargetMillis - (mins.toLong() * 60_000L)
                        if (threshold > nowMillis) candidates.add(threshold)
                    }
                }
            }
        }

        // 2. Exact due time transition (upcoming -> Now / overdue)
        if (dueTargetMillis > nowMillis) {
            candidates.add(dueTargetMillis)
        }

        // 3. Calm text minute tick while actively inside countdown/overdue
        if (inCountdown && format != "liveTimer") {
            val nextMinute = ((nowMillis / 60_000L) + 1L) * 60_000L
            if (nextMinute > nowMillis) {
                candidates.add(nextMinute)
            }
        }

        return candidates.minOrNull()
    }

    private fun formatCalmCountdown(dueTargetMillis: Long, nowMillis: Long): String {
        val diffMillis = dueTargetMillis - nowMillis
        val absSeconds = abs(diffMillis) / 1000L
        if (absSeconds < 60L) return "Now"

        val totalMinutes = if (diffMillis < 0L) {
            (absSeconds / 60L).coerceAtLeast(1L)
        } else {
            ((absSeconds + 59L) / 60L).coerceAtLeast(1L)
        }

        val days = totalMinutes / (60L * 24L)
        val hours = (totalMinutes % (60L * 24L)) / 60L
        val minutes = totalMinutes % 60L

        val span = when {
            days > 0L -> if (hours > 0L) "${days}d ${hours}h" else "${days}d"
            hours > 0L -> if (minutes > 0L) "${hours}h ${minutes}m" else "${hours}h"
            else -> "${minutes}m"
        }

        return if (diffMillis < 0L) "$span ago" else "in $span"
    }

    private fun formatStaticTime(task: WidgetTaskItem, nowMillis: Long): String {
        val due = task.due?.takeIf { it.isNotBlank() } ?: return "Anytime"
        val parts = due.trim().split("-")
        if (parts.size != 3) return due
        val year = parts[0].toIntOrNull() ?: return due
        val month = parts[1].toIntOrNull() ?: return due
        val day = parts[2].toIntOrNull() ?: return due

        val nowCal = Calendar.getInstance().apply {
            timeInMillis = nowMillis
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dueCal = Calendar.getInstance().apply {
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1)
            set(Calendar.DAY_OF_MONTH, day)
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
        val dayDiff = ((dueCal.timeInMillis - nowCal.timeInMillis) / 86_400_000L).toInt()
        val hasTime = !task.dueTime.isNullOrBlank()

        val monthNames = arrayOf(
            "Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
        )
        val shortDate = monthNames.getOrNull(month - 1)?.let { m ->
            if (year == nowCal.get(Calendar.YEAR)) "$day $m" else "$day $m $year"
        } ?: due

        return when {
            hasTime && dayDiff == 0 -> task.dueTime!!
            hasTime && dayDiff == 1 -> "Tomorrow · ${task.dueTime}"
            hasTime && dayDiff == -1 -> "Yesterday · ${task.dueTime}"
            hasTime -> "$shortDate · ${task.dueTime}"
            dayDiff == 0 -> "Today"
            dayDiff == 1 -> "Tomorrow"
            dayDiff == -1 -> "Yesterday"
            else -> shortDate
        }
    }

    private fun parseDueTargetMillis(due: String?, dueTime: String?): Long? {
        if (due.isNullOrBlank()) return null
        val parts = due.trim().split("-")
        if (parts.size != 3) return null
        val year = parts[0].toIntOrNull() ?: return null
        val month = parts[1].toIntOrNull() ?: return null
        val day = parts[2].toIntOrNull() ?: return null

        val timeParts = dueTime?.trim()?.split(":")
        val hour = if (timeParts?.size == 2) timeParts[0].toIntOrNull()?.takeIf { it in 0..23 } else null
        val minute = if (timeParts?.size == 2) timeParts[1].toIntOrNull()?.takeIf { it in 0..59 } else null

        return Calendar.getInstance().apply {
            set(Calendar.YEAR, year)
            set(Calendar.MONTH, month - 1)
            set(Calendar.DAY_OF_MONTH, day)
            if (hour != null && minute != null) {
                set(Calendar.HOUR_OF_DAY, hour)
                set(Calendar.MINUTE, minute)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            } else {
                set(Calendar.HOUR_OF_DAY, 23)
                set(Calendar.MINUTE, 59)
                set(Calendar.SECOND, 59)
                set(Calendar.MILLISECOND, 999)
            }
        }.timeInMillis
    }
}
