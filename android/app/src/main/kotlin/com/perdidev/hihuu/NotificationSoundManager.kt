package com.perdidev.hihuu

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.UUID
import kotlin.math.abs

data class CustomSoundRecord(
    val id: String,
    val name: String,
    val fileName: String,
    val sizeBytes: Long,
    val addedAtMillis: Long,
) {
    fun toJson(): JSONObject = JSONObject().apply {
        put("id", id)
        put("name", name)
        put("fileName", fileName)
        put("sizeBytes", sizeBytes)
        put("addedAtMillis", addedAtMillis)
    }

    fun toMap(): Map<String, Any> = mapOf(
        "id" to id,
        "name" to name,
        "fileName" to fileName,
        "sizeBytes" to sizeBytes,
        "addedAtMillis" to addedAtMillis,
    )

    companion object {
        fun fromJson(obj: JSONObject): CustomSoundRecord? {
            val id = obj.optString("id").takeIf { it.isNotEmpty() } ?: return null
            val name = obj.optString("name").ifBlank { "Custom Sound" }
            val fileName = obj.optString("fileName").takeIf { it.isNotEmpty() } ?: return null
            val sizeBytes = obj.optLong("sizeBytes", 0L)
            val addedAtMillis = obj.optLong("addedAtMillis", 0L)
            return CustomSoundRecord(id, name, fileName, sizeBytes, addedAtMillis)
        }
    }
}

/**
 * Central manager for built-in (16) and user-imported notification sounds,
 * per-category default assignments (todo, habit, journal), dynamic Android 8+
 * notification channels, and in-app audio preview playback.
 */
object NotificationSoundManager {
    const val CATEGORY_TODO = "todo"
    const val CATEGORY_HABIT = "habit"
    const val CATEGORY_JOURNAL = "journal"

    const val DEFAULT_TODO_SOUND = "notif_hihuu"
    const val DEFAULT_HABIT_SOUND = "notif_hihuu"
    const val DEFAULT_JOURNAL_SOUND = "notif_hihuu"

    private const val PREFS_NAME = "hihuu_notification_sound_prefs"
    private const val KEY_CUSTOM_SOUNDS = "custom_sounds_json"
    private const val KEY_CATEGORY_PREFIX = "category_sound_"
    private const val CUSTOM_DIR_NAME = "custom_sounds"
    private const val MAX_CUSTOM_SOUND_BYTES = 10L * 1024L * 1024L

    val BUILT_IN_SOUNDS: List<String> = listOf(
        "notif_hihuu",
        "notif_soft_chime",
        "notif_bright_ping",
        "notif_morning_dew",
        "notif_water_drop",
        "notif_crystal_bell",
        "notif_warm_marimba",
        "notif_gentle_pulse",
        "notif_double_chime",
        "notif_focus_ding",
        "notif_zen_bowl",
        "notif_subtle_pop",
        "notif_kalimba_note",
        "notif_sunrise_arc",
        "notif_digital_blip",
        "notif_alert_spark",
    )

    private val BUILT_IN_SET = BUILT_IN_SOUNDS.toSet()

    private val ALLOWED_EXTENSIONS = setOf("wav", "mp3", "ogg", "m4a", "aac", "flac")

    private var previewPlayer: MediaPlayer? = null

    private fun prefs(context: Context) =
        context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

    fun customSoundsDir(context: Context): File {
        val dir = File(context.applicationContext.filesDir, CUSTOM_DIR_NAME)
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    fun defaultSoundForCategory(category: String): String = when (category) {
        CATEGORY_TODO -> DEFAULT_TODO_SOUND
        CATEGORY_HABIT -> DEFAULT_HABIT_SOUND
        CATEGORY_JOURNAL -> DEFAULT_JOURNAL_SOUND
        else -> DEFAULT_TODO_SOUND
    }

    @Synchronized
    fun getCustomSounds(context: Context): List<CustomSoundRecord> {
        val raw = prefs(context).getString(KEY_CUSTOM_SOUNDS, null) ?: return emptyList()
        return try {
            val array = JSONArray(raw)
            val dir = customSoundsDir(context)
            buildList {
                for (i in 0 until array.length()) {
                    val obj = array.optJSONObject(i) ?: continue
                    val record = CustomSoundRecord.fromJson(obj) ?: continue
                    if (File(dir, record.fileName).exists()) {
                        add(record)
                    }
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    @Synchronized
    private fun saveCustomSounds(context: Context, list: List<CustomSoundRecord>) {
        val array = JSONArray()
        list.forEach { array.put(it.toJson()) }
        prefs(context).edit().putString(KEY_CUSTOM_SOUNDS, array.toString()).apply()
    }

    fun getSoundIdForCategory(context: Context, category: String): String {
        val fallback = defaultSoundForCategory(category)
        val saved = prefs(context).getString("$KEY_CATEGORY_PREFIX$category", null)
        if (saved.isNullOrBlank()) return fallback
        if (saved == "system" || saved in BUILT_IN_SET) return saved
        if (getCustomSounds(context).any { it.id == saved }) return saved
        return fallback
    }

    fun setSoundIdForCategory(context: Context, category: String, soundId: String): String {
        val resolved = when {
            soundId == "system" -> "system"
            soundId in BUILT_IN_SET -> soundId
            getCustomSounds(context).any { it.id == soundId } -> soundId
            else -> defaultSoundForCategory(category)
        }
        prefs(context).edit().putString("$KEY_CATEGORY_PREFIX$category", resolved).apply()
        // Recreate channel immediately so the next notification uses the new sound.
        ensureChannelForCategory(context, category)
        return resolved
    }

    fun getAllCategoryAssignments(context: Context): Map<String, String> = mapOf(
        CATEGORY_TODO to getSoundIdForCategory(context, CATEGORY_TODO),
        CATEGORY_HABIT to getSoundIdForCategory(context, CATEGORY_HABIT),
        CATEGORY_JOURNAL to getSoundIdForCategory(context, CATEGORY_JOURNAL),
    )

    fun resolveSoundUri(context: Context, soundId: String): Uri? {
        if (soundId == "system") {
            return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
        if (soundId in BUILT_IN_SET) {
            val resId = context.resources.getIdentifier(soundId, "raw", context.packageName)
            if (resId != 0) {
                return Uri.parse("android.resource://${context.packageName}/$resId")
            }
            return RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        }
        val custom = getCustomSounds(context).firstOrNull { it.id == soundId } ?: return null
        val file = File(customSoundsDir(context), custom.fileName)
        if (!file.exists()) return null
        return try {
            val uri = FileProvider.getUriForFile(
                context.applicationContext,
                "${context.packageName}.fileprovider",
                file,
            )
            // Grant read permission to System UI so NotificationManager can play imported audio.
            try {
                context.grantUriPermission(
                    "com.android.systemui",
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            } catch (_: Exception) {
                // Ignore if package name differs on custom ROMs.
            }
            try {
                context.grantUriPermission(
                    "android",
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION,
                )
            } catch (_: Exception) {
                // Ignore.
            }
            uri
        } catch (_: Exception) {
            null
        }
    }

    fun resolveCategorySoundUri(context: Context, category: String): Uri? {
        val soundId = getSoundIdForCategory(context, category)
        return resolveSoundUri(context, soundId)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
    }

    private fun channelPrefixFor(category: String): String = when (category) {
        CATEGORY_TODO -> "task_alarms_ch_"
        CATEGORY_HABIT -> "habit_reminders_ch_"
        CATEGORY_JOURNAL -> "journal_reminders_ch_"
        else -> "notif_ch_"
    }

    fun channelIdForCategory(context: Context, category: String): String {
        val soundId = getSoundIdForCategory(context, category)
        val hash = abs(soundId.hashCode()).toString(36)
        return "${channelPrefixFor(category)}$hash"
    }

    /**
     * Ensures the Android 8+ NotificationChannel for [category] exists with its
     * currently selected sound, removing obsolete channels for that category.
     */
    fun ensureChannelForCategory(context: Context, category: String): String {
        val channelId = channelIdForCategory(context, category)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return channelId

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val prefix = channelPrefixFor(category)

        // Clean up superseded channels for this category so Android Settings stays tidy.
        nm.notificationChannels
            .filter { it.id.startsWith(prefix) && it.id != channelId }
            .forEach { old ->
                try {
                    nm.deleteNotificationChannel(old.id)
                } catch (_: Exception) {
                    // Ignore if system refuses deletion.
                }
            }

        if (nm.getNotificationChannel(channelId) != null) return channelId

        val (name, desc, usage, vibration) = when (category) {
            CATEGORY_TODO -> ChannelSpec(
                name = "Task Alarms & Reminders",
                desc = "Reminders and alarms for scheduled to-do tasks",
                usage = AudioAttributes.USAGE_ALARM,
                vibration = longArrayOf(0, 400, 200, 400),
            )
            CATEGORY_HABIT -> ChannelSpec(
                name = "Habit Reminders",
                desc = "Daily and scheduled reminders for your habits",
                usage = AudioAttributes.USAGE_NOTIFICATION,
                vibration = longArrayOf(0, 250, 150, 250),
            )
            CATEGORY_JOURNAL -> ChannelSpec(
                name = "Journal Reminders",
                desc = "Daily reflection and journaling reminders",
                usage = AudioAttributes.USAGE_NOTIFICATION,
                vibration = longArrayOf(0, 200, 120, 200),
            )
            else -> ChannelSpec(
                name = "Reminders",
                desc = "General app reminders",
                usage = AudioAttributes.USAGE_NOTIFICATION,
                vibration = longArrayOf(0, 250, 150, 250),
            )
        }

        val soundUri = resolveCategorySoundUri(context, category)
        val audioAttributes = AudioAttributes.Builder()
            .setUsage(usage)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val channel = NotificationChannel(
            channelId,
            name,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = desc
            enableVibration(true)
            vibrationPattern = vibration
            enableLights(true)
            setShowBadge(true)
            setSound(soundUri, audioAttributes)
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        }
        nm.createNotificationChannel(channel)
        return channelId
    }

    private data class ChannelSpec(
        val name: String,
        val desc: String,
        val usage: Int,
        val vibration: LongArray,
    )

    @Synchronized
    fun previewSound(context: Context, soundId: String): Boolean {
        stopPreview()
        val uri = resolveSoundUri(context, soundId)
            ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            ?: return false
        return try {
            val mp = MediaPlayer().apply {
                setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                )
                setDataSource(context.applicationContext, uri)
                setOnCompletionListener { player ->
                    try {
                        player.release()
                    } catch (_: Exception) {
                    }
                    if (previewPlayer === player) {
                        previewPlayer = null
                    }
                }
                setOnErrorListener { player, _, _ ->
                    try {
                        player.release()
                    } catch (_: Exception) {
                    }
                    if (previewPlayer === player) {
                        previewPlayer = null
                    }
                    true
                }
                prepare()
                start()
            }
            previewPlayer = mp
            true
        } catch (_: Exception) {
            stopPreview()
            false
        }
    }

    @Synchronized
    fun stopPreview() {
        previewPlayer?.let { mp ->
            try {
                if (mp.isPlaying) mp.stop()
            } catch (_: Exception) {
            }
            try {
                mp.release()
            } catch (_: Exception) {
            }
        }
        previewPlayer = null
    }

    fun importSoundFromUri(context: Context, sourceUri: Uri): CustomSoundRecord {
        val resolver = context.applicationContext.contentResolver
        var rawDisplayName = "Custom Sound"
        resolver.query(sourceUri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
            if (c.moveToFirst()) {
                val name = c.getString(0)
                if (!name.isNullOrBlank()) rawDisplayName = name
            }
        }

        val mimeType = resolver.getType(sourceUri)?.lowercase().orEmpty()
        val extFromName = rawDisplayName.substringAfterLast('.', "").lowercase()
        val ext = when {
            extFromName in ALLOWED_EXTENSIONS -> extFromName
            mimeType.contains("mpeg") || mimeType.contains("mp3") -> "mp3"
            mimeType.contains("wav") -> "wav"
            mimeType.contains("ogg") -> "ogg"
            mimeType.contains("mp4") || mimeType.contains("m4a") -> "m4a"
            mimeType.contains("aac") -> "aac"
            mimeType.contains("flac") -> "flac"
            else -> "mp3"
        }

        val cleanName = rawDisplayName
            .substringBeforeLast('.')
            .replace('_', ' ')
            .replace('-', ' ')
            .trim()
            .ifBlank { "Custom Sound" }
            .take(48)

        val id = "custom_${UUID.randomUUID().toString().replace("-", "").take(12)}"
        val fileName = "$id.$ext"
        val destFile = File(customSoundsDir(context), fileName)

        var totalBytes = 0L
        resolver.openInputStream(sourceUri)?.use { input ->
            destFile.outputStream().use { output ->
                val buffer = ByteArray(8192)
                while (true) {
                    val read = input.read(buffer)
                    if (read <= 0) break
                    totalBytes += read
                    if (totalBytes > MAX_CUSTOM_SOUND_BYTES) {
                        throw IllegalArgumentException("Audio file exceeds 10 MB limit.")
                    }
                    output.write(buffer, 0, read)
                }
                output.flush()
            }
        } ?: throw IllegalStateException("Could not open selected audio file.")

        if (totalBytes <= 0L) {
            destFile.delete()
            throw IllegalStateException("Selected audio file is empty.")
        }

        val record = CustomSoundRecord(
            id = id,
            name = cleanName,
            fileName = fileName,
            sizeBytes = totalBytes,
            addedAtMillis = System.currentTimeMillis(),
        )
        val updated = getCustomSounds(context) + record
        saveCustomSounds(context, updated)
        return record
    }

    @Synchronized
    fun renameCustomSound(context: Context, soundId: String, newName: String): Boolean {
        val trimmed = newName.trim().take(48)
        if (trimmed.isEmpty()) return false
        val list = getCustomSounds(context)
        var changed = false
        val updated = list.map {
            if (it.id == soundId) {
                changed = true
                it.copy(name = trimmed)
            } else {
                it
            }
        }
        if (changed) saveCustomSounds(context, updated)
        return changed
    }

    @Synchronized
    fun deleteCustomSound(context: Context, soundId: String): Boolean {
        val list = getCustomSounds(context)
        val target = list.firstOrNull { it.id == soundId } ?: return false
        File(customSoundsDir(context), target.fileName).delete()
        saveCustomSounds(context, list.filterNot { it.id == soundId })

        // Reset any category that was using this deleted sound back to its built-in default.
        for (cat in listOf(CATEGORY_TODO, CATEGORY_HABIT, CATEGORY_JOURNAL)) {
            if (getSoundIdForCategory(context, cat) == soundId) {
                setSoundIdForCategory(context, cat, defaultSoundForCategory(cat))
            }
        }
        return true
    }
}
