package com.perdidev.gtaskwidget

import android.app.Notification
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadata
import android.media.session.MediaController
import android.media.session.MediaSessionManager
import android.media.session.PlaybackState
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import es.antonborri.home_widget.HomeWidgetPlugin

class GTaskMusicListenerService : NotificationListenerService() {

    private var sessionManager: MediaSessionManager? = null
    private var activeController: MediaController? = null

    private val sessionsListener = MediaSessionManager.OnActiveSessionsChangedListener { controllers ->
        attachToBestController(controllers.orEmpty())
    }

    private val controllerCallback = object : MediaController.Callback() {
        override fun onMetadataChanged(metadata: MediaMetadata?) {
            syncAndRefresh(activeController, forceArtwork = false)
        }

        override fun onPlaybackStateChanged(state: PlaybackState?) {
            syncAndRefresh(activeController, forceArtwork = false)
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
        val notification = sbn?.notification
        val isMediaNotification = notification?.category == Notification.CATEGORY_TRANSPORT ||
            notification?.extras?.containsKey(Notification.EXTRA_MEDIA_SESSION) == true
        val currentPlaying = activeController?.playbackState?.state == PlaybackState.STATE_PLAYING
        if (isMediaNotification || activeController == null || !currentPlaying) {
            refreshBestSession()
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        val notification = sbn?.notification
        val isMediaNotification = notification?.category == Notification.CATEGORY_TRANSPORT ||
            notification?.extras?.containsKey(Notification.EXTRA_MEDIA_SESSION) == true
        if (isMediaNotification || sbn?.packageName == activeController?.packageName) {
            refreshBestSession()
        }
    }

    private fun refreshBestSession() {
        val manager = sessionManager ?: (getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager)
            ?: return
        sessionManager = manager
        val component = ComponentName(this, GTaskMusicListenerService::class.java)
        try {
            attachToBestController(manager.getActiveSessions(component))
        } catch (_: SecurityException) {
        }
    }

    private fun attachToBestController(controllers: List<MediaController>) {
        val chosen = pickBestController(controllers)

        if (chosen?.sessionToken == activeController?.sessionToken) {
            syncAndRefresh(chosen, forceArtwork = false)
            return
        }

        detachController()
        activeController = chosen
        chosen?.registerCallback(controllerCallback)
        syncAndRefresh(chosen, forceArtwork = true)
    }

    private fun detachController() {
        try {
            activeController?.unregisterCallback(controllerCallback)
        } catch (_: Exception) {
        }
        activeController = null
    }

    private fun syncAndRefresh(controller: MediaController?, forceArtwork: Boolean) {
        persistFromController(this, controller, forceArtwork)
        refreshMusicWidgets(this)
    }

    companion object {
        const val ACTION_PLAY_PAUSE = "com.perdidev.gtaskwidget.ACTION_MUSIC_PLAY_PAUSE"
        const val ACTION_NEXT = "com.perdidev.gtaskwidget.ACTION_MUSIC_NEXT"
        const val ACTION_PREV = "com.perdidev.gtaskwidget.ACTION_MUSIC_PREV"
        const val ACTION_OPEN_PLAYER = "com.perdidev.gtaskwidget.ACTION_MUSIC_OPEN_PLAYER"

        private fun pickBestController(controllers: List<MediaController>): MediaController? {
            return controllers.firstOrNull {
                it.playbackState?.state == PlaybackState.STATE_PLAYING
            } ?: controllers.firstOrNull {
                it.metadata != null
            } ?: controllers.firstOrNull()
        }

        private fun getActiveControllers(context: Context): List<MediaController>? {
            val manager = context.getSystemService(Context.MEDIA_SESSION_SERVICE) as? MediaSessionManager
                ?: return emptyList()
            val component = ComponentName(context, GTaskMusicListenerService::class.java)
            return try {
                manager.getActiveSessions(component)
            } catch (_: SecurityException) {
                null
            }
        }

        /**
         * Reads the live active media session and persists it without triggering a widget refresh
         * broadcast, so AppWidgetProvider.onUpdate can call it safely without recursion.
         */
        fun syncActiveSession(context: Context): WidgetMusicState {
            if (!WidgetMusicState.isNotificationAccessGranted(context)) {
                return WidgetMusicState.load(context)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                try {
                    requestRebind(ComponentName(context, GTaskMusicListenerService::class.java))
                } catch (_: Exception) {
                }
            }
            val controllers = getActiveControllers(context) ?: return WidgetMusicState.load(context)
            return persistFromController(context, pickBestController(controllers), forceArtwork = false)
        }

        private fun resolvePositionMs(pbState: PlaybackState?, durationMs: Long): Long {
            if (pbState == null) return 0L
            var pos = pbState.position.coerceAtLeast(0L)
            val isPlaying = pbState.state == PlaybackState.STATE_PLAYING
            if (isPlaying && pbState.lastPositionUpdateTime > 0L) {
                val delta = (SystemClock.elapsedRealtime() - pbState.lastPositionUpdateTime).coerceAtLeast(0L)
                val speed = if (pbState.playbackSpeed > 0f) pbState.playbackSpeed.toDouble() else 1.0
                pos += (delta * speed).toLong()
            }
            return if (durationMs > 0L) pos.coerceAtMost(durationMs) else pos
        }

        private fun extractArtwork(context: Context, metadata: MediaMetadata?): Bitmap? {
            if (metadata == null) return null
            val inline = metadata.getBitmap(MediaMetadata.METADATA_KEY_ALBUM_ART)
                ?: metadata.getBitmap(MediaMetadata.METADATA_KEY_ART)
                ?: metadata.getBitmap(MediaMetadata.METADATA_KEY_DISPLAY_ICON)
            if (inline != null && !inline.isRecycled) return inline

            val uriStr = metadata.getString(MediaMetadata.METADATA_KEY_ALBUM_ART_URI)
                ?: metadata.getString(MediaMetadata.METADATA_KEY_ART_URI)
                ?: metadata.getString(MediaMetadata.METADATA_KEY_DISPLAY_ICON_URI)
                ?: return null
            if (uriStr.isBlank()) return null

            val uri = try {
                Uri.parse(uriStr)
            } catch (_: Exception) {
                return null
            }
            val scheme = uri.scheme?.lowercase() ?: return null
            if (scheme != "content" && scheme != "file" && scheme != "android.resource") {
                return null
            }
            return try {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                context.contentResolver.openInputStream(uri)?.use { input ->
                    BitmapFactory.decodeStream(input, null, bounds)
                }
                var sampleSize = 1
                val maxDim = maxOf(bounds.outWidth, bounds.outHeight)
                while (maxDim / sampleSize > 512) {
                    sampleSize *= 2
                }
                val decodeOpts = BitmapFactory.Options().apply { inSampleSize = sampleSize }
                context.contentResolver.openInputStream(uri)?.use { input ->
                    BitmapFactory.decodeStream(input, null, decodeOpts)
                }
            } catch (_: Exception) {
                null
            }
        }

        private fun persistFromController(
            context: Context,
            controller: MediaController?,
            forceArtwork: Boolean,
        ): WidgetMusicState {
            if (controller == null) {
                val empty = WidgetMusicState()
                WidgetMusicState.save(
                    context = context,
                    state = empty,
                    artworkBitmap = null,
                    updateArtwork = true,
                )
                return empty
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
            val duration = (metadata?.getLong(MediaMetadata.METADATA_KEY_DURATION) ?: 0L).coerceAtLeast(0L)
            val isPlaying = pbState?.state == PlaybackState.STATE_PLAYING
            val position = resolvePositionMs(pbState, duration)
            val updatedAt = System.currentTimeMillis()
            val packageName = controller.packageName ?: ""

            val existing = WidgetMusicState.load(context)
            val newTrackKey = "$packageName|$title|$artist|$album"
            val sameTrack = newTrackKey == existing.trackKey
            val shouldLoadArtwork = forceArtwork || !sameTrack || !existing.hasArtwork

            val artBitmap = if (shouldLoadArtwork) {
                extractArtwork(context, metadata)
            } else {
                null
            }
            val updateArtwork = shouldLoadArtwork && (artBitmap != null || !sameTrack)

            val next = WidgetMusicState(
                title = title,
                artist = artist,
                album = album,
                packageName = packageName,
                isPlaying = isPlaying,
                durationMs = duration,
                positionMs = position,
                positionUpdatedAt = updatedAt,
                dominantColor = if (sameTrack) existing.dominantColor else null,
                hasArtwork = if (sameTrack) existing.hasArtwork else false,
            )

            WidgetMusicState.save(
                context = context,
                state = next,
                artworkBitmap = artBitmap,
                updateArtwork = updateArtwork,
            )
            return WidgetMusicState.load(context)
        }

        fun handleAction(context: Context, action: String) {
            if (!WidgetMusicState.isNotificationAccessGranted(context)) {
                openNotificationListenerSettings(context)
                return
            }

            val controllers = getActiveControllers(context)
            if (controllers == null) {
                openNotificationListenerSettings(context)
                return
            }

            val controller = pickBestController(controllers)

            if (action == ACTION_OPEN_PLAYER) {
                openActivePlayer(context, controller?.packageName)
                return
            }

            if (controller == null) {
                openActivePlayer(context, null)
                return
            }

            val controls = controller.transportControls
            val current = persistFromController(context, controller, forceArtwork = false)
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

        private fun openActivePlayer(context: Context, preferredPackage: String?) {
            val state = WidgetMusicState.load(context)
            val pkg = preferredPackage?.takeIf { it.isNotBlank() }
                ?: state.packageName.takeIf { it.isNotBlank() }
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
