package com.perdidev.gtaskwidget

import android.content.ComponentName
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.provider.Settings
import java.io.File
import java.io.FileOutputStream
import kotlin.math.roundToInt

data class WidgetMusicState(
    val title: String = "",
    val artist: String = "",
    val album: String = "",
    val packageName: String = "",
    val isPlaying: Boolean = false,
    val durationMs: Long = 0L,
    val positionMs: Long = 0L,
    val positionUpdatedAt: Long = 0L,
    val dominantColor: Int? = null,
    val hasArtwork: Boolean = false,
) {
    val hasTrack: Boolean
        get() = title.isNotBlank()

    val trackKey: String
        get() = "$packageName|$title|$artist|$album"

    fun currentPositionMs(nowMs: Long = System.currentTimeMillis()): Long {
        if (!isPlaying || positionUpdatedAt <= 0L) return positionMs.coerceAtLeast(0L)
        val elapsed = (nowMs - positionUpdatedAt).coerceAtLeast(0L)
        val est = positionMs + elapsed
        return if (durationMs > 0L) est.coerceAtMost(durationMs) else est
    }

    fun progressPercent(nowMs: Long = System.currentTimeMillis()): Int {
        if (durationMs <= 0L) return 0
        return ((currentPositionMs(nowMs).toDouble() / durationMs.toDouble()) * 100.0)
            .roundToInt()
            .coerceIn(0, 100)
    }

    companion object {
        private const val PREFS_NAME = "gtask_widget_music_state"
        private const val KEY_TITLE = "title"
        private const val KEY_ARTIST = "artist"
        private const val KEY_ALBUM = "album"
        private const val KEY_PACKAGE = "package_name"
        private const val KEY_PLAYING = "is_playing"
        private const val KEY_DURATION = "duration_ms"
        private const val KEY_POSITION = "position_ms"
        private const val KEY_POS_UPDATED = "position_updated_at"
        private const val KEY_DOMINANT_COLOR = "dominant_color"
        private const val KEY_HAS_ARTWORK = "has_artwork"
        private const val ARTWORK_FILENAME = "music_widget_art.png"

        private fun prefs(context: Context): SharedPreferences =
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        fun isNotificationAccessGranted(context: Context): Boolean {
            val cn = ComponentName(context, GTaskMusicListenerService::class.java)
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            return flat.split(":").any { entry ->
                ComponentName.unflattenFromString(entry) == cn
            }
        }

        fun load(context: Context): WidgetMusicState {
            val p = prefs(context)
            val color = if (p.contains(KEY_DOMINANT_COLOR)) p.getInt(KEY_DOMINANT_COLOR, 0) else null
            return WidgetMusicState(
                title = p.getString(KEY_TITLE, "") ?: "",
                artist = p.getString(KEY_ARTIST, "") ?: "",
                album = p.getString(KEY_ALBUM, "") ?: "",
                packageName = p.getString(KEY_PACKAGE, "") ?: "",
                isPlaying = p.getBoolean(KEY_PLAYING, false),
                durationMs = p.getLong(KEY_DURATION, 0L),
                positionMs = p.getLong(KEY_POSITION, 0L),
                positionUpdatedAt = p.getLong(KEY_POS_UPDATED, 0L),
                dominantColor = color,
                hasArtwork = p.getBoolean(KEY_HAS_ARTWORK, false) && artworkFile(context).exists(),
            )
        }

        fun save(
            context: Context,
            state: WidgetMusicState,
            artworkBitmap: Bitmap? = null,
            updateArtwork: Boolean = false,
        ) {
            var hasArt = state.hasArtwork
            var dominant = state.dominantColor

            if (updateArtwork) {
                val file = artworkFile(context)
                if (artworkBitmap != null && !artworkBitmap.isRecycled) {
                    val scaled = centerCropAndRound(artworkBitmap, 220, 28f)
                    dominant = extractMutedDominantColor(artworkBitmap)
                    try {
                        FileOutputStream(file).use { out ->
                            scaled.compress(Bitmap.CompressFormat.PNG, 92, out)
                        }
                        hasArt = true
                    } catch (_: Exception) {
                        hasArt = false
                    } finally {
                        if (scaled !== artworkBitmap) scaled.recycle()
                    }
                } else {
                    if (file.exists()) file.delete()
                    hasArt = false
                    dominant = null
                }
            }

            prefs(context).edit().apply {
                putString(KEY_TITLE, state.title)
                putString(KEY_ARTIST, state.artist)
                putString(KEY_ALBUM, state.album)
                putString(KEY_PACKAGE, state.packageName)
                putBoolean(KEY_PLAYING, state.isPlaying)
                putLong(KEY_DURATION, state.durationMs)
                putLong(KEY_POSITION, state.positionMs)
                putLong(KEY_POS_UPDATED, state.positionUpdatedAt)
                putBoolean(KEY_HAS_ARTWORK, hasArt)
                if (dominant != null) {
                    putInt(KEY_DOMINANT_COLOR, dominant)
                } else {
                    remove(KEY_DOMINANT_COLOR)
                }
                apply()
            }
        }

        fun loadArtworkBitmap(context: Context): Bitmap? {
            val file = artworkFile(context)
            if (!file.exists()) return null
            return try {
                BitmapFactory.decodeFile(file.absolutePath)
            } catch (_: Exception) {
                null
            }
        }

        private fun artworkFile(context: Context): File =
            File(context.filesDir, ARTWORK_FILENAME)

        private fun centerCropAndRound(src: Bitmap, sizePx: Int, radiusPx: Float): Bitmap {
            val side = minOf(src.width, src.height)
            val left = (src.width - side) / 2
            val top = (src.height - side) / 2
            val output = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(output)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            val rectF = RectF(0f, 0f, sizePx.toFloat(), sizePx.toFloat())
            canvas.drawRoundRect(rectF, radiusPx, radiusPx, paint)
            paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(src, Rect(left, top, left + side, top + side), Rect(0, 0, sizePx, sizePx), paint)
            return output
        }

        private fun extractMutedDominantColor(bitmap: Bitmap): Int {
            val sample = Bitmap.createScaledBitmap(bitmap, 16, 16, true)
            var rSum = 0L
            var gSum = 0L
            var bSum = 0L
            var count = 0L
            for (y in 0 until sample.height) {
                for (x in 0 until sample.width) {
                    val px = sample.getPixel(x, y)
                    val a = Color.alpha(px)
                    if (a < 180) continue
                    rSum += Color.red(px)
                    gSum += Color.green(px)
                    bSum += Color.blue(px)
                    count++
                }
            }
            if (sample !== bitmap) sample.recycle()
            if (count == 0L) return Color.parseColor("#334155")
            val r = (rSum / count).toInt().coerceIn(0, 255)
            val g = (gSum / count).toInt().coerceIn(0, 255)
            val b = (bSum / count).toInt().coerceIn(0, 255)
            // Slightly darken for calm glass readability
            val hsv = FloatArray(3)
            Color.colorToHSV(Color.rgb(r, g, b), hsv)
            hsv[1] = hsv[1].coerceAtMost(0.55f)
            hsv[2] = hsv[2].coerceIn(0.24f, 0.54f)
            return Color.HSVToColor(hsv)
        }
    }
}
