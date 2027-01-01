package com.perdidev.hihuu

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioTrack
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import java.util.Collections
import java.util.concurrent.Executors
import kotlin.math.PI
import kotlin.math.exp
import kotlin.math.sin

/**
 * Native Android haptic + subtle synthesized UI sound effect player.
 *
 * Uses [VibrationEffect] directly so vibrations remain crisp and distinct
 * even on devices where `View.performHapticFeedback` is muted or too weak.
 */
object HapticFeedbackHelper {
    private const val TAG = "HapticFeedbackHelper"
    private const val SAMPLE_RATE = 24000
    private val audioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val activeTracks = Collections.synchronizedSet(mutableSetOf<AudioTrack>())

    private fun getVibrator(context: Context): Vibrator? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val manager = context.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
            manager?.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            context.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
        }
    }

    fun hasVibrator(context: Context): Boolean {
        return getVibrator(context)?.hasVibrator() == true
    }

    fun play(
        context: Context,
        pattern: String,
        intensity: String,
        vibrate: Boolean,
        sound: Boolean,
    ) {
        if (pattern == "none") return

        if (vibrate) {
            playVibration(context, pattern, intensity)
        }
        if (sound) {
            val appCtx = context.applicationContext
            audioExecutor.execute {
                playSound(appCtx, pattern, intensity)
            }
        }
    }

    private fun intensityScale(intensity: String): Double = when (intensity) {
        "light" -> 0.55
        "heavy" -> 1.0
        else -> 0.8
    }

    private fun amp(base: Int, scale: Double): Int {
        return (base * scale).toInt().coerceIn(25, 255)
    }

    private fun playVibration(context: Context, pattern: String, intensity: String) {
        val vibrator = getVibrator(context) ?: return
        if (!vibrator.hasVibrator()) return

        val scale = intensityScale(intensity)
        val hasAmp = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = when (pattern) {
                    "swipe" -> {
                        val timings = longArrayOf(0L, 14L, 16L, 22L)
                        if (hasAmp) {
                            VibrationEffect.createWaveform(
                                timings,
                                intArrayOf(0, amp(75, scale), 0, amp(135, scale)),
                                -1,
                            )
                        } else {
                            VibrationEffect.createOneShot(24L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "selectionClick" -> {
                        if (hasAmp) {
                            VibrationEffect.createOneShot(18L, amp(120, scale))
                        } else {
                            VibrationEffect.createOneShot(18L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "lightImpact" -> {
                        if (hasAmp) {
                            VibrationEffect.createOneShot(28L, amp(160, scale))
                        } else {
                            VibrationEffect.createOneShot(28L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "mediumImpact" -> {
                        if (hasAmp) {
                            VibrationEffect.createOneShot(42L, amp(210, scale))
                        } else {
                            VibrationEffect.createOneShot(42L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "heavyImpact" -> {
                        if (hasAmp) {
                            VibrationEffect.createOneShot(65L, amp(255, scale))
                        } else {
                            VibrationEffect.createOneShot(65L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "vibrate" -> {
                        if (hasAmp) {
                            VibrationEffect.createOneShot(90L, amp(200, scale))
                        } else {
                            VibrationEffect.createOneShot(90L, VibrationEffect.DEFAULT_AMPLITUDE)
                        }
                    }

                    "doubleTap" -> {
                        val timings = longArrayOf(0L, 28L, 65L, 28L)
                        if (hasAmp) {
                            VibrationEffect.createWaveform(
                                timings,
                                intArrayOf(0, amp(175, scale), 0, amp(175, scale)),
                                -1,
                            )
                        } else {
                            VibrationEffect.createWaveform(timings, -1)
                        }
                    }

                    "success" -> {
                        val timings = longArrayOf(0L, 26L, 70L, 48L)
                        if (hasAmp) {
                            VibrationEffect.createWaveform(
                                timings,
                                intArrayOf(0, amp(140, scale), 0, amp(230, scale)),
                                -1,
                            )
                        } else {
                            VibrationEffect.createWaveform(timings, -1)
                        }
                    }

                    "warning" -> {
                        val timings = longArrayOf(0L, 50L, 85L, 50L)
                        if (hasAmp) {
                            VibrationEffect.createWaveform(
                                timings,
                                intArrayOf(0, amp(220, scale), 0, amp(220, scale)),
                                -1,
                            )
                        } else {
                            VibrationEffect.createWaveform(timings, -1)
                        }
                    }

                    "error" -> {
                        val timings = longArrayOf(0L, 65L, 60L, 45L, 60L, 35L)
                        if (hasAmp) {
                            VibrationEffect.createWaveform(
                                timings,
                                intArrayOf(
                                    0,
                                    amp(255, scale),
                                    0,
                                    amp(200, scale),
                                    0,
                                    amp(140, scale),
                                ),
                                -1,
                            )
                        } else {
                            VibrationEffect.createWaveform(timings, -1)
                        }
                    }

                    else -> VibrationEffect.createOneShot(25L, VibrationEffect.DEFAULT_AMPLITUDE)
                }

                val attrs = AudioAttributes.Builder()
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                    .build()
                @Suppress("DEPRECATION")
                vibrator.vibrate(effect, attrs)
            } else {
                @Suppress("DEPRECATION")
                when (pattern) {
                    "swipe" -> vibrator.vibrate(24L)
                    "doubleTap" -> vibrator.vibrate(longArrayOf(0L, 28L, 65L, 28L), -1)
                    "success" -> vibrator.vibrate(longArrayOf(0L, 26L, 70L, 48L), -1)
                    "warning" -> vibrator.vibrate(longArrayOf(0L, 50L, 85L, 50L), -1)
                    "error" -> vibrator.vibrate(longArrayOf(0L, 65L, 60L, 45L, 60L, 35L), -1)
                    "heavyImpact" -> vibrator.vibrate(65L)
                    "vibrate" -> vibrator.vibrate(90L)
                    "mediumImpact" -> vibrator.vibrate(42L)
                    else -> vibrator.vibrate(22L)
                }
            }
        } catch (_: Throwable) {
            // Never crash on devices with restricted vibrator hardware.
        }
    }

    private data class ToneSegment(
        val startMs: Int,
        val durationMs: Int,
        val freqStartHz: Double,
        val freqEndHz: Double,
        val gain: Double,
        val decay: Double = 6.0,
    )

    private fun segmentsFor(pattern: String): Pair<Int, List<ToneSegment>> = when (pattern) {
        // Speaker-friendly warm frequencies with subtle 2nd harmonic for clarity.
        "swipe" -> 105 to listOf(
            ToneSegment(0, 95, 380.0, 760.0, 0.62, decay = 3.2),
        )

        "selectionClick" -> 42 to listOf(
            ToneSegment(0, 32, 1150.0, 820.0, 0.56, decay = 8.0),
        )

        "lightImpact" -> 58 to listOf(
            ToneSegment(0, 48, 520.0, 300.0, 0.64, decay = 6.2),
        )

        "mediumImpact" -> 76 to listOf(
            ToneSegment(0, 64, 420.0, 210.0, 0.74, decay = 5.4),
        )

        "heavyImpact" -> 102 to listOf(
            ToneSegment(0, 90, 280.0, 130.0, 0.85, decay = 4.6),
        )

        "vibrate" -> 112 to listOf(
            ToneSegment(0, 98, 220.0, 185.0, 0.66, decay = 3.0),
        )

        "doubleTap" -> 155 to listOf(
            ToneSegment(0, 40, 680.0, 500.0, 0.62, decay = 7.0),
            ToneSegment(76, 42, 820.0, 600.0, 0.68, decay = 7.0),
        )

        "success" -> 225 to listOf(
            ToneSegment(0, 78, 587.33, 587.33, 0.66, decay = 4.4), // D5
            ToneSegment(75, 135, 880.0, 880.0, 0.76, decay = 3.6), // A5
        )

        "warning" -> 225 to listOf(
            ToneSegment(0, 74, 494.0, 460.0, 0.72, decay = 4.4),
            ToneSegment(110, 88, 440.0, 392.0, 0.72, decay = 4.4),
        )

        "error" -> 270 to listOf(
            ToneSegment(0, 66, 360.0, 290.0, 0.78, decay = 4.2),
            ToneSegment(80, 66, 280.0, 220.0, 0.74, decay = 4.2),
            ToneSegment(160, 88, 210.0, 150.0, 0.70, decay = 3.8),
        )

        else -> 44 to listOf(
            ToneSegment(0, 34, 780.0, 560.0, 0.56, decay = 7.5),
        )
    }

    private fun playSound(
        context: Context,
        pattern: String,
        intensity: String,
    ) {
        try {
            val scale = when (intensity) {
                "light" -> 0.68
                "heavy" -> 1.0
                else -> 0.88
            }
            val (totalMs, segments) = segmentsFor(pattern)
            val totalSamples = (SAMPLE_RATE * totalMs) / 1000
            val pcm = ShortArray(totalSamples)

            for (seg in segments) {
                val startSample = (SAMPLE_RATE * seg.startMs) / 1000
                val segSamples = (SAMPLE_RATE * seg.durationMs) / 1000
                if (segSamples <= 0) continue

                var phase = 0.0
                val attackSamples = (SAMPLE_RATE * 0.003).coerceAtLeast(1.0)
                for (i in 0 until segSamples) {
                    val idx = startSample + i
                    if (idx >= totalSamples) break
                    val t = i.toDouble() / segSamples.toDouble()
                    // Smooth cosine ease for clean pitch glide.
                    val ease = (1.0 - kotlin.math.cos(PI * t)) * 0.5
                    val freq = seg.freqStartHz + (seg.freqEndHz - seg.freqStartHz) * ease
                    phase += 2.0 * PI * freq / SAMPLE_RATE

                    val attack = (i / attackSamples).coerceAtMost(1.0)
                    val envelope = attack * exp(-seg.decay * t) * sin(PI * (1.0 - t * 0.06))

                    // Blend fundamental + gentle 2nd harmonic so tiny phone speakers sound clear and full.
                    val wave = 0.76 * sin(phase) + 0.24 * sin(phase * 2.0)
                    val sample = wave * envelope * seg.gain * scale * Short.MAX_VALUE
                    val mixed = pcm[idx] + sample.toInt()
                    pcm[idx] = mixed.coerceIn(Short.MIN_VALUE.toInt(), Short.MAX_VALUE.toInt()).toShort()
                }
            }

            val audioTrack = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(SAMPLE_RATE)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                        .build()
                )
                .setBufferSizeInBytes(pcm.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()

            val written = audioTrack.write(pcm, 0, pcm.size)
            if (written <= 0) {
                Log.w(TAG, "AudioTrack.write returned $written for pattern=$pattern")
                audioTrack.release()
                return
            }

            // Keep a strong reference so GC cannot release the track mid-playback.
            activeTracks.add(audioTrack)
            audioTrack.play()
            mainHandler.postDelayed(
                {
                    activeTracks.remove(audioTrack)
                    try {
                        audioTrack.stop()
                    } catch (_: Throwable) {
                    }
                    try {
                        audioTrack.release()
                    } catch (_: Throwable) {
                    }
                },
                totalMs + 220L,
            )
        } catch (t: Throwable) {
            Log.w(TAG, "playSound failed for pattern=$pattern", t)
        }
    }
}
