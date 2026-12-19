package com.perdidev.gtaskwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Shader
import android.net.Uri
import android.util.TypedValue
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import kotlin.math.roundToInt

/**
 * Interactive frosted-glass Calendar widget with live home-screen toggle
 * between a curved Weekly arc strip and a full Monthly grid.
 */
class GTaskCalendarWidgetProvider : HomeWidgetProvider() {

    companion object {
        const val ACTION_SET_MODE = "com.perdidev.gtaskwidget.ACTION_CALENDAR_SET_MODE"
        const val ACTION_SELECT_DAY = "com.perdidev.gtaskwidget.ACTION_CALENDAR_SELECT_DAY"

        private const val EXTRA_WIDGET_ID = "appWidgetId"
        private const val EXTRA_MODE = "mode"
        private const val EXTRA_DATE_ISO = "dateIso"

        private const val MODE_WEEKLY = "weekly"
        private const val MODE_MONTHLY = "monthly"

        private fun modeKey(appWidgetId: Int) = "cal_widget_mode_$appWidgetId"
        private fun selectedDateKey(appWidgetId: Int) = "cal_widget_selected_$appWidgetId"

        private val WEEKLY_COL_IDS = intArrayOf(
            R.id.cal_w_col_0, R.id.cal_w_col_1, R.id.cal_w_col_2,
            R.id.cal_w_col_3, R.id.cal_w_col_4, R.id.cal_w_col_5,
            R.id.cal_w_col_6,
        )
        private val WEEKLY_DAY_IDS = intArrayOf(
            R.id.cal_w_day_0, R.id.cal_w_day_1, R.id.cal_w_day_2,
            R.id.cal_w_day_3, R.id.cal_w_day_4, R.id.cal_w_day_5,
            R.id.cal_w_day_6,
        )
        private val WEEKLY_NUM_WRAP_IDS = intArrayOf(
            R.id.cal_w_num_wrap_0, R.id.cal_w_num_wrap_1, R.id.cal_w_num_wrap_2,
            R.id.cal_w_num_wrap_3, R.id.cal_w_num_wrap_4, R.id.cal_w_num_wrap_5,
            R.id.cal_w_num_wrap_6,
        )
        private val WEEKLY_NUM_IDS = intArrayOf(
            R.id.cal_w_num_0, R.id.cal_w_num_1, R.id.cal_w_num_2,
            R.id.cal_w_num_3, R.id.cal_w_num_4, R.id.cal_w_num_5,
            R.id.cal_w_num_6,
        )
        private val WEEKLY_DOT_IDS = intArrayOf(
            R.id.cal_w_dot_0, R.id.cal_w_dot_1, R.id.cal_w_dot_2,
            R.id.cal_w_dot_3, R.id.cal_w_dot_4, R.id.cal_w_dot_5,
            R.id.cal_w_dot_6,
        )

        private val MONTHLY_ROW_IDS = intArrayOf(
            R.id.cal_m_row_0, R.id.cal_m_row_1, R.id.cal_m_row_2,
            R.id.cal_m_row_3, R.id.cal_m_row_4, R.id.cal_m_row_5,
        )
        private val MONTHLY_CELL_IDS = intArrayOf(
            R.id.cal_m_cell_0, R.id.cal_m_cell_1, R.id.cal_m_cell_2,
            R.id.cal_m_cell_3, R.id.cal_m_cell_4, R.id.cal_m_cell_5, R.id.cal_m_cell_6,
            R.id.cal_m_cell_7, R.id.cal_m_cell_8, R.id.cal_m_cell_9,
            R.id.cal_m_cell_10, R.id.cal_m_cell_11, R.id.cal_m_cell_12, R.id.cal_m_cell_13,
            R.id.cal_m_cell_14, R.id.cal_m_cell_15, R.id.cal_m_cell_16,
            R.id.cal_m_cell_17, R.id.cal_m_cell_18, R.id.cal_m_cell_19, R.id.cal_m_cell_20,
            R.id.cal_m_cell_21, R.id.cal_m_cell_22, R.id.cal_m_cell_23,
            R.id.cal_m_cell_24, R.id.cal_m_cell_25, R.id.cal_m_cell_26, R.id.cal_m_cell_27,
            R.id.cal_m_cell_28, R.id.cal_m_cell_29, R.id.cal_m_cell_30,
            R.id.cal_m_cell_31, R.id.cal_m_cell_32, R.id.cal_m_cell_33, R.id.cal_m_cell_34,
            R.id.cal_m_cell_35, R.id.cal_m_cell_36, R.id.cal_m_cell_37,
            R.id.cal_m_cell_38, R.id.cal_m_cell_39, R.id.cal_m_cell_40, R.id.cal_m_cell_41,
        )
        private val MONTHLY_NUM_IDS = intArrayOf(
            R.id.cal_m_num_0, R.id.cal_m_num_1, R.id.cal_m_num_2,
            R.id.cal_m_num_3, R.id.cal_m_num_4, R.id.cal_m_num_5, R.id.cal_m_num_6,
            R.id.cal_m_num_7, R.id.cal_m_num_8, R.id.cal_m_num_9,
            R.id.cal_m_num_10, R.id.cal_m_num_11, R.id.cal_m_num_12, R.id.cal_m_num_13,
            R.id.cal_m_num_14, R.id.cal_m_num_15, R.id.cal_m_num_16,
            R.id.cal_m_num_17, R.id.cal_m_num_18, R.id.cal_m_num_19, R.id.cal_m_num_20,
            R.id.cal_m_num_21, R.id.cal_m_num_22, R.id.cal_m_num_23,
            R.id.cal_m_num_24, R.id.cal_m_num_25, R.id.cal_m_num_26, R.id.cal_m_num_27,
            R.id.cal_m_num_28, R.id.cal_m_num_29, R.id.cal_m_num_30,
            R.id.cal_m_num_31, R.id.cal_m_num_32, R.id.cal_m_num_33, R.id.cal_m_num_34,
            R.id.cal_m_num_35, R.id.cal_m_num_36, R.id.cal_m_num_37,
            R.id.cal_m_num_38, R.id.cal_m_num_39, R.id.cal_m_num_40, R.id.cal_m_num_41,
        )

        // Parabolic arc offsets (in dp) so the 7 days follow the curved ribbon
        private val ARC_TOP_PADDING_DP = intArrayOf(22, 11, 3, 0, 3, 11, 22)
        private val ARC_ALPHAS = floatArrayOf(0.58f, 0.84f, 0.96f, 1.0f, 0.96f, 0.84f, 0.58f)
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_SET_MODE -> {
                val appWidgetId = intent.getIntExtra(EXTRA_WIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
                val nextMode = intent.getStringExtra(EXTRA_MODE) ?: MODE_WEEKLY
                if (appWidgetId != AppWidgetManager.INVALID_APPWIDGET_ID) {
                    val prefs = HomeWidgetPlugin.getData(context)
                    prefs.edit().putString(modeKey(appWidgetId), nextMode).apply()
                    val manager = AppWidgetManager.getInstance(context)
                    onUpdate(context, manager, intArrayOf(appWidgetId), prefs)
                }
                return
            }
            ACTION_SELECT_DAY -> {
                val appWidgetId = intent.getIntExtra(EXTRA_WIDGET_ID, AppWidgetManager.INVALID_APPWIDGET_ID)
                val dateIso = intent.getStringExtra(EXTRA_DATE_ISO)
                if (appWidgetId != AppWidgetManager.INVALID_APPWIDGET_ID && !dateIso.isNullOrBlank()) {
                    val prefs = HomeWidgetPlugin.getData(context)
                    prefs.edit().putString(selectedDateKey(appWidgetId), dateIso).apply()
                    val manager = AppWidgetManager.getInstance(context)
                    onUpdate(context, manager, intArrayOf(appWidgetId), prefs)
                }
                return
            }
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
        val taskDueDates = snapshot.tasks
            .filter { !it.isCompleted && !it.due.isNullOrBlank() }
            .mapNotNull { it.due?.trim() }
            .toSet()

        val density = context.resources.displayMetrics.density
        val isoFormat = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val monthFormat = SimpleDateFormat("MMMM", Locale.getDefault())
        val shortDayFormat = SimpleDateFormat("EEE", Locale.getDefault())

        val cardBitmap = renderGlassCardBitmap(
            width = 480,
            height = 410,
            opacity = cfg.backgroundOpacity,
            customBase = cfg.customBackgroundBaseColor(),
        )
        val arcBitmap = renderWeeklyArcBandBitmap(width = 480, height = 148)

        val todayIso = isoFormat.format(Calendar.getInstance().time)
        val settingsIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://settings"),
        )
        val noteIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("gtaskwidget://quick-add"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_calendar_widget)
            val mode = widgetData.getString(modeKey(appWidgetId), MODE_WEEKLY) ?: MODE_WEEKLY
            val isWeekly = mode != MODE_MONTHLY

            val savedSelectedIso = widgetData.getString(selectedDateKey(appWidgetId), null)
            val selectedCal = parseIsoDate(savedSelectedIso) ?: Calendar.getInstance()
            val selectedIso = isoFormat.format(selectedCal.time)

            // Frosted slate-blue glass surface
            views.setImageViewBitmap(R.id.cal_bg_image, cardBitmap)

            // Top segmented toggle styling
            if (isWeekly) {
                views.setInt(R.id.cal_tab_weekly, "setBackgroundResource", R.drawable.cal_toggle_active_pill)
                views.setTextColor(R.id.cal_tab_weekly, Color.parseColor("#111827"))
                views.setInt(R.id.cal_tab_monthly, "setBackgroundResource", 0)
                views.setTextColor(R.id.cal_tab_monthly, Color.parseColor("#DCE4F0"))
            } else {
                views.setInt(R.id.cal_tab_weekly, "setBackgroundResource", 0)
                views.setTextColor(R.id.cal_tab_weekly, Color.parseColor("#DCE4F0"))
                views.setInt(R.id.cal_tab_monthly, "setBackgroundResource", R.drawable.cal_toggle_active_pill)
                views.setTextColor(R.id.cal_tab_monthly, Color.parseColor("#111827"))
            }

            views.setOnClickPendingIntent(
                R.id.cal_tab_weekly,
                createModePendingIntent(context, appWidgetId, MODE_WEEKLY, 100),
            )
            views.setOnClickPendingIntent(
                R.id.cal_tab_monthly,
                createModePendingIntent(context, appWidgetId, MODE_MONTHLY, 200),
            )
            views.setOnClickPendingIntent(R.id.cal_btn_settings, settingsIntent)

            // Hero Month + Day header
            views.setTextViewText(R.id.cal_month_title, monthFormat.format(selectedCal.time))
            views.setTextViewText(R.id.cal_day_big, selectedCal.get(Calendar.DAY_OF_MONTH).toString())

            val openCalendarIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("gtaskwidget://calendar?date=$selectedIso"),
            )
            views.setOnClickPendingIntent(R.id.cal_header_row, openCalendarIntent)

            // Bottom action buttons
            views.setOnClickPendingIntent(R.id.cal_btn_note, noteIntent)
            val newEventIntent = HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("gtaskwidget://new-event?date=$selectedIso"),
            )
            views.setOnClickPendingIntent(R.id.cal_btn_new_event, newEventIntent)

            if (isWeekly) {
                views.setViewVisibility(R.id.cal_weekly_container, View.VISIBLE)
                views.setViewVisibility(R.id.cal_monthly_container, View.GONE)
                views.setImageViewBitmap(R.id.cal_weekly_arc_bg, arcBitmap)

                bindWeeklyArc(
                    context = context,
                    views = views,
                    appWidgetId = appWidgetId,
                    centerCal = selectedCal,
                    todayIso = todayIso,
                    taskDueDates = taskDueDates,
                    isoFormat = isoFormat,
                    shortDayFormat = shortDayFormat,
                    density = density,
                )
            } else {
                views.setViewVisibility(R.id.cal_weekly_container, View.GONE)
                views.setViewVisibility(R.id.cal_monthly_container, View.VISIBLE)

                bindMonthlyGrid(
                    context = context,
                    views = views,
                    appWidgetId = appWidgetId,
                    selectedCal = selectedCal,
                    selectedIso = selectedIso,
                    todayIso = todayIso,
                    isoFormat = isoFormat,
                )
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun bindWeeklyArc(
        context: Context,
        views: RemoteViews,
        appWidgetId: Int,
        centerCal: Calendar,
        todayIso: String,
        taskDueDates: Set<String>,
        isoFormat: SimpleDateFormat,
        shortDayFormat: SimpleDateFormat,
        density: Float,
    ) {
        val cursor = centerCal.clone() as Calendar
        cursor.add(Calendar.DAY_OF_MONTH, -3)

        for (i in 0 until 7) {
            val dateIso = isoFormat.format(cursor.time)
            val dayName = shortDayFormat.format(cursor.time)
            val dayNum = cursor.get(Calendar.DAY_OF_MONTH).toString()
            val isCenter = i == 3
            val isToday = dateIso == todayIso
            val hasTasks = taskDueDates.contains(dateIso)

            val padTopPx = (ARC_TOP_PADDING_DP[i] * density).roundToInt()
            views.setViewPadding(WEEKLY_COL_IDS[i], 0, padTopPx, 0, 0)

            views.setTextViewText(WEEKLY_DAY_IDS[i], dayName)
            views.setTextViewText(WEEKLY_NUM_IDS[i], dayNum)

            val alpha = ARC_ALPHAS[i]
            views.setFloat(WEEKLY_DAY_IDS[i], "setAlpha", alpha)
            views.setFloat(WEEKLY_NUM_IDS[i], "setAlpha", alpha)

            if (isCenter) {
                views.setInt(WEEKLY_NUM_WRAP_IDS[i], "setBackgroundResource", R.drawable.cal_selected_day_circle)
                views.setTextColor(WEEKLY_DAY_IDS[i], Color.WHITE)
                views.setTextColor(WEEKLY_NUM_IDS[i], Color.WHITE)
                views.setTextViewTextSize(WEEKLY_NUM_IDS[i], TypedValue.COMPLEX_UNIT_SP, 15f)
            } else {
                views.setInt(WEEKLY_NUM_WRAP_IDS[i], "setBackgroundResource", 0)
                views.setTextColor(
                    WEEKLY_DAY_IDS[i],
                    if (isToday) Color.WHITE else Color.parseColor("#E0E7F2"),
                )
                views.setTextColor(
                    WEEKLY_NUM_IDS[i],
                    if (isToday) Color.WHITE else Color.parseColor("#ECF1F8"),
                )
                views.setTextViewTextSize(WEEKLY_NUM_IDS[i], TypedValue.COMPLEX_UNIT_SP, 14f)
            }

            views.setViewVisibility(WEEKLY_DOT_IDS[i], if (hasTasks) View.VISIBLE else View.INVISIBLE)

            views.setOnClickPendingIntent(
                WEEKLY_COL_IDS[i],
                createSelectDayPendingIntent(context, appWidgetId, dateIso, 1000 + i),
            )

            cursor.add(Calendar.DAY_OF_MONTH, 1)
        }
    }

    private fun bindMonthlyGrid(
        context: Context,
        views: RemoteViews,
        appWidgetId: Int,
        selectedCal: Calendar,
        selectedIso: String,
        todayIso: String,
        isoFormat: SimpleDateFormat,
    ) {
        val monthStart = (selectedCal.clone() as Calendar).apply {
            set(Calendar.DAY_OF_MONTH, 1)
        }
        val targetMonth = monthStart.get(Calendar.MONTH)
        val firstDayOfWeek = monthStart.get(Calendar.DAY_OF_WEEK) // Sun=1..Sat=7
        // Convert to Monday-first offset: Mon=0..Sun=6
        val mondayOffset = (firstDayOfWeek + 5) % 7

        val cursor = (monthStart.clone() as Calendar).apply {
            add(Calendar.DAY_OF_MONTH, -mondayOffset)
        }

        val totalDaysInMonth = monthStart.getActualMaximum(Calendar.DAY_OF_MONTH)
        val neededRows = ((mondayOffset + totalDaysInMonth + 6) / 7).coerceIn(4, 6)

        for (r in 0 until 6) {
            views.setViewVisibility(MONTHLY_ROW_IDS[r], if (r < neededRows) View.VISIBLE else View.GONE)
            for (c in 0 until 7) {
                val idx = r * 7 + c
                val cellDateIso = isoFormat.format(cursor.time)
                val inMonth = cursor.get(Calendar.MONTH) == targetMonth
                val isSelected = cellDateIso == selectedIso
                val isToday = cellDateIso == todayIso

                views.setTextViewText(MONTHLY_NUM_IDS[idx], cursor.get(Calendar.DAY_OF_MONTH).toString())

                when {
                    isSelected -> {
                        views.setInt(MONTHLY_NUM_IDS[idx], "setBackgroundResource", R.drawable.cal_selected_day_circle)
                        views.setTextColor(MONTHLY_NUM_IDS[idx], Color.WHITE)
                        views.setFloat(MONTHLY_NUM_IDS[idx], "setAlpha", 1.0f)
                    }
                    isToday -> {
                        views.setInt(MONTHLY_NUM_IDS[idx], "setBackgroundResource", R.drawable.cal_event_btn_pill)
                        views.setTextColor(MONTHLY_NUM_IDS[idx], Color.WHITE)
                        views.setFloat(MONTHLY_NUM_IDS[idx], "setAlpha", 1.0f)
                    }
                    inMonth -> {
                        views.setInt(MONTHLY_NUM_IDS[idx], "setBackgroundResource", 0)
                        views.setTextColor(MONTHLY_NUM_IDS[idx], Color.parseColor("#F1F4F8"))
                        views.setFloat(MONTHLY_NUM_IDS[idx], "setAlpha", 0.92f)
                    }
                    else -> {
                        views.setInt(MONTHLY_NUM_IDS[idx], "setBackgroundResource", 0)
                        views.setTextColor(MONTHLY_NUM_IDS[idx], Color.parseColor("#C7D4E8"))
                        views.setFloat(MONTHLY_NUM_IDS[idx], "setAlpha", 0.40f)
                    }
                }

                views.setOnClickPendingIntent(
                    MONTHLY_CELL_IDS[idx],
                    createSelectDayPendingIntent(context, appWidgetId, cellDateIso, 2000 + idx),
                )

                cursor.add(Calendar.DAY_OF_MONTH, 1)
            }
        }
    }

    private fun createModePendingIntent(
        context: Context,
        appWidgetId: Int,
        mode: String,
        requestOffset: Int,
    ): PendingIntent {
        val intent = Intent(context, GTaskCalendarWidgetProvider::class.java).apply {
            action = ACTION_SET_MODE
            putExtra(EXTRA_WIDGET_ID, appWidgetId)
            putExtra(EXTRA_MODE, mode)
        }
        return PendingIntent.getBroadcast(
            context,
            appWidgetId * 10000 + requestOffset,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun createSelectDayPendingIntent(
        context: Context,
        appWidgetId: Int,
        dateIso: String,
        requestOffset: Int,
    ): PendingIntent {
        val intent = Intent(context, GTaskCalendarWidgetProvider::class.java).apply {
            action = ACTION_SELECT_DAY
            putExtra(EXTRA_WIDGET_ID, appWidgetId)
            putExtra(EXTRA_DATE_ISO, dateIso)
        }
        return PendingIntent.getBroadcast(
            context,
            appWidgetId * 10000 + requestOffset,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun parseIsoDate(iso: String?): Calendar? {
        if (iso.isNullOrBlank()) return null
        val parts = iso.trim().split("-")
        if (parts.size != 3) return null
        val y = parts[0].toIntOrNull() ?: return null
        val m = parts[1].toIntOrNull() ?: return null
        val d = parts[2].toIntOrNull() ?: return null
        return Calendar.getInstance().apply {
            set(Calendar.YEAR, y)
            set(Calendar.MONTH, m - 1)
            set(Calendar.DAY_OF_MONTH, d)
            set(Calendar.HOUR_OF_DAY, 12)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }
    }

    private fun renderGlassCardBitmap(
        width: Int,
        height: Int,
        opacity: Double,
        customBase: Int?,
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val alpha = (opacity.coerceIn(0.45, 1.0) * 242.0).roundToInt()

        val topColor = if (customBase != null) {
            blendColor(customBase, Color.parseColor("#8D95A2"), 0.55f, alpha)
        } else {
            Color.argb(alpha, 148, 155, 165)
        }
        val midColor = if (customBase != null) {
            blendColor(customBase, Color.parseColor("#7689A6"), 0.45f, alpha)
        } else {
            Color.argb(alpha, 121, 138, 163)
        }
        val bottomColor = if (customBase != null) {
            blendColor(customBase, Color.parseColor("#8CA3C0"), 0.40f, alpha)
        } else {
            Color.argb(alpha, 145, 166, 194)
        }

        val rect = RectF(1f, 1f, width - 1f, height - 1f)
        val radius = 44f

        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, width * 0.25f, height.toFloat(),
                intArrayOf(topColor, midColor, bottomColor),
                floatArrayOf(0f, 0.56f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, bgPaint)

        // Subtle soft glass rim highlight
        val rimPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 2f
            shader = LinearGradient(
                0f, 0f, width.toFloat(), height.toFloat(),
                intArrayOf(
                    Color.argb(72, 255, 255, 255),
                    Color.argb(26, 255, 255, 255),
                    Color.argb(50, 255, 255, 255),
                ),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, rimPaint)
        return bitmap
    }

    private fun renderWeeklyArcBandBitmap(width: Int, height: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val bandPath = Path().apply {
            moveTo(-20f, height * 0.62f)
            quadTo(width * 0.5f, height * 0.04f, width + 20f, height * 0.62f)
            lineTo(width + 20f, height * 0.98f)
            quadTo(width * 0.5f, height * 0.42f, -20f, height * 0.98f)
            close()
        }

        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, width.toFloat(), 0f,
                intArrayOf(
                    Color.argb(0, 255, 255, 255),
                    Color.argb(34, 255, 255, 255),
                    Color.argb(46, 255, 255, 255),
                    Color.argb(34, 255, 255, 255),
                    Color.argb(0, 255, 255, 255),
                ),
                floatArrayOf(0f, 0.22f, 0.5f, 0.78f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawPath(bandPath, fillPaint)

        // Subtle curved top and bottom hairline edges
        val topEdge = Path().apply {
            moveTo(-10f, height * 0.62f)
            quadTo(width * 0.5f, height * 0.04f, width + 10f, height * 0.62f)
        }
        val bottomEdge = Path().apply {
            moveTo(-10f, height * 0.98f)
            quadTo(width * 0.5f, height * 0.42f, width + 10f, height * 0.98f)
        }
        val edgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 1.5f
            shader = LinearGradient(
                0f, 0f, width.toFloat(), 0f,
                intArrayOf(
                    Color.argb(0, 255, 255, 255),
                    Color.argb(44, 255, 255, 255),
                    Color.argb(60, 255, 255, 255),
                    Color.argb(44, 255, 255, 255),
                    Color.argb(0, 255, 255, 255),
                ),
                floatArrayOf(0f, 0.22f, 0.5f, 0.78f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawPath(topEdge, edgePaint)
        canvas.drawPath(bottomEdge, edgePaint)

        return bitmap
    }

    private fun blendColor(a: Int, b: Int, ratioB: Float, alpha: Int): Int {
        val ratioA = 1f - ratioB
        val r = (Color.red(a) * ratioA + Color.red(b) * ratioB).roundToInt().coerceIn(0, 255)
        val g = (Color.green(a) * ratioA + Color.green(b) * ratioB).roundToInt().coerceIn(0, 255)
        val bl = (Color.blue(a) * ratioA + Color.blue(b) * ratioB).roundToInt().coerceIn(0, 255)
        return Color.argb(alpha, r, g, bl)
    }
}
