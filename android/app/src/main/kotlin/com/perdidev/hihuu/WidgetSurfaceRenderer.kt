package com.perdidev.hihuu

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import kotlin.math.roundToInt

/**
 * Shared frosted slate-blue glass surface renderer for all Android home-screen widgets.
 *
 * Drawing directly into an ARGB_8888 Bitmap and assigning it via RemoteViews.setImageViewBitmap
 * gives true alpha transparency against the user's launcher wallpaper. By contrast, calling
 * ImageView.setColorFilter on a solid white rounded-rect drawable uses PorterDuff.Mode.SRC_ATOP,
 * which blends semi-transparent colors over opaque white and washes widgets out toward white as
 * opacity decreases.
 */
object WidgetSurfaceRenderer {

    private val GLASS_TOP = Color.parseColor("#8D95A2")
    private val GLASS_MID = Color.parseColor("#7689A6")
    private val GLASS_BOTTOM = Color.parseColor("#8CA3C0")

    data class GlassPalette(
        val primaryText: Int,
        val secondaryText: Int,
        val mutedText: Int,
        val divider: Int,
        val useLightText: Boolean,
    )

    fun paletteForGlass(customBase: Int?): GlassPalette {
        val midColor = if (customBase != null) {
            blendColor(customBase, GLASS_MID, 0.45f, 255)
        } else {
            Color.rgb(121, 138, 163)
        }
        val luminance = (
            0.299 * Color.red(midColor) +
                0.587 * Color.green(midColor) +
                0.114 * Color.blue(midColor)
            ) / 255.0
        val useLightText = luminance < 0.72

        return if (useLightText) {
            GlassPalette(
                primaryText = Color.parseColor("#F1F4F8"),
                secondaryText = Color.parseColor("#DCE4F0"),
                mutedText = Color.argb(175, 224, 231, 242),
                divider = Color.argb(46, 255, 255, 255),
                useLightText = true,
            )
        } else {
            GlassPalette(
                primaryText = Color.parseColor("#111827"),
                secondaryText = Color.parseColor("#334155"),
                mutedText = Color.argb(170, 51, 65, 85),
                divider = Color.argb(36, 15, 23, 42),
                useLightText = false,
            )
        }
    }

    /**
     * Renders the Calendar-style frosted slate-blue glass card with a subtle rim highlight.
     */
    fun renderGlassCardBitmap(
        width: Int,
        height: Int,
        opacity: Double,
        customBase: Int? = null,
        cornerRadiusPx: Float = 44f,
        minOpacity: Double = 0.45,
        strokeWidthPx: Float = 2f,
        themePreset: String? = null,
        mascotSlot: WidgetThemeMascotRenderer.WidgetMascotSlot? = null,
        accentColor: Int = Color.parseColor("#4F8CFF"),
    ): Bitmap {
        val safeWidth = width.coerceAtLeast(16)
        val safeHeight = height.coerceAtLeast(16)
        val bitmap = Bitmap.createBitmap(safeWidth, safeHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val alpha = (opacity.coerceIn(minOpacity, 1.0) * 242.0).roundToInt()

        val topColor = if (customBase != null) {
            blendColor(customBase, GLASS_TOP, 0.55f, alpha)
        } else {
            Color.argb(alpha, 148, 155, 165)
        }
        val midColor = if (customBase != null) {
            blendColor(customBase, GLASS_MID, 0.45f, alpha)
        } else {
            Color.argb(alpha, 121, 138, 163)
        }
        val bottomColor = if (customBase != null) {
            blendColor(customBase, GLASS_BOTTOM, 0.40f, alpha)
        } else {
            Color.argb(alpha, 145, 166, 194)
        }

        drawGlassRoundedRect(
            canvas = canvas,
            width = safeWidth,
            height = safeHeight,
            cornerRadiusPx = cornerRadiusPx,
            topColor = topColor,
            midColor = midColor,
            bottomColor = bottomColor,
            strokeWidthPx = strokeWidthPx,
            rimTopAlpha = 72,
            rimMidAlpha = 26,
            rimBottomAlpha = 50,
        )
        if (mascotSlot != null && WidgetThemeMascotRenderer.hasMascot(themePreset)) {
            val useLightText = paletteForGlass(customBase).useLightText
            WidgetThemeMascotRenderer.drawMascot(
                canvas = canvas,
                cardWidth = safeWidth,
                cardHeight = safeHeight,
                cornerRadiusPx = cornerRadiusPx,
                themePreset = themePreset,
                slot = mascotSlot,
                accentColor = accentColor,
                useLightText = useLightText,
            )
        }
        return bitmap
    }

    /**
     * Renders a tinted translucent glass surface (used for Focus widget countdown / overdue states)
     * with true alpha transparency and a subtle matching rim highlight.
     */
    fun renderTintedGlassCardBitmap(
        width: Int,
        height: Int,
        opacity: Double,
        baseColor: Int,
        cornerRadiusPx: Float = 44f,
        minOpacity: Double = 0.75,
        strokeWidthPx: Float = 2f,
        themePreset: String? = null,
        mascotSlot: WidgetThemeMascotRenderer.WidgetMascotSlot? = null,
        accentColor: Int = Color.parseColor("#4F8CFF"),
    ): Bitmap {
        val safeWidth = width.coerceAtLeast(16)
        val safeHeight = height.coerceAtLeast(16)
        val bitmap = Bitmap.createBitmap(safeWidth, safeHeight, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val alpha = (opacity.coerceIn(minOpacity, 1.0) * 242.0).roundToInt()

        val topColor = blendColor(baseColor, Color.WHITE, 0.10f, alpha)
        val midColor = Color.argb(alpha, Color.red(baseColor), Color.green(baseColor), Color.blue(baseColor))
        val bottomColor = blendColor(baseColor, Color.BLACK, 0.14f, alpha)

        drawGlassRoundedRect(
            canvas = canvas,
            width = safeWidth,
            height = safeHeight,
            cornerRadiusPx = cornerRadiusPx,
            topColor = topColor,
            midColor = midColor,
            bottomColor = bottomColor,
            strokeWidthPx = strokeWidthPx,
            rimTopAlpha = 72,
            rimMidAlpha = 26,
            rimBottomAlpha = 50,
        )
        if (mascotSlot != null && WidgetThemeMascotRenderer.hasMascot(themePreset)) {
            WidgetThemeMascotRenderer.drawMascot(
                canvas = canvas,
                cardWidth = safeWidth,
                cardHeight = safeHeight,
                cornerRadiusPx = cornerRadiusPx,
                themePreset = themePreset,
                slot = mascotSlot,
                accentColor = accentColor,
                useLightText = true,
            )
        }
        return bitmap
    }

    private fun drawGlassRoundedRect(
        canvas: Canvas,
        width: Int,
        height: Int,
        cornerRadiusPx: Float,
        topColor: Int,
        midColor: Int,
        bottomColor: Int,
        strokeWidthPx: Float,
        rimTopAlpha: Int,
        rimMidAlpha: Int,
        rimBottomAlpha: Int,
    ) {
        val inset = strokeWidthPx * 0.5f
        val rect = RectF(inset, inset, width - inset, height - inset)
        val maxRadius = (minOf(width, height) / 2f) - inset
        val radius = cornerRadiusPx.coerceAtMost(maxRadius)

        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, width * 0.25f, height.toFloat(),
                intArrayOf(topColor, midColor, bottomColor),
                floatArrayOf(0f, 0.56f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, bgPaint)

        val radialGlowPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                width * 0.22f,
                height * 0.14f,
                maxOf(width, height) * 0.92f,
                intArrayOf(
                    Color.argb(38, 255, 255, 255),
                    Color.argb(12, 255, 255, 255),
                    Color.argb(0, 255, 255, 255),
                ),
                floatArrayOf(0f, 0.45f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, radialGlowPaint)

        val radialShadePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                width * 0.85f,
                height * 0.92f,
                maxOf(width, height) * 0.85f,
                intArrayOf(
                    Color.argb(24, 15, 23, 42),
                    Color.argb(0, 15, 23, 42),
                ),
                floatArrayOf(0f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, radialShadePaint)

        val rimPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = strokeWidthPx
            shader = LinearGradient(
                0f, 0f, width.toFloat(), height.toFloat(),
                intArrayOf(
                    Color.argb(rimTopAlpha, 255, 255, 255),
                    Color.argb(rimMidAlpha, 255, 255, 255),
                    Color.argb(rimBottomAlpha, 255, 255, 255),
                ),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawRoundRect(rect, radius, radius, rimPaint)
    }

    fun blendColor(a: Int, b: Int, ratioB: Float, alpha: Int): Int {
        val ratioA = 1f - ratioB
        val r = (Color.red(a) * ratioA + Color.red(b) * ratioB).roundToInt().coerceIn(0, 255)
        val g = (Color.green(a) * ratioA + Color.green(b) * ratioB).roundToInt().coerceIn(0, 255)
        val bl = (Color.blue(a) * ratioA + Color.blue(b) * ratioB).roundToInt().coerceIn(0, 255)
        return Color.argb(alpha, r, g, bl)
    }
}
