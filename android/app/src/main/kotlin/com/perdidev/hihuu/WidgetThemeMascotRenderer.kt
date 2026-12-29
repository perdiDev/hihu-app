package com.perdidev.hihuu

import android.content.SharedPreferences
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Shared vector-style Canvas renderer for themed home-screen widget mascots.
 *
 * Supported themes:
 * - `neko`  -> cozy chibi cat (kucing)
 * - `mochi` -> squishy marshmallow mochi
 * - `bloom` -> soft 5/6-petal sakura blossom with mini face
 * - `petal` -> calm organic botanical leaf sprout with mini face
 *
 * Each widget type maps to a unique [WidgetMascotSlot] so positions, tilts,
 * and expressions vary across the home screen instead of looking monotonous.
 */
object WidgetThemeMascotRenderer {

    const val THEME_PRESET_KEY = "hihuu_theme_preset"

    enum class Expression {
        HAPPY,
        FOCUSED,
        SLEEPY,
        CURIOUS,
        PROUD,
        PLAYFUL,
        PEEKING,
        DREAMY,
        CALM,
        BRIGHT,
        SERENE,
        GROOVY,
        COZY,
        VIBING,
    }

    enum class WidgetMascotSlot(
        val anchorX: Float,
        val anchorY: Float,
        val sizeFraction: Float,
        val minSizePx: Float,
        val maxSizePx: Float,
        val angleDeg: Float,
        val expression: Expression,
        val alpha: Int,
    ) {
        TASK_LIST(
            anchorX = 0.89f,
            anchorY = 0.85f,
            sizeFraction = 0.30f,
            minSizePx = 76f,
            maxSizePx = 152f,
            angleDeg = -7f,
            expression = Expression.HAPPY,
            alpha = 220,
        ),
        FOCUS(
            anchorX = 0.90f,
            anchorY = 0.84f,
            sizeFraction = 0.34f,
            minSizePx = 72f,
            maxSizePx = 148f,
            angleDeg = -10f,
            expression = Expression.FOCUSED,
            alpha = 222,
        ),
        QUIET_FOCUS(
            anchorX = 0.88f,
            anchorY = 0.24f,
            sizeFraction = 0.32f,
            minSizePx = 68f,
            maxSizePx = 140f,
            angleDeg = 8f,
            expression = Expression.SLEEPY,
            alpha = 212,
        ),
        TODAY(
            anchorX = 0.12f,
            anchorY = 0.85f,
            sizeFraction = 0.30f,
            minSizePx = 72f,
            maxSizePx = 144f,
            angleDeg = 9f,
            expression = Expression.CURIOUS,
            alpha = 220,
        ),
        PROGRESS(
            anchorX = 0.72f,
            anchorY = 0.28f,
            sizeFraction = 0.36f,
            minSizePx = 64f,
            maxSizePx = 122f,
            angleDeg = -5f,
            expression = Expression.PROUD,
            alpha = 215,
        ),
        QUICK_ADD(
            anchorX = 0.08f,
            anchorY = 0.82f,
            sizeFraction = 0.44f,
            minSizePx = 56f,
            maxSizePx = 104f,
            angleDeg = 12f,
            expression = Expression.PLAYFUL,
            alpha = 212,
        ),
        CALENDAR(
            anchorX = 0.89f,
            anchorY = 0.88f,
            sizeFraction = 0.24f,
            minSizePx = 88f,
            maxSizePx = 176f,
            angleDeg = -8f,
            expression = Expression.PEEKING,
            alpha = 222,
        ),
        NOTES(
            anchorX = 0.89f,
            anchorY = 0.83f,
            sizeFraction = 0.30f,
            minSizePx = 70f,
            maxSizePx = 142f,
            angleDeg = 7f,
            expression = Expression.DREAMY,
            alpha = 216,
        ),
        TIME_DATE(
            anchorX = 0.90f,
            anchorY = 0.84f,
            sizeFraction = 0.28f,
            minSizePx = 64f,
            maxSizePx = 128f,
            angleDeg = -6f,
            expression = Expression.CALM,
            alpha = 204,
        ),
        TIME_NOW(
            anchorX = 0.91f,
            anchorY = 0.62f,
            sizeFraction = 0.34f,
            minSizePx = 56f,
            maxSizePx = 96f,
            angleDeg = 10f,
            expression = Expression.BRIGHT,
            alpha = 208,
        ),
        TIME_DATE_SQUARE(
            anchorX = 0.86f,
            anchorY = 0.16f,
            sizeFraction = 0.28f,
            minSizePx = 54f,
            maxSizePx = 96f,
            angleDeg = -9f,
            expression = Expression.SERENE,
            alpha = 204,
        ),
        TIME_NOW_SQUARE(
            anchorX = 0.86f,
            anchorY = 0.86f,
            sizeFraction = 0.28f,
            minSizePx = 54f,
            maxSizePx = 98f,
            angleDeg = 6f,
            expression = Expression.COZY,
            alpha = 204,
        ),
        MUSIC(
            anchorX = 0.91f,
            anchorY = 0.20f,
            sizeFraction = 0.26f,
            minSizePx = 56f,
            maxSizePx = 104f,
            angleDeg = -11f,
            expression = Expression.GROOVY,
            alpha = 196,
        ),
        MUSIC_SQUARE(
            anchorX = 0.87f,
            anchorY = 0.15f,
            sizeFraction = 0.26f,
            minSizePx = 50f,
            maxSizePx = 88f,
            angleDeg = 13f,
            expression = Expression.VIBING,
            alpha = 190,
        ),
        HABITS(
            anchorX = 0.89f,
            anchorY = 0.85f,
            sizeFraction = 0.28f,
            minSizePx = 68f,
            maxSizePx = 136f,
            angleDeg = -6f,
            expression = Expression.PROUD,
            alpha = 214,
        ),
        HABIT_STREAK(
            anchorX = 0.86f,
            anchorY = 0.18f,
            sizeFraction = 0.26f,
            minSizePx = 50f,
            maxSizePx = 88f,
            angleDeg = 10f,
            expression = Expression.HAPPY,
            alpha = 200,
        ),
        FOCUS_TIMER(
            anchorX = 0.90f,
            anchorY = 0.84f,
            sizeFraction = 0.28f,
            minSizePx = 66f,
            maxSizePx = 132f,
            angleDeg = -8f,
            expression = Expression.FOCUSED,
            alpha = 210,
        ),
        DAILY_BRIEF(
            anchorX = 0.90f,
            anchorY = 0.86f,
            sizeFraction = 0.26f,
            minSizePx = 64f,
            maxSizePx = 128f,
            angleDeg = 7f,
            expression = Expression.BRIGHT,
            alpha = 206,
        ),
        QUICK_ACTIONS(
            anchorX = 0.95f,
            anchorY = 0.84f,
            sizeFraction = 0.36f,
            minSizePx = 46f,
            maxSizePx = 84f,
            angleDeg = -10f,
            expression = Expression.PLAYFUL,
            alpha = 196,
        ),
    }

    fun resolveThemePreset(prefs: SharedPreferences, snapshot: WidgetSnapshot): String {
        val direct = prefs.getString(THEME_PRESET_KEY, null)?.trim()?.lowercase()
        if (!direct.isNullOrEmpty()) return direct
        return snapshot.config.themePreset.trim().lowercase()
    }

    fun hasMascot(themePreset: String?): Boolean {
        val id = themePreset?.trim()?.lowercase() ?: return false
        return id == "neko" || id == "mochi" || id == "bloom" || id == "petal"
    }

    fun drawMascot(
        canvas: Canvas,
        cardWidth: Int,
        cardHeight: Int,
        cornerRadiusPx: Float,
        themePreset: String?,
        slot: WidgetMascotSlot,
        accentColor: Int,
        useLightText: Boolean,
    ) {
        val id = themePreset?.trim()?.lowercase() ?: return
        if (!hasMascot(id)) return

        val baseDim = min(cardWidth, cardHeight).toFloat()
        val size = (baseDim * slot.sizeFraction).coerceIn(slot.minSizePx, slot.maxSizePx)
        val cx = cardWidth * slot.anchorX
        val cy = cardHeight * slot.anchorY

        val clipPath = Path().apply {
            addRoundRect(
                RectF(0f, 0f, cardWidth.toFloat(), cardHeight.toFloat()),
                cornerRadiusPx,
                cornerRadiusPx,
                Path.Direction.CW,
            )
        }

        canvas.save()
        canvas.clipPath(clipPath)
        canvas.translate(cx, cy)
        canvas.rotate(slot.angleDeg)
        canvas.translate(-size * 0.5f, -size * 0.5f)

        val layerBounds = RectF(0f, 0f, size, size)
        val layerId = canvas.saveLayerAlpha(layerBounds, slot.alpha)

        when (id) {
            "neko" -> drawNeko(canvas, size, accentColor, useLightText, slot.expression)
            "mochi" -> drawMochi(canvas, size, accentColor, useLightText, slot.expression)
            "bloom" -> drawBloom(canvas, size, accentColor, useLightText, slot.expression)
            "petal" -> drawPetal(canvas, size, accentColor, useLightText, slot.expression)
        }

        canvas.restoreToCount(layerId)
        canvas.restore()
    }

    private fun withAlpha(color: Int, alphaFraction: Float): Int {
        val a = (alphaFraction.coerceIn(0f, 1f) * 255f).roundToInt()
        return Color.argb(a, Color.red(color), Color.green(color), Color.blue(color))
    }

    private fun drawNeko(
        canvas: Canvas,
        s: Float,
        accent: Int,
        isDark: Boolean,
        expr: Expression,
    ) {
        val fur = if (isDark) Color.parseColor("#FFF1E6") else Color.parseColor("#FFF7F0")
        val outline = if (isDark) Color.parseColor("#3E2D24") else Color.parseColor("#4A372D")
        val strokeW = (s * 0.042f).coerceIn(2f, 5f)

        val furPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fur; style = Paint.Style.FILL }
        val outlinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = strokeW
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }

        // Head & pointed ears
        val head = Path().apply {
            moveTo(s * 0.14f, s * 0.88f)
            quadTo(s * 0.09f, s * 0.56f, s * 0.21f, s * 0.37f)
            quadTo(s * 0.18f, s * 0.12f, s * 0.26f, s * 0.09f)
            quadTo(s * 0.34f, s * 0.08f, s * 0.40f, s * 0.27f)
            quadTo(s * 0.50f, s * 0.22f, s * 0.60f, s * 0.27f)
            quadTo(s * 0.66f, s * 0.08f, s * 0.74f, s * 0.09f)
            quadTo(s * 0.82f, s * 0.12f, s * 0.79f, s * 0.37f)
            quadTo(s * 0.91f, s * 0.56f, s * 0.86f, s * 0.88f)
            close()
        }
        canvas.drawPath(head, furPaint)
        canvas.drawPath(head, outlinePaint)

        // Inner ears
        val earInner = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = withAlpha(accent, 0.46f)
            style = Paint.Style.FILL
        }
        val leftEar = Path().apply {
            moveTo(s * 0.25f, s * 0.32f)
            quadTo(s * 0.23f, s * 0.18f, s * 0.27f, s * 0.16f)
            quadTo(s * 0.31f, s * 0.16f, s * 0.36f, s * 0.29f)
            close()
        }
        val rightEar = Path().apply {
            moveTo(s * 0.75f, s * 0.32f)
            quadTo(s * 0.77f, s * 0.18f, s * 0.73f, s * 0.16f)
            quadTo(s * 0.69f, s * 0.16f, s * 0.64f, s * 0.29f)
            close()
        }
        canvas.drawPath(leftEar, earInner)
        canvas.drawPath(rightEar, earInner)

        // Forehead tabby stripes
        val stripePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = withAlpha(accent, 0.78f)
            style = Paint.Style.STROKE
            strokeWidth = (s * 0.036f).coerceIn(1.8f, 4.2f)
            strokeCap = Paint.Cap.ROUND
        }
        canvas.drawLine(s * 0.50f, s * 0.26f, s * 0.50f, s * 0.37f, stripePaint)
        canvas.drawLine(s * 0.43f, s * 0.28f, s * 0.44f, s * 0.35f, stripePaint)
        canvas.drawLine(s * 0.57f, s * 0.28f, s * 0.56f, s * 0.35f, stripePaint)

        // Blush cheeks
        val blush = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = withAlpha(Color.parseColor("#FF8FAB"), 0.48f)
            style = Paint.Style.FILL
        }
        canvas.drawOval(RectF(s * 0.21f, s * 0.61f, s * 0.35f, s * 0.71f), blush)
        canvas.drawOval(RectF(s * 0.65f, s * 0.61f, s * 0.79f, s * 0.71f), blush)

        drawChibiFace(canvas, s, outline, accent, 0.56f, Color.parseColor("#FF7A9A"), true, expr)

        // Whiskers
        val whisker = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = withAlpha(outline, 0.62f)
            style = Paint.Style.STROKE
            strokeWidth = (s * 0.022f).coerceIn(1.2f, 2.8f)
            strokeCap = Paint.Cap.ROUND
        }
        canvas.drawLine(s * 0.16f, s * 0.58f, s * 0.04f, s * 0.55f, whisker)
        canvas.drawLine(s * 0.15f, s * 0.66f, s * 0.03f, s * 0.68f, whisker)
        canvas.drawLine(s * 0.84f, s * 0.58f, s * 0.96f, s * 0.55f, whisker)
        canvas.drawLine(s * 0.85f, s * 0.66f, s * 0.97f, s * 0.68f, whisker)

        // Resting paws for peeking/happy variants
        if (expr == Expression.PEEKING || expr == Expression.HAPPY) {
            val leftPaw = RectF(s * 0.195f, s * 0.78f, s * 0.385f, s * 0.96f)
            val rightPaw = RectF(s * 0.615f, s * 0.78f, s * 0.805f, s * 0.96f)
            val r = s * 0.09f
            canvas.drawRoundRect(leftPaw, r, r, furPaint)
            canvas.drawRoundRect(leftPaw, r, r, outlinePaint)
            canvas.drawRoundRect(rightPaw, r, r, furPaint)
            canvas.drawRoundRect(rightPaw, r, r, outlinePaint)
        }

        drawExpressionFlair(canvas, s, accent, outline, expr)
    }

    private fun drawMochi(
        canvas: Canvas,
        s: Float,
        accent: Int,
        isDark: Boolean,
        expr: Expression,
    ) {
        val fill = if (isDark) Color.parseColor("#FFF4F7") else Color.parseColor("#FFF0F5")
        val outline = if (isDark) Color.parseColor("#5D3A4A") else Color.parseColor("#6B4154")
        val strokeW = (s * 0.040f).coerceIn(2f, 4.8f)

        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fill; style = Paint.Style.FILL }
        val outlinePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = strokeW
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }

        // Cute tiny bunny ears on playful/peeking variants
        if (expr == Expression.PLAYFUL || expr == Expression.PEEKING) {
            val earInner = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(accent, 0.36f) }
            fun drawEar(cx: Float, angle: Float) {
                canvas.save()
                canvas.translate(s * cx, s * 0.28f)
                canvas.rotate(angle)
                val rect = RectF(-s * 0.08f, -s * 0.23f, s * 0.08f, s * 0.05f)
                canvas.drawOval(rect, fillPaint)
                canvas.drawOval(rect, outlinePaint)
                val inner = RectF(rect.left + s * 0.035f, rect.top + s * 0.045f, rect.right - s * 0.035f, rect.bottom - s * 0.045f)
                canvas.drawOval(inner, earInner)
                canvas.restore()
            }
            drawEar(0.34f, -13f)
            drawEar(0.66f, 13f)
        }

        // Squishy plump mochi body
        val body = Path().apply {
            moveTo(s * 0.12f, s * 0.72f)
            cubicTo(s * 0.10f, s * 0.34f, s * 0.28f, s * 0.24f, s * 0.50f, s * 0.24f)
            cubicTo(s * 0.72f, s * 0.24f, s * 0.90f, s * 0.34f, s * 0.88f, s * 0.72f)
            cubicTo(s * 0.86f, s * 0.88f, s * 0.70f, s * 0.90f, s * 0.50f, s * 0.90f)
            cubicTo(s * 0.30f, s * 0.90f, s * 0.14f, s * 0.88f, s * 0.12f, s * 0.72f)
            close()
        }
        canvas.drawPath(body, fillPaint)

        // Soft bottom shade
        canvas.save()
        canvas.clipPath(body)
        val shade = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(accent, 0.16f) }
        canvas.drawOval(RectF(s * 0.04f, s * 0.79f, s * 0.96f, s * 1.05f), shade)
        canvas.restore()

        canvas.drawPath(body, outlinePaint)

        // Glossy marshmallow highlight
        canvas.save()
        canvas.translate(s * 0.33f, s * 0.38f)
        canvas.rotate(-26f)
        val gloss = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.WHITE, 0.76f) }
        canvas.drawOval(RectF(-s * 0.08f, -s * 0.04f, s * 0.08f, s * 0.04f), gloss)
        canvas.restore()

        // Cute tiny leaf sprout for focused/curious/happy mochi
        if (expr == Expression.FOCUSED || expr == Expression.CURIOUS || expr == Expression.HAPPY) {
            val leaf = Path().apply {
                moveTo(s * 0.50f, s * 0.25f)
                quadTo(s * 0.48f, s * 0.10f, s * 0.62f, s * 0.08f)
                quadTo(s * 0.60f, s * 0.22f, s * 0.50f, s * 0.25f)
                close()
            }
            val leafFill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.parseColor("#7CB342"), 0.88f) }
            val leafStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = withAlpha(outline, 0.70f)
                style = Paint.Style.STROKE
                strokeWidth = (s * 0.028f).coerceIn(1.4f, 3.2f)
            }
            canvas.drawPath(leaf, leafFill)
            canvas.drawPath(leaf, leafStroke)
        }

        // Rosy blush
        val blush = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(accent, 0.42f) }
        canvas.drawOval(RectF(s * 0.195f, s * 0.61f, s * 0.345f, s * 0.71f), blush)
        canvas.drawOval(RectF(s * 0.655f, s * 0.61f, s * 0.805f, s * 0.71f), blush)

        drawChibiFace(canvas, s, outline, accent, 0.58f, accent, false, expr)
        drawExpressionFlair(canvas, s, accent, outline, expr)
    }

    private fun drawBloom(
        canvas: Canvas,
        s: Float,
        accent: Int,
        isDark: Boolean,
        expr: Expression,
    ) {
        val cx = s * 0.50f
        val cy = s * 0.52f
        val outline = if (isDark) Color.parseColor("#5B3146") else Color.parseColor("#7D3C5C")
        val petalFill = if (isDark) Color.parseColor("#FFE4EF") else Color.parseColor("#FFF0F6")
        val strokeW = (s * 0.036f).coerceIn(1.8f, 4.2f)

        // Side leaves
        val leafFill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.parseColor("#86EFAC"), 0.55f) }
        val leafStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = withAlpha(outline, 0.55f)
            style = Paint.Style.STROKE
            strokeWidth = strokeW * 0.8f
        }
        fun drawLeaf(angleDeg: Float, len: Float) {
            canvas.save()
            canvas.translate(cx, cy)
            canvas.rotate(angleDeg)
            val p = Path().apply {
                moveTo(0f, 0f)
                quadTo(s * 0.14f, -len * 0.55f, 0f, -len)
                quadTo(-s * 0.14f, -len * 0.55f, 0f, 0f)
                close()
            }
            canvas.drawPath(p, leafFill)
            canvas.drawPath(p, leafStroke)
            canvas.restore()
        }
        drawLeaf(129f, s * 0.44f)
        drawLeaf(-135f, s * 0.40f)

        val petalCount = if (expr == Expression.PROUD || expr == Expression.DREAMY) 6 else 5
        val baseAngle = if (expr == Expression.SLEEPY) -0.3 else -PI / 2.0
        val petalDist = s * 0.23f
        val petalR = s * 0.175f

        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = petalFill; style = Paint.Style.FILL }
        val tintPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(accent, 0.30f); style = Paint.Style.FILL }
        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = strokeW
            strokeJoin = Paint.Join.ROUND
        }

        for (i in 0 until petalCount) {
            val a = baseAngle + i * (2.0 * PI / petalCount)
            val px = cx + (cos(a) * petalDist).toFloat()
            val py = cy + (sin(a) * petalDist).toFloat()
            canvas.drawCircle(px, py, petalR, fillPaint)
            canvas.drawCircle(px, py, petalR, tintPaint)
            canvas.drawCircle(px, py, petalR, strokePaint)
        }

        val centerR = s * 0.20f
        canvas.drawCircle(cx, cy, centerR, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#FFF3B0") })
        canvas.drawCircle(cx, cy, centerR, strokePaint)

        drawMiniFace(canvas, cx, cy, centerR, outline, accent, expr)
        drawExpressionFlair(canvas, s, accent, outline, expr)
    }

    private fun drawPetal(
        canvas: Canvas,
        s: Float,
        accent: Int,
        isDark: Boolean,
        expr: Expression,
    ) {
        val outline = if (isDark) Color.parseColor("#284220") else Color.parseColor("#365314")
        val leafLight = if (isDark) Color.parseColor("#D9F99D") else Color.parseColor("#ECFCCB")
        val leafMid = withAlpha(accent, 0.65f)
        val strokeW = (s * 0.036f).coerceIn(1.8f, 4.2f)

        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = strokeW
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }

        // Stem
        val stem = Path().apply {
            moveTo(s * 0.50f, s * 0.90f)
            quadTo(s * 0.48f, s * 0.66f, s * 0.52f, s * 0.46f)
        }
        canvas.drawPath(stem, strokePaint)

        // Side leaf
        val sideLeaf = Path().apply {
            moveTo(s * 0.49f, s * 0.72f)
            cubicTo(s * 0.24f, s * 0.74f, s * 0.14f, s * 0.54f, s * 0.18f, s * 0.42f)
            cubicTo(s * 0.34f, s * 0.44f, s * 0.46f, s * 0.54f, s * 0.49f, s * 0.72f)
            close()
        }
        canvas.drawPath(sideLeaf, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = leafMid })
        canvas.drawPath(sideLeaf, strokePaint)

        // Main plump leaf
        val mainLeaf = Path().apply {
            moveTo(s * 0.50f, s * 0.66f)
            cubicTo(s * 0.30f, s * 0.46f, s * 0.36f, s * 0.14f, s * 0.74f, s * 0.12f)
            cubicTo(s * 0.90f, s * 0.38f, s * 0.78f, s * 0.68f, s * 0.50f, s * 0.66f)
            close()
        }
        canvas.drawPath(mainLeaf, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = leafLight })
        canvas.drawPath(mainLeaf, strokePaint)

        // Dewdrop accent
        if (expr == Expression.SLEEPY || expr == Expression.DREAMY || expr == Expression.CURIOUS) {
            val dewStroke = Paint(strokePaint).apply { strokeWidth = strokeW * 0.65f }
            canvas.drawCircle(s * 0.28f, s * 0.24f, s * 0.055f, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.parseColor("#BAE6FD"), 0.85f) })
            canvas.drawCircle(s * 0.28f, s * 0.24f, s * 0.055f, dewStroke)
        }

        drawMiniFace(canvas, s * 0.61f, s * 0.41f, s * 0.22f, outline, Color.parseColor("#FF8FAB"), expr)
        drawExpressionFlair(canvas, s, accent, outline, expr)
    }

    private fun drawChibiFace(
        canvas: Canvas,
        s: Float,
        outline: Int,
        accent: Int,
        eyeY: Float,
        noseColor: Int,
        catMouth: Boolean,
        expr: Expression,
    ) {
        val eyeStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = (s * 0.044f).coerceIn(2f, 4.8f)
            strokeCap = Paint.Cap.ROUND
        }
        val eyeFill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = outline; style = Paint.Style.FILL }
        val sparkle = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE; style = Paint.Style.FILL }

        val eyeR = s * 0.052f
        val leftX = s * 0.36f
        val rightX = s * 0.64f
        val ey = s * eyeY

        fun dotEye(cx: Float, cy: Float, r: Float) {
            canvas.drawCircle(cx, cy, r, eyeFill)
            canvas.drawCircle(cx - r * 0.28f, cy - r * 0.30f, r * 0.36f, sparkle)
        }

        fun happyArc(cx: Float, cy: Float) {
            val arc = Path().apply {
                moveTo(cx - s * 0.06f, cy + s * 0.01f)
                quadTo(cx, cy - s * 0.08f, cx + s * 0.06f, cy + s * 0.01f)
            }
            canvas.drawPath(arc, eyeStroke)
        }

        fun sleepyArc(cx: Float, cy: Float) {
            val arc = Path().apply {
                moveTo(cx - s * 0.055f, cy - s * 0.01f)
                quadTo(cx, cy + s * 0.055f, cx + s * 0.055f, cy - s * 0.01f)
            }
            canvas.drawPath(arc, eyeStroke)
        }

        when (expr) {
            Expression.HAPPY, Expression.PLAYFUL -> {
                happyArc(leftX, ey); happyArc(rightX, ey)
            }
            Expression.SLEEPY -> {
                sleepyArc(leftX, ey + s * 0.01f); sleepyArc(rightX, ey + s * 0.01f)
            }
            Expression.PROUD -> {
                dotEye(leftX, ey, eyeR); happyArc(rightX, ey)
            }
            Expression.CURIOUS -> {
                dotEye(leftX, ey, eyeR * 1.12f); dotEye(rightX, ey, eyeR * 1.12f)
            }
            Expression.DREAMY -> {
                dotEye(leftX, ey - s * 0.02f, eyeR * 0.96f); dotEye(rightX, ey - s * 0.02f, eyeR * 0.96f)
            }
            Expression.FOCUSED, Expression.PEEKING, Expression.CALM, Expression.BRIGHT, Expression.SERENE -> {
                dotEye(leftX, ey, eyeR); dotEye(rightX, ey, eyeR)
            }
            Expression.GROOVY -> {
                happyArc(leftX, ey); happyArc(rightX, ey)
            }
            Expression.COZY -> {
                sleepyArc(leftX, ey + s * 0.01f); sleepyArc(rightX, ey + s * 0.01f)
            }
            Expression.VIBING -> {
                happyArc(leftX, ey); dotEye(rightX, ey, eyeR)
            }
        }

        if (catMouth) {
            val nose = Path().apply {
                moveTo(s * 0.50f, s * (eyeY + 0.09f))
                lineTo(s * 0.468f, s * (eyeY + 0.045f))
                quadTo(s * 0.50f, s * (eyeY + 0.03f), s * 0.532f, s * (eyeY + 0.045f))
                close()
            }
            canvas.drawPath(nose, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = noseColor })
        }

        val mouthPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = (s * 0.032f).coerceIn(1.6f, 3.8f)
            strokeCap = Paint.Cap.ROUND
        }
        val my = s * (eyeY + 0.115f)
        when {
            expr == Expression.PLAYFUL -> {
                val open = Path().apply {
                    moveTo(s * 0.44f, my - s * 0.01f)
                    quadTo(s * 0.50f, my + s * 0.08f, s * 0.56f, my - s * 0.01f)
                    close()
                }
                canvas.drawPath(open, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(noseColor, 0.85f) })
                canvas.drawPath(open, mouthPaint)
            }
            expr == Expression.CURIOUS -> {
                canvas.drawCircle(s * 0.50f, my + s * 0.015f, s * 0.026f, mouthPaint)
            }
            catMouth -> {
                val wMouth = Path().apply {
                    moveTo(s * 0.425f, my)
                    quadTo(s * 0.462f, my + s * 0.055f, s * 0.50f, my - s * 0.008f)
                    quadTo(s * 0.538f, my + s * 0.055f, s * 0.575f, my)
                }
                canvas.drawPath(wMouth, mouthPaint)
            }
            else -> {
                val smile = Path().apply {
                    moveTo(s * 0.445f, my - s * 0.005f)
                    quadTo(s * 0.50f, my + s * 0.05f, s * 0.555f, my - s * 0.005f)
                }
                canvas.drawPath(smile, mouthPaint)
            }
        }
    }

    private fun drawMiniFace(
        canvas: Canvas,
        cx: Float,
        cy: Float,
        r: Float,
        outline: Int,
        blushColor: Int,
        expr: Expression,
    ) {
        val eyePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = outline; style = Paint.Style.FILL }
        val stroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = outline
            style = Paint.Style.STROKE
            strokeWidth = (r * 0.16f).coerceIn(1.5f, 3.2f)
            strokeCap = Paint.Cap.ROUND
        }
        val blush = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(blushColor, 0.42f) }
        val ex = r * 0.36f
        val ey = -r * 0.08f

        canvas.drawCircle(cx - r * 0.52f, cy + r * 0.14f, r * 0.16f, blush)
        canvas.drawCircle(cx + r * 0.52f, cy + r * 0.14f, r * 0.16f, blush)

        when (expr) {
            Expression.HAPPY, Expression.PLAYFUL -> {
                val l = Path().apply { moveTo(cx - ex - r * 0.15f, cy + ey + r * 0.06f); quadTo(cx - ex, cy + ey - r * 0.16f, cx - ex + r * 0.15f, cy + ey + r * 0.06f) }
                val rt = Path().apply { moveTo(cx + ex - r * 0.15f, cy + ey + r * 0.06f); quadTo(cx + ex, cy + ey - r * 0.16f, cx + ex + r * 0.15f, cy + ey + r * 0.06f) }
                canvas.drawPath(l, stroke); canvas.drawPath(rt, stroke)
            }
            Expression.SLEEPY -> {
                val l = Path().apply { moveTo(cx - ex - r * 0.14f, cy + ey); quadTo(cx - ex, cy + ey + r * 0.14f, cx - ex + r * 0.14f, cy + ey) }
                val rt = Path().apply { moveTo(cx + ex - r * 0.14f, cy + ey); quadTo(cx + ex, cy + ey + r * 0.14f, cx + ex + r * 0.14f, cy + ey) }
                canvas.drawPath(l, stroke); canvas.drawPath(rt, stroke)
            }
            Expression.PROUD -> {
                canvas.drawCircle(cx - ex, cy + ey, r * 0.13f, eyePaint)
                val rt = Path().apply { moveTo(cx + ex - r * 0.14f, cy + ey + r * 0.05f); quadTo(cx + ex, cy + ey - r * 0.15f, cx + ex + r * 0.14f, cy + ey + r * 0.05f) }
                canvas.drawPath(rt, stroke)
            }
            else -> {
                canvas.drawCircle(cx - ex, cy + ey, r * 0.13f, eyePaint)
                canvas.drawCircle(cx + ex, cy + ey, r * 0.13f, eyePaint)
            }
        }

        val smile = Path().apply {
            moveTo(cx - r * 0.16f, cy + r * 0.22f)
            quadTo(cx, cy + r * 0.36f, cx + r * 0.16f, cy + r * 0.22f)
        }
        canvas.drawPath(smile, stroke)
    }

    private fun drawExpressionFlair(
        canvas: Canvas,
        s: Float,
        accent: Int,
        outline: Int,
        expr: Expression,
    ) {
        when (expr) {
            Expression.PROUD -> {
                val cx = s * 0.87f
                val cy = s * 0.18f
                val r = s * 0.085f
                val star = Path().apply {
                    moveTo(cx, cy - r)
                    quadTo(cx + r * 0.15f, cy - r * 0.15f, cx + r, cy)
                    quadTo(cx + r * 0.15f, cy + r * 0.15f, cx, cy + r)
                    quadTo(cx - r * 0.15f, cy + r * 0.15f, cx - r, cy)
                    quadTo(cx - r * 0.15f, cy - r * 0.15f, cx, cy - r)
                    close()
                }
                canvas.drawPath(star, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = accent })
            }
            Expression.DREAMY -> {
                val cx = s * 0.86f
                val cy = s * 0.18f
                val r = s * 0.075f
                val heart = Path().apply {
                    moveTo(cx, cy + r * 0.7f)
                    cubicTo(cx - r * 1.1f, cy + r * 0.1f, cx - r * 1.1f, cy - r * 0.9f, cx, cy - r * 0.25f)
                    cubicTo(cx + r * 1.1f, cy - r * 0.9f, cx + r * 1.1f, cy + r * 0.1f, cx, cy + r * 0.7f)
                    close()
                }
                canvas.drawPath(heart, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.parseColor("#FF6B9D"), 0.85f) })
            }
            Expression.SLEEPY -> {
                val zPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = withAlpha(outline, 0.55f)
                    style = Paint.Style.STROKE
                    strokeWidth = (s * 0.024f).coerceIn(1.2f, 2.8f)
                    strokeCap = Paint.Cap.ROUND
                    strokeJoin = Paint.Join.ROUND
                }
                val z = Path().apply {
                    moveTo(s * 0.80f, s * 0.12f)
                    lineTo(s * 0.90f, s * 0.12f)
                    lineTo(s * 0.80f, s * 0.22f)
                    lineTo(s * 0.90f, s * 0.22f)
                }
                canvas.drawPath(z, zPaint)
            }
            else -> Unit
        }
    }
}
