package com.perdidev.hihuu

import android.annotation.SuppressLint
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ProgressBar
import android.widget.TextView

class FocusShieldOverlay(
    private val context: Context,
    private val onEmergencyExit: () -> Unit,
) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val handler = Handler(Looper.getMainLooper())

    private var rootView: View? = null
    private var appLabelView: TextView? = null
    private var taskTitleView: TextView? = null
    private var countdownView: TextView? = null
    private var holdProgressBar: ProgressBar? = null
    private var holdButtonText: TextView? = null

    private var holdStartMs: Long = 0L
    private var isHolding: Boolean = false

    private val holdDurationMs = 3000L

    private val holdTickRunnable = object : Runnable {
        override fun run() {
            if (!isHolding) return
            val elapsed = System.currentTimeMillis() - holdStartMs
            val progress = ((elapsed.toFloat() / holdDurationMs) * 100f).toInt().coerceIn(0, 100)
            holdProgressBar?.progress = progress

            val remainingSec = ((holdDurationMs - elapsed + 999L) / 1000L).coerceAtLeast(1L)
            if (elapsed >= holdDurationMs) {
                cancelHold()
                onEmergencyExit()
                return
            }
            holdButtonText?.text = "Tahan... ${remainingSec}d"
            handler.postDelayed(this, 40L)
        }
    }

    val isShowing: Boolean
        get() = rootView != null

    fun show(blockedAppName: String, remainingSeconds: Int, taskTitle: String?) {
        if (!FocusShieldPrefs.hasOverlayPermission(context)) return

        if (rootView == null) {
            val view = buildView()
            val layoutType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
            } else {
                @Suppress("DEPRECATION")
                WindowManager.LayoutParams.TYPE_PHONE
            }

            val params = WindowManager.LayoutParams(
                WindowManager.LayoutParams.MATCH_PARENT,
                WindowManager.LayoutParams.MATCH_PARENT,
                layoutType,
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN or
                    WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL,
                PixelFormat.TRANSLUCENT,
            ).apply {
                gravity = Gravity.CENTER
            }

            try {
                windowManager.addView(view, params)
                rootView = view
            } catch (_: Exception) {
                rootView = null
                return
            }
        }

        update(blockedAppName, remainingSeconds, taskTitle)
    }

    fun update(blockedAppName: String, remainingSeconds: Int, taskTitle: String?) {
        appLabelView?.text = "Aplikasi \"$blockedAppName\" diblokir selama mode fokus."
        if (!taskTitle.isNullOrBlank()) {
            taskTitleView?.visibility = View.VISIBLE
            taskTitleView?.text = "Fokus: $taskTitle"
        } else {
            taskTitleView?.visibility = View.GONE
        }
        val safeSec = remainingSeconds.coerceAtLeast(0)
        val m = safeSec / 60
        val s = safeSec % 60
        countdownView?.text = String.format("%02d:%02d", m, s)
    }

    fun hide() {
        cancelHold()
        val view = rootView ?: return
        rootView = null
        appLabelView = null
        taskTitleView = null
        countdownView = null
        holdProgressBar = null
        holdButtonText = null
        try {
            windowManager.removeView(view)
        } catch (_: Exception) {
            // Already removed.
        }
    }

    private fun cancelHold() {
        isHolding = false
        handler.removeCallbacks(holdTickRunnable)
        holdProgressBar?.progress = 0
        holdButtonText?.text = "Tahan 3 detik untuk keluar darurat"
    }

    @SuppressLint("ClickableViewAccessibility")
    private fun buildView(): View {
        val container = FrameLayout(context).apply {
            setBackgroundColor(Color.parseColor("#F50B1120"))
            isClickable = true
            isFocusable = true
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(28), dp(24), dp(24))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#162032"))
                cornerRadius = dp(24).toFloat()
                setStroke(dp(1), Color.parseColor("#2A3A54"))
            }
        }

        val badge = TextView(context).apply {
            text = "FOCUS SHIELD"
            setTextColor(Color.parseColor("#93C5FD"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11f)
            typeface = Typeface.DEFAULT_BOLD
            letterSpacing = 0.14f
            setPadding(dp(12), dp(5), dp(12), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E3A5F"))
                cornerRadius = dp(99).toFloat()
            }
        }
        card.addView(badge, wrapLayoutParams(bottomMargin = dp(18)))

        val title = TextView(context).apply {
            text = "Mode Fokus Aktif"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
        }
        card.addView(title, wrapLayoutParams(bottomMargin = dp(8)))

        val appMsg = TextView(context).apply {
            setTextColor(Color.parseColor("#CBD5E1"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            gravity = Gravity.CENTER
            setLineSpacing(dp(3).toFloat(), 1f)
        }
        appLabelView = appMsg
        card.addView(appMsg, matchWrapParams(bottomMargin = dp(14)))

        val taskMsg = TextView(context).apply {
            setTextColor(Color.parseColor("#E2E8F0"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            maxLines = 2
            setPadding(dp(12), dp(6), dp(12), dp(6))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(10).toFloat()
            }
            visibility = View.GONE
        }
        taskTitleView = taskMsg
        card.addView(taskMsg, wrapLayoutParams(bottomMargin = dp(18)))

        val countdown = TextView(context).apply {
            text = "00:00"
            setTextColor(Color.parseColor("#60A5FA"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 44f)
            typeface = Typeface.create("sans-serif-medium", Typeface.BOLD)
            gravity = Gravity.CENTER
        }
        countdownView = countdown
        card.addView(countdown, wrapLayoutParams(bottomMargin = dp(24)))

        val returnBtn = TextView(context).apply {
            text = "Kembali ke hihuu"
            setTextColor(Color.parseColor("#0B1120"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(16), dp(14), dp(16), dp(14))
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#60A5FA"))
                cornerRadius = dp(14).toFloat()
            }
            setOnClickListener {
                openHihuuApp()
                hide()
            }
        }
        card.addView(returnBtn, matchWrapParams(bottomMargin = dp(14)))

        // Emergency Exit: Hold for 3 seconds
        val holdContainer = FrameLayout(context).apply {
            background = GradientDrawable().apply {
                setColor(Color.parseColor("#1E293B"))
                cornerRadius = dp(14).toFloat()
                setStroke(dp(1), Color.parseColor("#334155"))
            }
            clipToOutline = true
        }

        val progressBar = ProgressBar(
            context,
            null,
            android.R.attr.progressBarStyleHorizontal,
        ).apply {
            max = 100
            progress = 0
            progressDrawable = GradientDrawable().apply {
                setColor(Color.parseColor("#475569"))
            }.let { fill ->
                android.graphics.drawable.ClipDrawable(
                    fill,
                    Gravity.START,
                    android.graphics.drawable.ClipDrawable.HORIZONTAL,
                )
            }
            alpha = 0.65f
        }
        holdProgressBar = progressBar
        holdContainer.addView(
            progressBar,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.MATCH_PARENT,
            ),
        )

        val holdLabel = TextView(context).apply {
            text = "Tahan 3 detik untuk keluar darurat"
            setTextColor(Color.parseColor("#94A3B8"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12.5f)
            typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER
            setPadding(dp(14), dp(12), dp(14), dp(12))
        }
        holdButtonText = holdLabel
        holdContainer.addView(
            holdLabel,
            FrameLayout.LayoutParams(
                FrameLayout.LayoutParams.MATCH_PARENT,
                FrameLayout.LayoutParams.WRAP_CONTENT,
                Gravity.CENTER,
            ),
        )

        holdContainer.setOnTouchListener { _, event ->
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    isHolding = true
                    holdStartMs = System.currentTimeMillis()
                    handler.removeCallbacks(holdTickRunnable)
                    handler.post(holdTickRunnable)
                    true
                }

                MotionEvent.ACTION_UP,
                MotionEvent.ACTION_CANCEL -> {
                    cancelHold()
                    true
                }

                else -> false
            }
        }
        card.addView(holdContainer, matchWrapParams(bottomMargin = 0))

        val cardParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.CENTER,
        ).apply {
            leftMargin = dp(24)
            rightMargin = dp(24)
        }
        container.addView(card, cardParams)
        return container
    }

    private fun openHihuuApp() {
        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        launchIntent.addFlags(
            Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP,
        )
        try {
            context.startActivity(launchIntent)
        } catch (_: Exception) {
            // Ignore launch failures.
        }
    }

    private fun dp(value: Int): Int = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        value.toFloat(),
        context.resources.displayMetrics,
    ).toInt()

    private fun wrapLayoutParams(bottomMargin: Int) = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.WRAP_CONTENT,
        LinearLayout.LayoutParams.WRAP_CONTENT,
    ).apply {
        this.bottomMargin = bottomMargin
    }

    private fun matchWrapParams(bottomMargin: Int) = LinearLayout.LayoutParams(
        LinearLayout.LayoutParams.MATCH_PARENT,
        LinearLayout.LayoutParams.WRAP_CONTENT,
    ).apply {
        this.bottomMargin = bottomMargin
    }
}
