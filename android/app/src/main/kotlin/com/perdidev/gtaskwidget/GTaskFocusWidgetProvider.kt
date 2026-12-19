package com.perdidev.gtaskwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.os.SystemClock
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundReceiver
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import kotlin.math.abs
import kotlin.math.roundToInt

class GTaskFocusWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_TOGGLE_FOCUS = "com.perdidev.gtaskwidget.ACTION_TOGGLE_FOCUS"
        private const val HOME_WIDGET_BACKGROUND_ACTION =
            "es.antonborri.home_widget.action.BACKGROUND"

        private val FINISH_QUOTES = arrayOf(
            "The world will be better",
            "Small steps build great days",
            "Focus done. Breathe easy.",
            "Peace follows progress",
            "Well done. Enjoy the quiet.",
            "Clear mind, light shoulders",
            "Momentum is on your side",
            "You made today count",
        )
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_TOGGLE_FOCUS) {
            val uri = intent.data
            val taskId = uri?.getQueryParameter("taskId")
            val nextCompleted = uri?.getQueryParameter("completed") == "true"

            var shouldBroadcast = true
            if (!taskId.isNullOrBlank()) {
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
        val isDark = cfg.isDark(context)
        val customBase = cfg.customBackgroundBaseColor()
        val glassPalette = WidgetSurfaceRenderer.paletteForGlass(customBase)

        val pendingQueue = snapshot.focusQueue.filter { !it.isCompleted }
        val nowMillis = System.currentTimeMillis()
        val activeStarred = pendingQueue
            .filter { item ->
                if (!item.isStarred) return@filter false
                val target = parseDueTargetMillis(item.due, item.dueTime) ?: return@filter false
                if (item.remindBeforeMinutes <= 0) return@filter true
                nowMillis >= target - (item.remindBeforeMinutes.toLong() * 60_000L)
            }
            .minByOrNull { parseDueTargetMillis(it.due, it.dueTime) ?: Long.MAX_VALUE }

        val task = activeStarred
            ?: snapshot.focusTask?.takeIf { !it.isCompleted }
            ?: pendingQueue.firstOrNull()
        val queueCount = when {
            pendingQueue.isNotEmpty() -> pendingQueue.size
            task != null -> 1
            else -> 0
        }

        val dueTargetMillis = task?.let { parseDueTargetMillis(it.due, it.dueTime) }
        val isOverdueByTime = dueTargetMillis != null && dueTargetMillis < nowMillis
        val isUrgentOverdue = snapshot.isSignedIn && task != null && (task.isOverdue || isOverdueByTime)
        val isCountdownActive = snapshot.isSignedIn &&
            task != null &&
            !isUrgentOverdue &&
            dueTargetMillis != null &&
            task.isStarred &&
            (task.remindBeforeMinutes <= 0 ||
                nowMillis >= dueTargetMillis - (task.remindBeforeMinutes.toLong() * 60_000L))

        // Dynamic widget surface: frosted slate-blue glass by default, tinted glass on countdown/overdue
        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, snapshot)
        val accentColor = cfg.accentColor()
        val cardBitmap = when {
            isUrgentOverdue -> WidgetSurfaceRenderer.renderTintedGlassCardBitmap(
                width = 420,
                height = 240,
                opacity = cfg.backgroundOpacity,
                baseColor = if (isDark) Color.parseColor("#2A0C10") else Color.parseColor("#FEE2E2"),
                cornerRadiusPx = 44f,
                minOpacity = 0.78,
                themePreset = themePreset,
                mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.FOCUS,
                accentColor = accentColor,
            )
            isCountdownActive -> WidgetSurfaceRenderer.renderTintedGlassCardBitmap(
                width = 420,
                height = 240,
                opacity = cfg.backgroundOpacity,
                baseColor = if (isDark) Color.parseColor("#2D1B06") else Color.parseColor("#FEF3C7"),
                cornerRadiusPx = 44f,
                minOpacity = 0.75,
                themePreset = themePreset,
                mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.FOCUS,
                accentColor = accentColor,
            )
            else -> WidgetSurfaceRenderer.renderGlassCardBitmap(
                width = 420,
                height = 240,
                opacity = cfg.backgroundOpacity,
                customBase = customBase,
                cornerRadiusPx = 44f,
                themePreset = themePreset,
                mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.FOCUS,
                accentColor = accentColor,
            )
        }

        val primaryText = when {
            isUrgentOverdue -> if (isDark) Color.WHITE else Color.parseColor("#7F1D1D")
            isCountdownActive -> if (isDark) Color.parseColor("#FFFBEB") else Color.parseColor("#78350F")
            else -> glassPalette.primaryText
        }
        val secondaryText = when {
            isUrgentOverdue -> if (isDark) Color.parseColor("#FCA5A5") else Color.parseColor("#991B1B")
            isCountdownActive -> if (isDark) Color.parseColor("#FCD34D") else Color.parseColor("#92400E")
            else -> glassPalette.secondaryText
        }
        val pillTextColor = when {
            isUrgentOverdue -> if (isDark) Color.parseColor("#FEE2E2") else Color.parseColor("#991B1B")
            isCountdownActive -> if (isDark) Color.parseColor("#FEF3C7") else Color.parseColor("#92400E")
            glassPalette.useLightText -> Color.parseColor("#F5F5F3")
            else -> Color.parseColor("#18181B")
        }
        val useLightPill = isUrgentOverdue || isCountdownActive || glassPalette.useLightText

        val openAppIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://open")
        )

        val quoteIndex = abs(
            (snapshot.completedCount * 31) +
                Calendar.getInstance().get(Calendar.DAY_OF_YEAR)
        ) % FINISH_QUOTES.size
        val finishQuote = FINISH_QUOTES[quoteIndex]

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_focus_widget)
            views.setImageViewBitmap(R.id.focus_bg, cardBitmap)

            // Default glass rim is drawn directly in the bitmap; keep colored borders for countdown/overdue
            views.setViewVisibility(R.id.focus_border, View.GONE)
            views.setViewVisibility(
                R.id.focus_countdown_border,
                if (isCountdownActive) View.VISIBLE else View.GONE
            )
            views.setViewVisibility(
                R.id.focus_urgent_border,
                if (isUrgentOverdue) View.VISIBLE else View.GONE
            )

            if (!snapshot.isSignedIn) {
                views.setViewVisibility(R.id.focus_queue_badge, View.GONE)
                hideTimePill(views)
                views.setViewVisibility(R.id.focus_meta, View.VISIBLE)
                views.setTextViewText(R.id.focus_title, "Sign in required")
                views.setTextViewTextSize(R.id.focus_title, TypedValue.COMPLEX_UNIT_SP, 20f)
                views.setTextColor(R.id.focus_title, primaryText)
                views.setTextViewText(R.id.focus_meta, "TAP TO CONNECT GOOGLE TASKS")
                views.setTextColor(R.id.focus_meta, secondaryText)
                views.setOnClickPendingIntent(R.id.focus_content, openAppIntent)
            } else if (task == null) {
                // Finished state -> calm, prominent random motivational quote
                views.setViewVisibility(R.id.focus_queue_badge, View.GONE)
                hideTimePill(views)
                views.setViewVisibility(R.id.focus_meta, View.GONE)
                views.setTextViewText(R.id.focus_title, finishQuote)
                views.setTextViewTextSize(R.id.focus_title, TypedValue.COMPLEX_UNIT_SP, 20f)
                views.setTextColor(R.id.focus_title, primaryText)
                views.setOnClickPendingIntent(R.id.focus_content, openAppIntent)
            } else {
                // Quiet queue count in top-right if more than 1 task in queue
                if (queueCount > 1) {
                    views.setViewVisibility(R.id.focus_queue_badge, View.VISIBLE)
                    views.setTextViewText(R.id.focus_queue_badge, "1/$queueCount")
                    views.setTextColor(R.id.focus_queue_badge, secondaryText)
                } else {
                    views.setViewVisibility(R.id.focus_queue_badge, View.GONE)
                }

                // Centered time / live countdown pill
                bindTimePill(
                    views = views,
                    task = task,
                    dueTargetMillis = dueTargetMillis,
                    isUrgentOverdue = isUrgentOverdue,
                    isCountdownActive = isCountdownActive,
                    isDark = useLightPill,
                    pillTextColor = pillTextColor,
                )

                // Prominent big centered task title
                val titleSizeSp = when {
                    task.title.length <= 22 -> 24f
                    task.title.length <= 36 -> 21f
                    else -> 18.5f
                }
                views.setTextViewText(R.id.focus_title, task.title)
                views.setTextViewTextSize(R.id.focus_title, TypedValue.COMPLEX_UNIT_SP, titleSizeSp)
                views.setTextColor(R.id.focus_title, primaryText)

                // Quiet meta subtitle only when helpful (overdue or repeat)
                val metaText = when {
                    isUrgentOverdue && task.overdueDays > 0 -> "OVERDUE ${task.overdueDays}D"
                    isUrgentOverdue -> "OVERDUE · TAP TO CLEAR"
                    isCountdownActive -> "COUNTDOWN ACTIVE"
                    task.repeatLabel.isNotBlank() -> task.repeatLabel.uppercase()
                    else -> ""
                }
                if (metaText.isNotEmpty()) {
                    views.setViewVisibility(R.id.focus_meta, View.VISIBLE)
                    views.setTextViewText(R.id.focus_meta, metaText)
                    views.setTextColor(R.id.focus_meta, secondaryText)
                } else {
                    views.setViewVisibility(R.id.focus_meta, View.GONE)
                }

                // Tap anywhere -> complete & advance queue
                val toggleUri = Uri.parse(
                    "gtaskwidget://toggle?listId=${Uri.encode(task.taskListId)}" +
                        "&taskId=${Uri.encode(task.id)}" +
                        "&completed=true"
                )
                val toggleIntent = Intent(context, GTaskFocusWidgetProvider::class.java).apply {
                    action = ACTION_TOGGLE_FOCUS
                    data = toggleUri
                }
                val togglePending = PendingIntent.getBroadcast(
                    context,
                    appWidgetId + 4000,
                    toggleIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.focus_content, togglePending)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun hideTimePill(views: RemoteViews) {
        views.setChronometer(R.id.focus_timer_chrono, SystemClock.elapsedRealtime(), null, false)
        views.setViewVisibility(R.id.focus_time_pill, View.GONE)
        views.setViewVisibility(R.id.focus_timer_chrono, View.GONE)
        views.setViewVisibility(R.id.focus_timer_text, View.GONE)
    }

    private fun bindTimePill(
        views: RemoteViews,
        task: WidgetTaskItem,
        dueTargetMillis: Long?,
        isUrgentOverdue: Boolean,
        isCountdownActive: Boolean,
        isDark: Boolean,
        pillTextColor: Int,
    ) {
        val pillDrawable = when {
            isUrgentOverdue -> R.drawable.focus_time_pill_urgent
            isCountdownActive -> R.drawable.focus_time_pill_countdown
            isDark -> R.drawable.focus_time_pill
            else -> R.drawable.focus_time_pill_light
        }
        views.setInt(R.id.focus_time_pill, "setBackgroundResource", pillDrawable)

        if (dueTargetMillis == null) {
            hideTimePill(views)
            return
        }

        val nowMillis = System.currentTimeMillis()
        val elapsedNow = SystemClock.elapsedRealtime()
        val deltaMillis = dueTargetMillis - nowMillis
        val twoDaysMillis = 48L * 3600_000L
        val oneDayMillis = 24L * 3600_000L

        views.setViewVisibility(R.id.focus_time_pill, View.VISIBLE)

        when {
            isUrgentOverdue || deltaMillis < 0L -> {
                val overdueMillis = (nowMillis - dueTargetMillis).coerceAtLeast(0L)
                if (overdueMillis < twoDaysMillis) {
                    val base = elapsedNow - overdueMillis
                    views.setViewVisibility(R.id.focus_timer_text, View.GONE)
                    views.setViewVisibility(R.id.focus_timer_chrono, View.VISIBLE)
                    views.setTextColor(R.id.focus_timer_chrono, pillTextColor)
                    views.setChronometerCountDown(R.id.focus_timer_chrono, false)
                    views.setChronometer(R.id.focus_timer_chrono, base, "+%s", true)
                } else {
                    val lateDays = if (task.overdueDays > 0) {
                        task.overdueDays
                    } else {
                        ((overdueMillis + oneDayMillis - 1L) / oneDayMillis).toInt().coerceAtLeast(1)
                    }
                    views.setChronometer(R.id.focus_timer_chrono, elapsedNow, null, false)
                    views.setViewVisibility(R.id.focus_timer_chrono, View.GONE)
                    views.setViewVisibility(R.id.focus_timer_text, View.VISIBLE)
                    views.setTextColor(R.id.focus_timer_text, pillTextColor)
                    views.setTextViewText(R.id.focus_timer_text, "${lateDays}D LATE")
                }
            }
            isCountdownActive && deltaMillis < twoDaysMillis -> {
                val base = elapsedNow + deltaMillis
                views.setViewVisibility(R.id.focus_timer_text, View.GONE)
                views.setViewVisibility(R.id.focus_timer_chrono, View.VISIBLE)
                views.setTextColor(R.id.focus_timer_chrono, pillTextColor)
                views.setChronometerCountDown(R.id.focus_timer_chrono, true)
                views.setChronometer(R.id.focus_timer_chrono, base, "%s", true)
            }
            !task.dueTime.isNullOrBlank() -> {
                views.setChronometer(R.id.focus_timer_chrono, elapsedNow, null, false)
                views.setViewVisibility(R.id.focus_timer_chrono, View.GONE)
                views.setViewVisibility(R.id.focus_timer_text, View.VISIBLE)
                views.setTextColor(R.id.focus_timer_text, pillTextColor)
                views.setTextViewText(R.id.focus_timer_text, task.dueTime)
            }
            else -> {
                val shortDate = formatShortDate(task.due) ?: "TODAY"
                views.setChronometer(R.id.focus_timer_chrono, elapsedNow, null, false)
                views.setViewVisibility(R.id.focus_timer_chrono, View.GONE)
                views.setViewVisibility(R.id.focus_timer_text, View.VISIBLE)
                views.setTextColor(R.id.focus_timer_text, pillTextColor)
                views.setTextViewText(R.id.focus_timer_text, if (task.isDueToday) "TODAY" else shortDate.uppercase())
            }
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

    private fun formatShortDate(due: String?): String? {
        if (due.isNullOrBlank()) return null
        val parts = due.trim().split("-")
        if (parts.size != 3) return due
        val year = parts[0].toIntOrNull() ?: return due
        val month = parts[1].toIntOrNull() ?: return due
        val day = parts[2].toIntOrNull() ?: return due
        val monthNames = arrayOf(
            "Jan", "Feb", "Mar", "Apr", "May", "Jun",
            "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"
        )
        val monthLabel = monthNames.getOrNull(month - 1) ?: return due
        val currentYear = Calendar.getInstance().get(Calendar.YEAR)
        return if (year == currentYear) "$day $monthLabel" else "$day $monthLabel $year"
    }
}
