package com.perdidev.hihuu

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import org.json.JSONObject

data class WidgetNoteItem(
    val id: String,
    val title: String,
    val preview: String,
    val isPinned: Boolean,
    val checklistDone: Int,
    val checklistTotal: Int,
    val updatedLabel: String,
)

data class NotesWidgetSnapshot(
    val isSignedIn: Boolean = true,
    val isLocked: Boolean = false,
    val totalCount: Int = 0,
    val notes: List<WidgetNoteItem> = emptyList(),
) {
    companion object {
        const val PAYLOAD_KEY = "hihuu_notes_widget_payload"

        fun fromJson(raw: String?): NotesWidgetSnapshot {
            if (raw.isNullOrBlank()) return NotesWidgetSnapshot()
            return try {
                val root = JSONObject(raw)
                val itemsArray = root.optJSONArray("notes") ?: JSONArray()
                val items = mutableListOf<WidgetNoteItem>()
                for (i in 0 until itemsArray.length()) {
                    val obj = itemsArray.optJSONObject(i) ?: continue
                    items.add(
                        WidgetNoteItem(
                            id = obj.optString("id"),
                            title = obj.optString("title", "Untitled note"),
                            preview = obj.optString("preview", ""),
                            isPinned = obj.optBoolean("isPinned", false),
                            checklistDone = obj.optInt("checklistDone", 0),
                            checklistTotal = obj.optInt("checklistTotal", 0),
                            updatedLabel = obj.optString("updatedLabel", ""),
                        ),
                    )
                }
                NotesWidgetSnapshot(
                    isSignedIn = root.optBoolean("isSignedIn", true),
                    isLocked = root.optBoolean("isLocked", false),
                    totalCount = root.optInt("totalCount", items.size),
                    notes = items,
                )
            } catch (_: Exception) {
                NotesWidgetSnapshot()
            }
        }
    }
}

class GTaskNotesWidgetProvider : HomeWidgetProvider() {

    private data class NoteSlotIds(
        val row: Int,
        val pin: Int,
        val title: Int,
        val meta: Int,
        val preview: Int,
    )

    companion object {
        private val NOTE_SLOTS = listOf(
            NoteSlotIds(
                row = R.id.note_row_0,
                pin = R.id.note_pin_0,
                title = R.id.note_title_0,
                meta = R.id.note_meta_0,
                preview = R.id.note_preview_0,
            ),
            NoteSlotIds(
                row = R.id.note_row_1,
                pin = R.id.note_pin_1,
                title = R.id.note_title_1,
                meta = R.id.note_meta_1,
                preview = R.id.note_preview_1,
            ),
            NoteSlotIds(
                row = R.id.note_row_2,
                pin = R.id.note_pin_2,
                title = R.id.note_title_2,
                meta = R.id.note_meta_2,
                preview = R.id.note_preview_2,
            ),
        )
        private val DIVIDERS = listOf(
            R.id.note_divider_0,
            R.id.note_divider_1,
        )
    }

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

        val notesSnapshot = NotesWidgetSnapshot.fromJson(
            widgetData.getString(NotesWidgetSnapshot.PAYLOAD_KEY, null),
        )

        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, taskSnapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 420,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = customBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.NOTES,
            accentColor = accentColor,
        )

        val dividerColor = if (glassPalette.useLightText) {
            Color.argb(30, 255, 255, 255)
        } else {
            Color.argb(26, 20, 20, 22)
        }

        val openNotesIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://notes"),
        )
        val newNoteIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("hihuu://new-note"),
        )

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_notes_widget)
            views.setImageViewBitmap(R.id.notes_bg, cardBitmap)

            views.setTextColor(R.id.notes_title, glassPalette.primaryText)
            views.setTextColor(R.id.notes_count, glassPalette.mutedText)
            views.setInt(R.id.notes_btn_add, "setColorFilter", accentColor)

            views.setOnClickPendingIntent(R.id.notes_header, openNotesIntent)
            views.setOnClickPendingIntent(R.id.notes_btn_add, newNoteIntent)

            if (notesSnapshot.totalCount > 0 &&
                notesSnapshot.isSignedIn &&
                !notesSnapshot.isLocked
            ) {
                views.setTextViewText(R.id.notes_count, "${notesSnapshot.totalCount}")
            } else {
                views.setTextViewText(R.id.notes_count, "")
            }

            if (!notesSnapshot.isSignedIn) {
                views.setViewVisibility(R.id.notes_list_container, View.GONE)
                views.setViewVisibility(R.id.notes_empty_container, View.VISIBLE)
                views.setTextViewText(R.id.notes_empty_title, "Sign in required")
                views.setTextColor(R.id.notes_empty_title, glassPalette.primaryText)
                views.setTextViewText(R.id.notes_empty_subtitle, "Tap to open hihuu")
                views.setTextColor(R.id.notes_empty_subtitle, glassPalette.mutedText)
                views.setOnClickPendingIntent(R.id.notes_empty_container, openNotesIntent)
            } else if (notesSnapshot.isLocked) {
                views.setViewVisibility(R.id.notes_list_container, View.GONE)
                views.setViewVisibility(R.id.notes_empty_container, View.VISIBLE)
                views.setTextViewText(R.id.notes_empty_title, "Notes locked")
                views.setTextColor(R.id.notes_empty_title, glassPalette.primaryText)
                views.setTextViewText(R.id.notes_empty_subtitle, "Tap to unlock with PIN")
                views.setTextColor(R.id.notes_empty_subtitle, glassPalette.mutedText)
                views.setOnClickPendingIntent(R.id.notes_empty_container, openNotesIntent)
            } else if (notesSnapshot.notes.isEmpty()) {
                views.setViewVisibility(R.id.notes_list_container, View.GONE)
                views.setViewVisibility(R.id.notes_empty_container, View.VISIBLE)
                views.setTextViewText(R.id.notes_empty_title, "No notes yet")
                views.setTextColor(R.id.notes_empty_title, glassPalette.primaryText)
                views.setTextViewText(R.id.notes_empty_subtitle, "Tap + to capture a quick note")
                views.setTextColor(R.id.notes_empty_subtitle, glassPalette.mutedText)
                views.setOnClickPendingIntent(R.id.notes_empty_container, newNoteIntent)
            } else {
                views.setViewVisibility(R.id.notes_empty_container, View.GONE)
                views.setViewVisibility(R.id.notes_list_container, View.VISIBLE)

                val visibleNotes = notesSnapshot.notes.take(NOTE_SLOTS.size)
                for (i in NOTE_SLOTS.indices) {
                    val slot = NOTE_SLOTS[i]
                    if (i < visibleNotes.size) {
                        val item = visibleNotes[i]
                        views.setViewVisibility(slot.row, View.VISIBLE)
                        views.setTextViewText(slot.title, item.title)
                        views.setTextColor(slot.title, glassPalette.primaryText)

                        if (item.isPinned) {
                            views.setViewVisibility(slot.pin, View.VISIBLE)
                            views.setInt(slot.pin, "setColorFilter", accentColor)
                        } else {
                            views.setViewVisibility(slot.pin, View.GONE)
                        }

                        val meta = buildString {
                            if (item.checklistTotal > 0) {
                                append("${item.checklistDone}/${item.checklistTotal}")
                            }
                            if (item.updatedLabel.isNotBlank()) {
                                if (isNotEmpty()) append(" · ")
                                append(item.updatedLabel)
                            }
                        }
                        views.setTextViewText(slot.meta, meta)
                        views.setTextColor(slot.meta, glassPalette.mutedText)

                        if (item.preview.isNotBlank()) {
                            views.setViewVisibility(slot.preview, View.VISIBLE)
                            views.setTextViewText(slot.preview, item.preview)
                            views.setTextColor(slot.preview, glassPalette.secondaryText)
                        } else {
                            views.setViewVisibility(slot.preview, View.GONE)
                        }

                        val noteIntent = HomeWidgetLaunchIntent.getActivity(
                            context,
                            MainActivity::class.java,
                            Uri.parse("hihuu://note?noteId=${Uri.encode(item.id)}"),
                        )
                        views.setOnClickPendingIntent(slot.row, noteIntent)
                    } else {
                        views.setViewVisibility(slot.row, View.GONE)
                    }
                }

                for (d in DIVIDERS.indices) {
                    val show = d < visibleNotes.size - 1
                    views.setViewVisibility(DIVIDERS[d], if (show) View.VISIBLE else View.GONE)
                    if (show) {
                        views.setInt(DIVIDERS[d], "setBackgroundColor", dividerColor)
                    }
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
