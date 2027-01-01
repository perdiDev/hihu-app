package com.perdidev.hihuu

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.res.Configuration
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.WindowInsets
import android.view.WindowManager
import android.view.inputmethod.EditorInfo
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

/**
 * Lightweight translucent floating bottom-sheet Activity launched from home
 * screen widgets so users can add a task directly over the launcher without
 * opening the full Flutter app UI (matching Google Tasks / Todoist behavior).
 */
class QuickAddActivity : Activity() {

    private var listId: String = ""
    private var listTitle: String = "Tasks"
    private var isHighPriority: Boolean = false
    private var dueChoice: DueChoice = DueChoice.NONE
    private var accentColor: Int = Color.parseColor("#2563EB")

    private lateinit var titleInput: EditText
    private lateinit var saveButton: TextView
    private lateinit var priorityChip: TextView
    private lateinit var dueTodayChip: TextView
    private lateinit var dueTomorrowChip: TextView

    private var isDark: Boolean = false
    private var chipBgColor: Int = Color.parseColor("#F1F5F9")
    private var chipTextColor: Int = Color.parseColor("#334155")
    private var highPriorityColor: Int = Color.parseColor("#DC2626")

    private enum class DueChoice { NONE, TODAY, TOMORROW }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val widgetData = HomeWidgetPlugin.getData(this)
        val snapshot = WidgetSnapshot.fromJson(
            widgetData.getString(WidgetSnapshot.PAYLOAD_KEY, null)
        )

        if (!snapshot.isSignedIn) {
            openMainApp(buildFullEditorUri())
            finish()
            return
        }

        val uri = intent?.data
        listId = uri?.getQueryParameter("listId")?.takeIf { it.isNotBlank() }
            ?: snapshot.listId
        listTitle = snapshot.listTitle.ifBlank { "Tasks" }
        isHighPriority = uri?.getQueryParameter("priority") == "high"
        accentColor = snapshot.config.accentColor()

        val nightModeFlags = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        isDark = nightModeFlags == Configuration.UI_MODE_NIGHT_YES

        val surfaceColor = if (isDark) Color.parseColor("#18181B") else Color.parseColor("#FFFFFF")
        val primaryText = if (isDark) Color.parseColor("#FAFAFA") else Color.parseColor("#0F172A")
        val secondaryText = if (isDark) Color.parseColor("#A1A1AA") else Color.parseColor("#64748B")
        val hintText = if (isDark) Color.parseColor("#71717A") else Color.parseColor("#94A3B8")
        val borderColor = if (isDark) Color.parseColor("#27272A") else Color.parseColor("#E2E8F0")
        chipBgColor = if (isDark) Color.parseColor("#27272A") else Color.parseColor("#F1F5F9")
        chipTextColor = if (isDark) Color.parseColor("#E4E4E7") else Color.parseColor("#334155")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            window.setDecorFitsSystemWindows(false)
        }
        window.setSoftInputMode(
            WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE or
                WindowManager.LayoutParams.SOFT_INPUT_STATE_VISIBLE
        )

        // Root backdrop (tap outside card to dismiss)
        val root = FrameLayout(this).apply {
            setBackgroundColor(Color.TRANSPARENT)
            setOnClickListener { finish() }
            setOnApplyWindowInsetsListener { view, insets ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    val imeBottom = insets.getInsets(WindowInsets.Type.ime()).bottom
                    val navInsets = insets.getInsets(WindowInsets.Type.systemBars())
                    val bottom = maxOf(imeBottom, navInsets.bottom)
                    view.setPadding(navInsets.left, navInsets.top, navInsets.right, bottom)
                } else {
                    @Suppress("DEPRECATION")
                    view.setPadding(
                        insets.systemWindowInsetLeft,
                        insets.systemWindowInsetTop,
                        insets.systemWindowInsetRight,
                        insets.systemWindowInsetBottom
                    )
                }
                insets
            }
        }

        // Floating card anchored to bottom (above keyboard)
        val card = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = dp(24).toFloat()
                setColor(surfaceColor)
                setStroke(dp(1), borderColor)
            }
            elevation = dp(12).toFloat()
            setPadding(dp(18), dp(14), dp(18), dp(14))
            isClickable = true
            isFocusable = true
        }

        // Header row: list badge + expand to full editor
        val header = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val listBadge = TextView(this).apply {
            text = listTitle
            setTextColor(secondaryText)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            maxLines = 1
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
        }

        val expandBtn = TextView(this).apply {
            text = "More options"
            setTextColor(accentColor)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setPadding(dp(8), dp(4), dp(4), dp(4))
            setOnClickListener {
                openMainApp(buildFullEditorUri())
                finish()
            }
        }

        header.addView(listBadge)
        header.addView(expandBtn)
        card.addView(header)

        // Title input
        titleInput = EditText(this).apply {
            hint = "New task..."
            setTextColor(primaryText)
            setHintTextColor(hintText)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
            background = null
            inputType = InputType.TYPE_CLASS_TEXT or
                InputType.TYPE_TEXT_FLAG_CAP_SENTENCES or
                InputType.TYPE_TEXT_FLAG_AUTO_CORRECT
            imeOptions = EditorInfo.IME_ACTION_DONE
            maxLines = 3
            setPadding(0, dp(10), 0, dp(12))
            setOnEditorActionListener { _, actionId, _ ->
                if (actionId == EditorInfo.IME_ACTION_DONE) {
                    submitTask()
                    true
                } else {
                    false
                }
            }
            addTextChangedListener(object : TextWatcher {
                override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
                override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) {}
                override fun afterTextChanged(s: Editable?) {
                    updateSaveButtonState()
                }
            })
        }
        card.addView(titleInput)

        // Actions row: chips on left, Save button on right
        val actionsRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
        }

        val chipsContainer = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                0,
                LinearLayout.LayoutParams.WRAP_CONTENT,
                1f
            )
        }

        dueTodayChip = makeChip("Today") {
            dueChoice = if (dueChoice == DueChoice.TODAY) DueChoice.NONE else DueChoice.TODAY
            refreshChips()
        }
        dueTomorrowChip = makeChip("Tomorrow") {
            dueChoice = if (dueChoice == DueChoice.TOMORROW) DueChoice.NONE else DueChoice.TOMORROW
            refreshChips()
        }
        priorityChip = makeChip("! High") {
            isHighPriority = !isHighPriority
            refreshChips()
        }

        chipsContainer.addView(dueTodayChip, chipLayoutParams())
        chipsContainer.addView(dueTomorrowChip, chipLayoutParams())
        chipsContainer.addView(priorityChip, chipLayoutParams())

        saveButton = TextView(this).apply {
            text = "Save"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setPadding(dp(18), dp(9), dp(18), dp(9))
            setOnClickListener { submitTask() }
        }

        actionsRow.addView(chipsContainer)
        actionsRow.addView(saveButton)
        card.addView(actionsRow)

        val cardParams = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.MATCH_PARENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.BOTTOM
        ).apply {
            leftMargin = dp(12)
            rightMargin = dp(12)
            bottomMargin = dp(12)
        }
        root.addView(card, cardParams)
        setContentView(root)
        root.requestApplyInsets()

        refreshChips()
        updateSaveButtonState()

        titleInput.requestFocus()
        titleInput.post {
            val imm = getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
            imm?.showSoftInput(titleInput, InputMethodManager.SHOW_IMPLICIT)
        }
    }

    private fun makeChip(label: String, onClick: () -> Unit): TextView {
        return TextView(this).apply {
            text = label
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f)
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            setPadding(dp(10), dp(6), dp(10), dp(6))
            setOnClickListener { onClick() }
        }
    }

    private fun chipLayoutParams(): LinearLayout.LayoutParams {
        return LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.WRAP_CONTENT,
            LinearLayout.LayoutParams.WRAP_CONTENT
        ).apply {
            marginEnd = dp(6)
        }
    }

    private fun refreshChips() {
        styleChip(dueTodayChip, dueChoice == DueChoice.TODAY, accentColor)
        styleChip(dueTomorrowChip, dueChoice == DueChoice.TOMORROW, accentColor)
        styleChip(priorityChip, isHighPriority, highPriorityColor)
    }

    private fun styleChip(chip: TextView, selected: Boolean, activeColor: Int) {
        val bg = if (selected) activeColor else chipBgColor
        val fg = if (selected) Color.WHITE else chipTextColor
        chip.setTextColor(fg)
        chip.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(999).toFloat()
            setColor(bg)
        }
    }

    private fun updateSaveButtonState() {
        val hasText = titleInput.text?.toString()?.trim()?.isNotEmpty() == true
        saveButton.isEnabled = hasText
        saveButton.alpha = if (hasText) 1f else 0.45f
        saveButton.background = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = dp(999).toFloat()
            setColor(accentColor)
        }
    }

    private fun submitTask() {
        val title = titleInput.text?.toString()?.trim().orEmpty()
        if (title.isEmpty()) return

        val builder = Uri.Builder()
            .scheme("hihuu")
            .authority("add-task")
            .appendQueryParameter("title", title)
        if (listId.isNotBlank()) {
            builder.appendQueryParameter("listId", listId)
        }
        if (isHighPriority) {
            builder.appendQueryParameter("priority", "high")
        }
        val dueIso = resolveDueIso()
        if (dueIso != null) {
            builder.appendQueryParameter("due", dueIso)
        }

        val addUri = builder.build()
        try {
            HomeWidgetBackgroundIntent.getBroadcast(this, addUri).send()
            Toast.makeText(this, "Task added to $listTitle", Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            Toast.makeText(this, "Couldn't add task", Toast.LENGTH_SHORT).show()
        }
        finish()
    }

    private fun resolveDueIso(): String? {
        val cal = Calendar.getInstance()
        when (dueChoice) {
            DueChoice.NONE -> return null
            DueChoice.TODAY -> Unit
            DueChoice.TOMORROW -> cal.add(Calendar.DAY_OF_YEAR, 1)
        }
        return SimpleDateFormat("yyyy-MM-dd", Locale.US).format(cal.time)
    }

    private fun buildFullEditorUri(): Uri {
        val builder = Uri.Builder()
            .scheme("hihuu")
            .authority("quick-add")
        if (listId.isNotBlank()) {
            builder.appendQueryParameter("listId", listId)
        }
        if (isHighPriority) {
            builder.appendQueryParameter("priority", "high")
        }
        return builder.build()
    }

    private fun openMainApp(uri: Uri) {
        val launchIntent = Intent(Intent.ACTION_VIEW, uri, this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        startActivity(launchIntent)
    }

    override fun finish() {
        super.finish()
        @Suppress("DEPRECATION")
        overridePendingTransition(0, 0)
    }

    private fun dp(value: Int): Int {
        return TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()
    }

    companion object {
        fun pendingIntent(
            context: Context,
            uri: Uri,
            requestCode: Int,
        ): android.app.PendingIntent {
            val intent = Intent(context, QuickAddActivity::class.java).apply {
                data = uri
                addFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_EXCLUDE_FROM_RECENTS
                )
            }
            return android.app.PendingIntent.getActivity(
                context,
                requestCode,
                intent,
                android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                    android.app.PendingIntent.FLAG_IMMUTABLE
            )
        }
    }
}
