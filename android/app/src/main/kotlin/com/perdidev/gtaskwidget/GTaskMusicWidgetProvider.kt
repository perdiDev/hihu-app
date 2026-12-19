package com.perdidev.gtaskwidget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class GTaskMusicWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            GTaskMusicListenerService.ACTION_PLAY_PAUSE,
            GTaskMusicListenerService.ACTION_NEXT,
            GTaskMusicListenerService.ACTION_PREV,
            GTaskMusicListenerService.ACTION_OPEN_PLAYER,
            -> {
                GTaskMusicListenerService.handleAction(context, intent.action!!)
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
        val hasAccess = WidgetMusicState.isNotificationAccessGranted(context)
        val music = if (hasAccess) {
            GTaskMusicListenerService.syncActiveSession(context)
        } else {
            WidgetMusicState.load(context)
        }
        val artBitmap = if (hasAccess && music.hasArtwork) {
            WidgetMusicState.loadArtworkBitmap(context)
        } else {
            null
        }
        val effectiveBase = if (hasAccess && music.hasTrack && music.dominantColor != null) {
            music.dominantColor
        } else {
            cfg.customBackgroundBaseColor()
        }
        val glassPalette = WidgetSurfaceRenderer.paletteForGlass(effectiveBase)
        val accent = cfg.accentColor()
        val themePreset = WidgetThemeMascotRenderer.resolveThemePreset(widgetData, snapshot)
        val cardBitmap = WidgetSurfaceRenderer.renderGlassCardBitmap(
            width = 480,
            height = 240,
            opacity = cfg.backgroundOpacity,
            customBase = effectiveBase,
            cornerRadiusPx = 44f,
            themePreset = themePreset,
            mascotSlot = WidgetThemeMascotRenderer.WidgetMascotSlot.MUSIC,
            accentColor = accent,
        )

        val playPauseIntent = actionIntent(context, GTaskMusicListenerService.ACTION_PLAY_PAUSE, 9101)
        val nextIntent = actionIntent(context, GTaskMusicListenerService.ACTION_NEXT, 9102)
        val prevIntent = actionIntent(context, GTaskMusicListenerService.ACTION_PREV, 9103)
        val openIntent = actionIntent(context, GTaskMusicListenerService.ACTION_OPEN_PLAYER, 9104)

        val elapsedNow = SystemClock.elapsedRealtime()
        val posMs = music.currentPositionMs()
        val isPlaying = hasAccess && music.hasTrack && music.isPlaying
        // Play/pause button always uses a solid white circle background.
        val playIconTint = Color.parseColor("#0F172A")

        for (appWidgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.gtask_music_widget)
            views.setImageViewBitmap(R.id.music_bg, cardBitmap)

            if (artBitmap != null) {
                views.setViewVisibility(R.id.music_art, View.VISIBLE)
                views.setViewVisibility(R.id.music_art_fallback, View.GONE)
                views.setImageViewBitmap(R.id.music_art, artBitmap)
            } else {
                views.setViewVisibility(R.id.music_art, View.GONE)
                views.setViewVisibility(R.id.music_art_fallback, View.VISIBLE)
                views.setInt(R.id.music_art_fallback, "setColorFilter", glassPalette.secondaryText)
            }

            val titleText = when {
                !hasAccess -> "Connect music"
                !music.hasTrack -> "Nothing playing"
                else -> music.title
            }
            val artistText = when {
                !hasAccess -> "Tap to allow notification access"
                !music.hasTrack -> "Start Spotify, YT Music, or any player"
                music.artist.isNotBlank() -> music.artist
                music.album.isNotBlank() -> music.album
                else -> "Now Playing"
            }

            views.setTextViewText(R.id.music_title, titleText)
            views.setTextColor(R.id.music_title, glassPalette.primaryText)
            views.setTextViewText(R.id.music_artist, artistText)
            views.setTextColor(R.id.music_artist, glassPalette.secondaryText)

            // Equalizer animation (active while playing)
            views.setViewVisibility(R.id.music_eq_anim, if (isPlaying) View.VISIBLE else View.GONE)
            views.setViewVisibility(R.id.music_eq_idle, if (isPlaying) View.GONE else View.VISIBLE)
            views.setInt(R.id.music_eq_f1, "setColorFilter", accent)
            views.setInt(R.id.music_eq_f2, "setColorFilter", accent)
            views.setInt(R.id.music_eq_f3, "setColorFilter", accent)
            views.setInt(R.id.music_eq_f4, "setColorFilter", accent)
            views.setInt(R.id.music_eq_idle, "setColorFilter", glassPalette.mutedText)

            // Progress & elapsed timer
            views.setProgressBar(
                R.id.music_progress,
                100,
                if (hasAccess && music.hasTrack) music.progressPercent() else 0,
                false,
            )
            views.setTextColor(R.id.music_chrono, glassPalette.mutedText)
            if (hasAccess && music.hasTrack) {
                val base = elapsedNow - posMs
                views.setChronometer(R.id.music_chrono, base, "%s", isPlaying)
                views.setViewVisibility(R.id.music_chrono, View.VISIBLE)
            } else {
                views.setChronometer(R.id.music_chrono, elapsedNow, null, false)
                views.setViewVisibility(R.id.music_chrono, View.INVISIBLE)
            }

            // Playback controls
            views.setImageViewResource(
                R.id.music_btn_play_pause,
                if (isPlaying) R.drawable.ic_widget_pause else R.drawable.ic_widget_play,
            )
            views.setInt(R.id.music_btn_play_pause, "setColorFilter", playIconTint)
            views.setInt(R.id.music_btn_prev, "setColorFilter", glassPalette.primaryText)
            views.setInt(R.id.music_btn_next, "setColorFilter", glassPalette.primaryText)

            views.setOnClickPendingIntent(R.id.music_root, openIntent)
            views.setOnClickPendingIntent(R.id.music_btn_play_pause, playPauseIntent)
            views.setOnClickPendingIntent(R.id.music_btn_prev, prevIntent)
            views.setOnClickPendingIntent(R.id.music_btn_next, nextIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    private fun actionIntent(context: Context, action: String, requestCode: Int): PendingIntent {
        val intent = Intent(context, GTaskMusicWidgetProvider::class.java).apply {
            this.action = action
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
