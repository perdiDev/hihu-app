package com.perdidev.gtaskwidget

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import es.antonborri.home_widget.HomeWidgetPlugin

class GTaskMusicListenerService : NotificationListenerService() {

    private var sessionManager: MediaSessionManager? = null
    private var activeController: MediaController? = null
    private var lastTrackKey: String = ""

    private val sessionsListener = MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
        attachToBestController(controllers.orEmpty())
    }

    private val controllerCallback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            syncFromController(activeController, forceArtwork = false)
        }

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            syncFromController(activeController, forceArtwork = false)
        }

        override fun onSessionDestroyed() {
            detachController()
            refreshBestSession()
        }
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        sessionManager = getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
        val component = ComponentName(this, GTaskMusicListenerService::class.java)
        try {
            sessionManager?.addOnActiveSessionsChangedListener(sessionsListener, component)
            refreshBestSession()
        } catch (_: SecurityException) {
            // Notification access revoked or unavailable
        }
    }

    override fun onListenerDisconnected() {
        detachController()
        try {
            sessionManager?.removeOnActiveSessionsChangedListener(sessionsListener)
        } catch (_: Exception) {
        }
        super.onListenerDisconnected()
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        // Re-check active sessions when a media notification posts
        if (activeController == null) {
            refreshBestSession()
        }
    }

    private fun refreshBestSession() {
        val manager = sessionManager ?: return
        val component = ComponentName(this, GTaskMusicListenerService::class.java)
        try {
            attachToBestController(manager.getActiveSessions(component))
        } catch (_: SecurityException) {
        }
    }

    private fun attachToBestController(controllers: List<MediaController>) {
        val chosen = controllers.firstOrNull {
            it.playbackState?.state == PlaybackState.STATE_PLAYING
        } ?: controllers.firstOrNull {
            it.metadata != null
        } ?: controllers.firstOrNull()

        if (chosen?.sessionToken == activeController?.sessionToken) {
            syncFromController(chosen, forceArtwork = false)
            return
        }

        detachController()
        activeController = chosen
        chosen?.registerCallback(controllerCallback)
        syncFromController(chosen, forceArtwork = true)
    }

    private fun detachController() {
        try {
            activeController?.unregisterCallback(controllerCallback)
        } catch (_: Exception) {
        }
        activeController = null
    }

    private fun syncFromController(controller: MediaController?, forceArtwork: Boolean) {
        if (controller == null) {
            WidgetMusicState.save(
                context = this,
                state = WidgetMusicState(),
                artworkBitmap = null,
                updateArtwork = true,
            )
            lastTrackKey = ""
            refreshMusicWidgets(this)
            return
        }

        val metadata = controller.metadata
        val pbState = controller.playbackState
        val title = metadata?.getString(MediaMetadata.METADATA_KEY_TITLE)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_TITLE)
            ?: ""
        val artist = metadata?.getString(MediaMetadata.METADATA_KEY_ARTIST)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM_ARTIST)
            ?: metadata?.getString(MediaMetadata.METADATA_KEY_DISPLAY_SUBTITLE)
            ?: ""
        val album = metadata?.getString(MediaMetadata.METADATA_KEY_ALBUM) ?: ""
        val duration = metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L
        val isPlaying = pbState?.state == PlaybackState.STATE_PLAYING
        val position = pbState?.position?.coerceAtLeast(0L) ?: 0L
        val updatedAt = System.currentTimeMillis()
        val trackKey = "${controller.packageName}|$title|$artist|$album"
        val artworkChanged = forceArtwork || trackKey != lastTrackKey
        lastTrackKey = trackKey

        val artBitmap = if (artworkChanged) {
            metadata?.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: metadata?.getBitmap(MediaMetadata.METADATA_KEY_ART)
                ?: metadata?.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
        } else {
            null
        }

        val existing = WidgetMusicState.load(this)
        val next = WidgetMusicState(
            title = title,
            artist = artist,
            album = album,
            packageName = controller.packageName ?: "",
            isPlaying = isPlaying,
            durationMs = duration.coerceAtLeast(0L),
            positionMs = position,
            positionUpdatedAt = updatedAt,
            dominantColor = existing.dominantColor,
            hasArtwork = existing.hasArtwork,
        )

        WidgetMusicState.save(
            context = this,
            state = next,
            artworkBitmap = artBitmap,
            updateArtwork = artworkChanged,
        )
        refreshMusicWidgets(this)
    }

    companion object {
        const val ACTION_PLAY_PAUSE = "com.perdidev.gtaskwidget.ACTION_MUSIC_PLAY_PAUSE"
        const val ACTION_NEXT = "com.perdidev.gtaskwidget.ACTION_MUSIC_NEXT"
        const val ACTION_PREV = "com.perdidev.gtaskwidget.ACTION_MUSIC_PREV"
        const val ACTION_OPEN_PLAYER = "com.perdidev.gtaskwidget.ACTION_MUSIC_OPEN_PLAYER"

        fun handleAction(context: Context, action: String) {
            if (!WidgetMusicState.isNotificationAccessGranted(context)) {
                openNotificationListenerSettings(context)
                return
            }

            if (action == ACTION_OPEN_PLAYER) {
                openActivePlayer(context)
                return
            }

            val manager = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
            val component = ComponentName(context, GTaskMusicListenerService::class.java)
            val controllers = try {
                manager?.getActiveSessions(component).orEmpty()
            } catch (_: SecurityException) {
                openNotificationListenerSettings(context)
                return
            }

            val controller = controllers.firstOrNull {
                it.playbackState?.state == PlaybackState.STATE_PLAYING
            } ?: controllers.firstOrNull {
                it.metadata != null
            } ?: controllers.firstOrNull()

            if (controller == null) {
                openActivePlayer(context)
                return
            }

            val controls = controller.transportControls
            val current = WidgetMusicState.load(context)
            when (action) {
                ACTION_PLAY_PAUSE -> {
                    val nowPlaying = controller.playbackState?.state == PlaybackState.STATE_PLAYING
                    if (nowPlaying) {
                        controls.pause()
                    } else {
                        controls.play()
                    }
                    // Optimistic widget feedback before session callback arrives
                    WidgetMusicState.save(
                        context = context,
                        state = current.copy(
                            isPlaying = !nowPlaying,
                            positionMs = current.currentPositionMs(),
                            positionUpdatedAt = System.currentTimeMillis(),
                        ),
                    )
                    refreshMusicWidgets(context)
                }
                ACTION_NEXT -> controls.skipToNext()
                ACTION_PREV -> controls.skipToPrevious()
            }
        }

        fun openNotificationListenerSettings(context: Context) {
            val intent = Intent("android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                context.startActivity(intent)
            } catch (_: Exception) {
            }
        }

        private fun openActivePlayer(context: Context) {
            val state = WidgetMusicState.load(context)
            val pkg = state.packageName.takeIf { it.isNotBlank() }
            val launch = pkg?.let { context.packageManager.getLaunchIntentForPackage(it) }
            if (launch != null) {
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                try {
                    context.startActivity(launch)
                    return
                } catch (_: Exception) {
                }
            }
            val openApp = Intent(context, MainActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            try {
                context.startActivity(openApp)
            } catch (_: Exception) {
            }
        }

        fun refreshMusicWidgets(context: Context) {
            val prefs = HomeWidgetPlugin.getData(context)
            val manager = AppWidgetManager.getInstance(context)

            val wideIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskMusicWidgetProvider::class.java)
            )
            if (wideIds.isNotEmpty()) {
                GTaskMusicWidgetProvider().onUpdate(context, manager, wideIds, prefs)
            }

            val sqIds = manager.getAppWidgetIds(
                ComponentName(context, GTaskMusicSquareWidgetProvider::class.java)
            )
            if (sqIds.isNotEmpty()) {
                GTaskMusicSquareWidgetProvider().onUpdate(context, manager, sqIds, prefs)
            }
        }
    }
}
