package com.perdidev.hihuu

import android.content.SharedPreferences
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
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
    const val DEFAULT_MASCOT_KEY = "hihuu_default_mascot_enabled"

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
        val preset = if (!direct.isNullOrEmpty()) direct else snapshot.config.themePreset.trim().lowercase()
        if (hasMascot(preset)) return preset
        val showDefault = prefs.getBoolean(DEFAULT_MASCOT_KEY, false)
        return if (showDefault) "dino" else preset
    }

    fun hasMascot(themePreset: String?): Boolean {
        val id = themePreset?.trim()?.lowercase() ?: return false
        return id == "dino" || id == "neko" || id == "mochi" || id == "bloom" || id == "petal"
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
            "dino" -> drawDino(canvas, size, accentColor, useLightText, slot.expression)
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

    private fun drawDino(
        canvas: Canvas,
        s: Float,
        accent: Int,
        isDark: Boolean,
        expr: Expression,
    ) {
        fun drawSparkleStar(cx: Float, cy: Float, r: Float, paint: Paint) {
            val inner = r * 0.28f
            val p = Path().apply {
                moveTo(cx, cy - r)
                quadTo(cx, cy - inner, cx + r, cy)
                quadTo(cx, cy + inner, cx, cy + r)
                quadTo(cx, cy + inner, cx - r, cy)
                quadTo(cx, cy - inner, cx, cy - r)
                close()
            }
            canvas.drawPath(p, paint)
        }

        // 1. Short tail curving out on lower-left
        val tail = Path().apply {
            moveTo(s * 0.30f, s * 0.72f)
            quadTo(s * 0.18f, s * 0.74f, s * 0.15f, s * 0.78f)
            quadTo(s * 0.14f, s * 0.85f, s * 0.29f, s * 0.865f)
            close()
        }
        val tailPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                s * 0.15f, s * 0.72f, s * 0.30f, s * 0.87f,
                intArrayOf(Color.parseColor("#C5EB2F"), Color.parseColor("#72C61E"), Color.parseColor("#3E8C14")),
                floatArrayOf(0f, 0.5f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawPath(tail, tailPaint)

        // 2. Signature 4 colorful rounded dorsal spikes (red, yellow, light pink, hot pink)
        data class SpikeSpec(val cx: Float, val cy: Float, val r: Float, val c0: String, val c1: String, val c2: String)
        val spikes = listOf(
            SpikeSpec(0.425f, 0.255f, 0.062f, "#FF6B5B", "#E92820", "#B31410"),
            SpikeSpec(0.352f, 0.312f, 0.056f, "#FFF282", "#FFD52E", "#D99A00"),
            SpikeSpec(0.302f, 0.402f, 0.058f, "#FFC1D9", "#FF8CB6", "#D95384"),
            SpikeSpec(0.296f, 0.505f, 0.055f, "#FF91B6", "#F64D87", "#C2255C"),
        )
        val glossPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.WHITE, 0.36f) }
        for (sp in spikes) {
            val cx = s * sp.cx
            val cy = s * sp.cy
            val r = s * sp.r
            val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    cx - r * 0.38f, cy - r * 0.42f, r * 1.45f,
                    intArrayOf(Color.parseColor(sp.c0), Color.parseColor(sp.c1), Color.parseColor(sp.c2)),
                    floatArrayOf(0f, 0.55f, 1f),
                    Shader.TileMode.CLAMP,
                )
            }
            canvas.drawCircle(cx, cy, r, p)
            canvas.drawOval(
                RectF(cx - r * 0.51f, cy - r * 0.43f, cx - r * 0.05f, cy - r * 0.17f),
                glossPaint,
            )
        }

        // 3. Chubby feet
        fun drawFoot(cxFrac: Float) {
            val cx = s * cxFrac
            val cy = s * 0.905f
            val rx = s * 0.0825f
            val ry = s * 0.046f
            val rect = RectF(cx - rx, cy - ry, cx + rx, cy + ry)
            val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    cx - rx * 0.3f, cy - ry * 0.4f, rx * 1.6f,
                    intArrayOf(Color.parseColor("#9EE026"), Color.parseColor("#5FB81B"), Color.parseColor("#2E7A12")),
                    floatArrayOf(0f, 0.55f, 1f),
                    Shader.TileMode.CLAMP,
                )
            }
            canvas.drawRoundRect(rect, s * 0.045f, s * 0.045f, p)
        }
        drawFoot(0.37f)
        drawFoot(0.63f)

        // 4. Chubby pear-shaped torso
        val body = Path().apply {
            moveTo(s * 0.31f, s * 0.55f)
            cubicTo(s * 0.21f, s * 0.64f, s * 0.22f, s * 0.88f, s * 0.38f, s * 0.91f)
            quadTo(s * 0.50f, s * 0.925f, s * 0.62f, s * 0.91f)
            cubicTo(s * 0.78f, s * 0.88f, s * 0.79f, s * 0.64f, s * 0.69f, s * 0.55f)
            close()
        }
        val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                s * 0.39f, s * 0.68f, s * 0.32f,
                intArrayOf(
                    Color.parseColor("#C2EA30"),
                    Color.parseColor("#72C820"),
                    Color.parseColor("#429816"),
                    Color.parseColor("#286E10"),
                ),
                floatArrayOf(0f, 0.42f, 0.78f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawPath(body, bodyPaint)

        // 5. Creamy white belly patch + chin shadow
        val bellyRect = RectF(s * 0.3175f, s * 0.5725f, s * 0.6825f, s * 0.8775f)
        val bellyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                s * 0.46f, s * 0.695f, s * 0.20f,
                intArrayOf(Color.WHITE, Color.parseColor("#F3F4EE"), Color.parseColor("#DDE0D5")),
                floatArrayOf(0f, 0.70f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawOval(bellyRect, bellyPaint)
        canvas.save()
        canvas.clipPath(Path().apply { addOval(bellyRect, Path.Direction.CW) })
        canvas.drawOval(
            RectF(s * 0.30f, s * 0.535f, s * 0.70f, s * 0.615f),
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.parseColor("#2B5E10"), 0.16f) },
        )
        canvas.restore()

        // 6. Stubby rounded arms
        fun drawArm(cxFrac: Float, cyFrac: Float, angleDeg: Float) {
            canvas.save()
            canvas.translate(s * cxFrac, s * cyFrac)
            canvas.rotate(angleDeg)
            val rect = RectF(-s * 0.0775f, -s * 0.056f, s * 0.0775f, s * 0.056f)
            val p = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    -s * 0.025f, -s * 0.025f, s * 0.11f,
                    intArrayOf(Color.parseColor("#CAEE36"), Color.parseColor("#72C820"), Color.parseColor("#398713")),
                    floatArrayOf(0f, 0.55f, 1f),
                    Shader.TileMode.CLAMP,
                )
            }
            canvas.drawOval(rect, p)
            canvas.restore()
        }
        drawArm(0.245f, 0.635f, -26f)
        drawArm(0.755f, 0.635f, 26f)

        // 7. Red-and-white striped party hat + 3-strand orange tassel
        val tipX = s * 0.49f
        val tipY = s * 0.085f
        val baseLeftX = s * 0.44f
        val baseRightX = s * 0.59f
        val baseY = s * 0.275f
        val hatPath = Path().apply {
            moveTo(tipX, tipY)
            quadTo((tipX + baseRightX) * 0.5f + s * 0.008f, (tipY + baseY) * 0.5f, baseRightX, baseY)
            quadTo((baseLeftX + baseRightX) * 0.5f, baseY - s * 0.024f, baseLeftX, baseY)
            quadTo((tipX + baseLeftX) * 0.5f - s * 0.008f, (tipY + baseY) * 0.5f, tipX, tipY)
            close()
        }
        val hatBounds = RectF()
        hatPath.computeBounds(hatBounds, true)
        canvas.save()
        canvas.clipPath(hatPath)
        canvas.drawRect(hatBounds, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE })
        val redPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#E8261E") }
        val hatH = hatBounds.height()
        val bands = listOf(0.00f to 0.14f, 0.24f to 0.42f, 0.56f to 0.74f, 0.86f to 1.04f)
        for ((tF, bF) in bands) {
            val yTop = hatBounds.top + hatH * tF
            val yBot = hatBounds.top + hatH * bF
            val curve = s * 0.024f
            val stripe = Path().apply {
                moveTo(hatBounds.left - 4f, yTop)
                quadTo(hatBounds.centerX(), yTop - curve, hatBounds.right + 4f, yTop)
                lineTo(hatBounds.right + 4f, yBot)
                quadTo(hatBounds.centerX(), yBot - curve, hatBounds.left - 4f, yBot)
                close()
            }
            canvas.drawPath(stripe, redPaint)
        }
        canvas.drawRect(
            hatBounds,
            Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = LinearGradient(
                    hatBounds.left, hatBounds.centerY(), hatBounds.right, hatBounds.centerY(),
                    intArrayOf(withAlpha(Color.WHITE, 0.22f), Color.TRANSPARENT, withAlpha(Color.BLACK, 0.22f)),
                    floatArrayOf(0f, 0.48f, 1f),
                    Shader.TileMode.CLAMP,
                )
            },
        )
        canvas.restore()

        val strandW = (s * 0.028f).coerceIn(2f, 6f)
        val tasselPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = strandW
            strokeCap = Paint.Cap.ROUND
            color = Color.parseColor("#FF851A")
        }
        fun drawStrand(cx: Float, cy: Float, ex: Float, ey: Float) {
            val p = Path().apply {
                moveTo(tipX, tipY + s * 0.006f)
                quadTo(cx, cy, ex, ey)
            }
            canvas.drawPath(p, tasselPaint)
        }
        drawStrand(tipX - s * 0.06f, tipY - s * 0.004f, tipX - s * 0.115f, tipY + s * 0.036f)
        drawStrand(tipX - s * 0.055f, tipY + s * 0.026f, tipX - s * 0.110f, tipY + s * 0.088f)
        drawStrand(tipX - s * 0.032f, tipY + s * 0.044f, tipX - s * 0.066f, tipY + s * 0.106f)
        canvas.drawCircle(
            tipX - s * 0.006f, tipY + s * 0.006f, strandW * 0.62f,
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#FF6818") },
        )

        // 8. Large chubby rounded head
        val hcx = s * 0.51f
        val hcy = s * 0.425f
        val hw = s * 0.455f
        val hh = s * 0.345f
        val headPath = Path().apply {
            moveTo(hcx - hw * 0.49f, hcy + hh * 0.10f)
            cubicTo(hcx - hw * 0.50f, hcy - hh * 0.34f, hcx - hw * 0.26f, hcy - hh * 0.52f, hcx, hcy - hh * 0.52f)
            cubicTo(hcx + hw * 0.26f, hcy - hh * 0.52f, hcx + hw * 0.50f, hcy - hh * 0.34f, hcx + hw * 0.49f, hcy + hh * 0.10f)
            cubicTo(hcx + hw * 0.48f, hcy + hh * 0.46f, hcx + hw * 0.24f, hcy + hh * 0.51f, hcx, hcy + hh * 0.51f)
            cubicTo(hcx - hw * 0.24f, hcy + hh * 0.51f, hcx - hw * 0.48f, hcy + hh * 0.46f, hcx - hw * 0.49f, hcy + hh * 0.10f)
            close()
        }
        val headPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = RadialGradient(
                hcx - hw * 0.18f, hcy - hh * 0.18f, hw * 0.62f,
                intArrayOf(
                    Color.parseColor("#C8EE32"),
                    Color.parseColor("#83D422"),
                    Color.parseColor("#4CA818"),
                    Color.parseColor("#2B7511"),
                ),
                floatArrayOf(0f, 0.38f, 0.76f, 1f),
                Shader.TileMode.CLAMP,
            )
        }
        canvas.drawPath(headPath, headPaint)

        // Subtle forehead sheen
        canvas.save()
        canvas.translate(hcx - hw * 0.18f, hcy - hh * 0.27f)
        canvas.rotate(-24f)
        canvas.drawOval(
            RectF(-hw * 0.11f, -hh * 0.05f, hw * 0.11f, hh * 0.05f),
            Paint(Paint.ANTI_ALIAS_FLAG).apply { color = withAlpha(Color.WHITE, 0.22f) },
        )
        canvas.restore()

        // 9. Rosy cheeks
        val blush = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#FF689D") }
        val blushY = hcy + hh * 0.215f
        canvas.drawOval(RectF(hcx - hw * 0.4175f, blushY - hh * 0.049f, hcx - hw * 0.2725f, blushY + hh * 0.049f), blush)
        canvas.drawOval(RectF(hcx + hw * 0.2725f, blushY - hh * 0.049f, hcx + hw * 0.4175f, blushY + hh * 0.049f), blush)

        // 10. Eyes
        val eyeY = hcy + hh * 0.04f
        val leftEx = hcx - hw * 0.275f
        val rightEx = hcx + hw * 0.275f
        val eyeRx = hw * 0.098f
        val eyeRy = hh * 0.126f
        val darkStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#1E2B0D")
            style = Paint.Style.STROKE
            strokeWidth = (hw * 0.038f).coerceIn(2f, 5.5f)
            strokeCap = Paint.Cap.ROUND
        }
        val whiteFill = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.WHITE }

        fun drawSparklingEye(cx: Float, cy: Float, stars: Boolean) {
            val rect = RectF(cx - eyeRx, cy - eyeRy, cx + eyeRx, cy + eyeRy)
            canvas.drawOval(rect, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#141E0A") })
            val iris = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                shader = RadialGradient(
                    cx + eyeRx * 0.15f, cy + eyeRy * 0.45f, eyeRx * 1.1f,
                    intArrayOf(Color.parseColor("#476322"), Color.parseColor("#1D2B0D"), Color.parseColor("#0E1506")),
                    floatArrayOf(0f, 0.55f, 1f),
                    Shader.TileMode.CLAMP,
                )
            }
            val inner = RectF(rect.left + eyeRx * 0.08f, rect.top + eyeRx * 0.08f, rect.right - eyeRx * 0.08f, rect.bottom - eyeRx * 0.08f)
            canvas.drawOval(inner, iris)
            if (stars) {
                drawSparkleStar(cx - eyeRx * 0.16f, cy - eyeRy * 0.22f, eyeRx * 0.44f, whiteFill)
                drawSparkleStar(cx + eyeRx * 0.34f, cy + eyeRy * 0.22f, eyeRx * 0.22f, whiteFill)
            } else {
                canvas.drawOval(
                    RectF(cx - eyeRx * 0.49f, cy - eyeRy * 0.49f, cx + eyeRx * 0.05f, cy - eyeRy * 0.03f),
                    whiteFill,
                )
            }
        }

        fun drawWinkArc(cx: Float, cy: Float) {
            val arc = Path().apply {
                moveTo(cx - eyeRx * 0.92f, cy + eyeRy * 0.16f)
                quadTo(cx, cy - eyeRy * 0.78f, cx + eyeRx * 0.92f, cy + eyeRy * 0.16f)
            }
            canvas.drawPath(arc, darkStroke)
        }

        fun drawSleepyArc(cx: Float, cy: Float) {
            val arc = Path().apply {
                moveTo(cx - eyeRx * 0.85f, cy - eyeRy * 0.08f)
                quadTo(cx, cy + eyeRy * 0.62f, cx + eyeRx * 0.85f, cy - eyeRy * 0.08f)
            }
            canvas.drawPath(arc, darkStroke)
        }

        when (expr) {
            Expression.SLEEPY, Expression.COZY, Expression.SERENE -> {
                drawSleepyArc(leftEx, eyeY)
                drawSleepyArc(rightEx, eyeY)
            }
            Expression.PROUD, Expression.VIBING -> {
                drawWinkArc(leftEx, eyeY)
                drawSparklingEye(rightEx, eyeY, false)
            }
            else -> {
                drawSparklingEye(leftEx, eyeY, true)
                drawSparklingEye(rightEx, eyeY, true)
            }
        }

        // 11. Mouth
        val mTopY = hcy + hh * 0.145f
        val mHalfW = hw * 0.145f
        when (expr) {
            Expression.PLAYFUL, Expression.GROOVY -> {
                val smileStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = Color.parseColor("#4B2111")
                    style = Paint.Style.STROKE
                    strokeWidth = (hw * 0.034f).coerceIn(1.8f, 4.5f)
                    strokeCap = Paint.Cap.ROUND
                }
                val open = Path().apply {
                    moveTo(hcx - mHalfW * 0.85f, mTopY + hh * 0.01f)
                    quadTo(hcx + mHalfW * 0.08f, mTopY + hh * 0.17f, hcx + mHalfW * 0.85f, mTopY + hh * 0.01f)
                    quadTo(hcx, mTopY + hh * 0.07f, hcx - mHalfW * 0.85f, mTopY + hh * 0.01f)
                    close()
                }
                canvas.drawPath(open, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#6B2219") })
                canvas.save()
                canvas.translate(hcx - mHalfW * 0.34f, mTopY + hh * 0.10f)
                canvas.rotate(20f)
                canvas.drawOval(
                    RectF(-mHalfW * 0.35f, -hh * 0.062f, mHalfW * 0.35f, hh * 0.062f),
                    Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#F56C82") },
                )
                canvas.restore()
                val arc = Path().apply {
                    moveTo(hcx - mHalfW * 0.88f, mTopY)
                    quadTo(hcx, mTopY + hh * 0.135f, hcx + mHalfW * 0.88f, mTopY)
                }
                canvas.drawPath(arc, smileStroke)
            }
            Expression.SLEEPY, Expression.COZY, Expression.SERENE, Expression.FOCUSED, Expression.CALM -> {
                val arc = Path().apply {
                    moveTo(hcx - mHalfW * 0.62f, mTopY + hh * 0.03f)
                    quadTo(hcx, mTopY + hh * 0.125f, hcx + mHalfW * 0.62f, mTopY + hh * 0.03f)
                }
                canvas.drawPath(arc, darkStroke)
            }
            else -> {
                val open = Path().apply {
                    moveTo(hcx - mHalfW, mTopY)
                    quadTo(hcx, mTopY + hh * 0.055f, hcx + mHalfW, mTopY)
                    cubicTo(hcx + mHalfW * 0.92f, mTopY + hh * 0.245f, hcx - mHalfW * 0.92f, mTopY + hh * 0.245f, hcx - mHalfW, mTopY)
                    close()
                }
                canvas.drawPath(open, Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#5D1D17") })
                canvas.save()
                canvas.clipPath(open)
                canvas.drawOval(
                    RectF(hcx - mHalfW * 0.74f, mTopY + hh * 0.132f, hcx + mHalfW * 0.74f, mTopY + hh * 0.278f),
                    Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.parseColor("#F67570") },
                )
                canvas.restore()
            }
        }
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
