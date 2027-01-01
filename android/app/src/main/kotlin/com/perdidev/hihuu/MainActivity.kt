package com.perdidev.hihuu

import android.Manifest
import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val ALARM_CHANNEL = "com.perdidev.hihuu/alarms"
        private const val HABIT_REMINDER_CHANNEL = "com.perdidev.hihuu/habit_reminders"
        private const val FOCUS_TIMER_CHANNEL = "com.perdidev.hihuu/focus_timer"
        private const val FOCUS_SHIELD_CHANNEL = "com.perdidev.hihuu/focus_shield"
        private const val ICON_CHANNEL = "com.perdidev.hihuu/app_icon"
        private const val URL_CHANNEL = "com.perdidev.hihuu/url"
        private const val BACKUP_FILE_CHANNEL = "com.perdidev.hihuu/backup_file"
        private const val SOUND_CHANNEL = "com.perdidev.hihuu/notification_sounds"
        private const val HAPTIC_CHANNEL = "com.perdidev.hihuu/haptics"
        private val ALLOWED_URL_SCHEMES = setOf("http", "https", "mailto", "tel")
        private const val REQ_POST_NOTIFICATIONS = 4091
        private const val REQ_CREATE_BACKUP_FILE = 4092
        private const val REQ_OPEN_BACKUP_FILE = 4093
        private const val REQ_PICK_SOUND_FILE = 4094
        private const val MAX_BACKUP_FILE_BYTES = 20L * 1024L * 1024L
        private const val DEFAULT_ICON = "kedip_hitam"
        private val ICON_KEYS = listOf(
            "kedip_hitam",
            "berpikir_krem",
            "tidur_malam",
            "melet_full_kuning",
            "kaget_meteor",
            "ceria_pesta",
            "senang_biru",
            "keren_jempol",
            "melet_closeup_kuning",
        )
    }

    private var pendingNotificationPermissionResult: MethodChannel.Result? = null
    private var pendingSaveBackupResult: MethodChannel.Result? = null
    private var pendingSaveBackupContent: String? = null
    private var pendingOpenBackupResult: MethodChannel.Result? = null
    private var pendingPickSoundResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TaskAlarmScheduler.ensureNotificationChannel(this)
        HabitReminderScheduler.ensureNotificationChannel(this)
        NotificationSoundManager.ensureChannelForCategory(this, NotificationSoundManager.CATEGORY_JOURNAL)
        FocusTimerScheduler.ensureChannels(this)
        FocusShieldService.ensureChannel(this)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HAPTIC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasVibrator" -> {
                        result.success(HapticFeedbackHelper.hasVibrator(this))
                    }

                    "playPattern" -> {
                        val pattern = call.argument<String>("pattern") ?: "selectionClick"
                        val intensity = call.argument<String>("intensity") ?: "medium"
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        val sound = call.argument<Boolean>("sound") ?: true
                        HapticFeedbackHelper.play(
                            context = this,
                            pattern = pattern,
                            intensity = intensity,
                            vibrate = vibrate,
                            sound = sound,
                        )
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ICON_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getCurrentIcon" -> {
                        val active = ICON_KEYS.firstOrNull { key ->
                            val state = packageManager.getComponentEnabledSetting(
                                ComponentName(this, "$packageName.IconAlias_$key")
                            )
                            state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                                (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && key == DEFAULT_ICON)
                        } ?: DEFAULT_ICON
                        result.success(active)
                    }

                    "setIcon" -> {
                        val targetKey = call.argument<String>("iconKey") ?: DEFAULT_ICON
                        if (targetKey !in ICON_KEYS) {
                            result.error("INVALID_ICON", "Unknown icon key: $targetKey", null)
                            return@setMethodCallHandler
                        }
                        ICON_KEYS.forEach { key ->
                            val component = ComponentName(this, "$packageName.IconAlias_$key")
                            val newState = if (key == targetKey) {
                                PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                            } else {
                                PackageManager.COMPONENT_ENABLED_STATE_DISABLED
                            }
                            packageManager.setComponentEnabledSetting(
                                component,
                                newState,
                                PackageManager.DONT_KILL_APP,
                            )
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ALARM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> {
                        result.success(
                            mapOf(
                                "notificationsGranted" to TaskAlarmScheduler.hasNotificationPermission(this),
                                "exactAlarmsGranted" to TaskAlarmScheduler.canScheduleExactAlarms(this),
                            )
                        )
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        if (TaskAlarmScheduler.hasNotificationPermission(this)) {
                            result.success(true)
                            return@setMethodCallHandler
                        }
                        if (pendingNotificationPermissionResult != null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        pendingNotificationPermissionResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                            REQ_POST_NOTIFICATIONS,
                        )
                    }

                    "openExactAlarmSettings" -> {
                        TaskAlarmScheduler.openExactAlarmSettings(this)
                        result.success(true)
                    }

                    "openNotificationSettings" -> {
                        TaskAlarmScheduler.openNotificationSettings(this)
                        result.success(true)
                    }

                    "reconcileAlarms" -> {
                        val rawList = call.argument<List<Map<*, *>>>("alarms") ?: emptyList()
                        val alarms = rawList.mapNotNull { StoredTaskAlarm.fromMap(it) }
                        val count = TaskAlarmScheduler.reconcileAlarms(this, alarms)
                        result.success(count)
                    }

                    "cancelAll" -> {
                        TaskAlarmScheduler.cancelAll(this)
                        result.success(true)
                    }

                    "sendTestNotification" -> {
                        TaskAlarmScheduler.showTestNotification(this)
                        result.success(true)
                    }

                    "drainPendingDoneActions" -> {
                        val actions = TaskAlarmStore.drainPendingDone(this).map {
                            mapOf(
                                "taskId" to it.taskId,
                                "taskListId" to it.taskListId,
                            )
                        }
                        result.success(actions)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, HABIT_REMINDER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "reconcileReminders" -> {
                        val rawList = call.argument<List<Map<*, *>>>("reminders") ?: emptyList()
                        val reminders = rawList.mapNotNull { StoredHabitReminder.fromMap(it) }
                        val count = HabitReminderScheduler.reconcileReminders(this, reminders)
                        result.success(count)
                    }

                    "cancelAll" -> {
                        HabitReminderScheduler.cancelAll(this)
                        result.success(true)
                    }

                    "drainPendingDoneHabitIds" -> {
                        result.success(HabitReminderStore.drainPendingDone(this))
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FOCUS_TIMER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "scheduleFocusTimer" -> {
                        val endAtMillis = call.argument<Number>("endAtMillis")?.toLong() ?: 0L
                        val mode = call.argument<String>("mode") ?: "focus"
                        val durationMinutes = call.argument<Int>("durationMinutes") ?: 25
                        val taskTitle = call.argument<String>("taskTitle")
                        FocusTimerScheduler.schedule(
                            context = this,
                            endAtMillis = endAtMillis,
                            mode = mode,
                            durationMinutes = durationMinutes,
                            taskTitle = taskTitle,
                        )
                        result.success(true)
                    }

                    "cancelFocusTimer" -> {
                        FocusTimerScheduler.cancel(this)
                        result.success(true)
                    }

                    "dismissFocusNotifications" -> {
                        FocusTimerScheduler.dismissAllNotifications(this)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FOCUS_SHIELD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPermissionStatus" -> {
                        result.success(
                            mapOf(
                                "usageStatsGranted" to FocusShieldPrefs.hasUsageStatsPermission(this),
                                "overlayGranted" to FocusShieldPrefs.hasOverlayPermission(this),
                            )
                        )
                    }

                    "openUsageStatsSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }

                    "openOverlaySettings" -> {
                        try {
                            val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                                Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName"),
                                )
                            } else {
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                                    data = Uri.parse("package:$packageName")
                                }
                            }
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }

                    "getInstalledApps" -> {
                        Thread {
                            val apps = FocusShieldPrefs.getInstalledLaunchableApps(this)
                            runOnUiThread {
                                result.success(apps)
                            }
                        }.start()
                    }

                    "getConfig" -> {
                        result.success(
                            mapOf(
                                "enabled" to FocusShieldPrefs.isEnabled(this),
                                "mode" to FocusShieldPrefs.getMode(this),
                                "packages" to FocusShieldPrefs.getPackages(this).toList(),
                            )
                        )
                    }

                    "syncConfig" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val mode = call.argument<String>("mode") ?: FocusShieldPrefs.MODE_BLACKLIST
                        val rawPackages = call.argument<List<*>>("packages") ?: emptyList<String>()
                        val packages = rawPackages.mapNotNull { it as? String }.toSet()
                        FocusShieldPrefs.saveConfig(this, enabled, mode, packages)
                        if (!enabled) {
                            FocusShieldPrefs.setSessionActive(this, false, 0L, null)
                            FocusShieldService.stop(this)
                        } else if (FocusShieldPrefs.isCurrentlyEnforced(this)) {
                            FocusShieldService.startOrUpdate(this)
                        }
                        result.success(true)
                    }

                    "startShield" -> {
                        val endAtMillis = call.argument<Number>("endAtMillis")?.toLong() ?: 0L
                        val taskTitle = call.argument<String>("taskTitle")
                        if (endAtMillis > System.currentTimeMillis() && FocusShieldPrefs.isEnabled(this)) {
                            FocusShieldPrefs.setSessionActive(this, true, endAtMillis, taskTitle)
                            FocusShieldService.startOrUpdate(this)
                            result.success(true)
                        } else {
                            FocusShieldPrefs.setSessionActive(this, false, 0L, null)
                            FocusShieldService.stop(this)
                            result.success(false)
                        }
                    }

                    "stopShield" -> {
                        FocusShieldPrefs.setSessionActive(this, false, 0L, null)
                        FocusShieldService.stop(this)
                        result.success(true)
                    }

                    "consumeEmergencyExit" -> {
                        result.success(FocusShieldPrefs.consumeEmergencyExit(this))
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, URL_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "openUrl" -> {
                        val rawUrl = call.argument<String>("url")?.trim()
                        val uri = if (rawUrl.isNullOrEmpty()) null else Uri.parse(rawUrl)
                        val scheme = uri?.scheme?.lowercase()
                        if (uri == null || scheme == null || scheme !in ALLOWED_URL_SCHEMES) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        try {
                            val intent = Intent(Intent.ACTION_VIEW, uri).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(intent)
                            result.success(true)
                        } catch (_: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SOUND_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getState" -> {
                        result.success(
                            mapOf(
                                "assignments" to NotificationSoundManager.getAllCategoryAssignments(this),
                                "customSounds" to NotificationSoundManager.getCustomSounds(this).map { it.toMap() },
                                "journalReminderEnabled" to JournalReminderScheduler.isEnabled(this),
                                "journalReminderHour" to JournalReminderScheduler.getHour(this),
                                "journalReminderMinute" to JournalReminderScheduler.getMinute(this),
                            )
                        )
                    }

                    "setCategorySound" -> {
                        val category = call.argument<String>("category").orEmpty()
                        val soundId = call.argument<String>("soundId").orEmpty()
                        if (category !in listOf(
                                NotificationSoundManager.CATEGORY_TODO,
                                NotificationSoundManager.CATEGORY_HABIT,
                                NotificationSoundManager.CATEGORY_JOURNAL,
                            )
                        ) {
                            result.error("INVALID_CATEGORY", "Unknown sound category: $category", null)
                            return@setMethodCallHandler
                        }
                        val resolved = NotificationSoundManager.setSoundIdForCategory(this, category, soundId)
                        result.success(resolved)
                    }

                    "previewSound" -> {
                        val soundId = call.argument<String>("soundId").orEmpty()
                        val started = NotificationSoundManager.previewSound(this, soundId)
                        result.success(started)
                    }

                    "stopPreview" -> {
                        NotificationSoundManager.stopPreview()
                        result.success(true)
                    }

                    "importSound" -> {
                        if (pendingPickSoundResult != null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        pendingPickSoundResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "audio/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf(
                                    "audio/mpeg",
                                    "audio/wav",
                                    "audio/x-wav",
                                    "audio/ogg",
                                    "audio/mp4",
                                    "audio/x-m4a",
                                    "audio/aac",
                                    "audio/flac",
                                ),
                            )
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_PICK_SOUND_FILE)
                        } catch (e: ActivityNotFoundException) {
                            pendingPickSoundResult = null
                            result.error("NO_FILE_MANAGER", "No file manager available.", e.message)
                        }
                    }

                    "renameCustomSound" -> {
                        val soundId = call.argument<String>("soundId").orEmpty()
                        val name = call.argument<String>("name").orEmpty()
                        result.success(NotificationSoundManager.renameCustomSound(this, soundId, name))
                    }

                    "deleteCustomSound" -> {
                        val soundId = call.argument<String>("soundId").orEmpty()
                        result.success(NotificationSoundManager.deleteCustomSound(this, soundId))
                    }

                    "configureJournalReminder" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        val hour = call.argument<Int>("hour") ?: 21
                        val minute = call.argument<Int>("minute") ?: 0
                        JournalReminderScheduler.configure(this, enabled, hour, minute)
                        result.success(true)
                    }

                    "sendTestNotification" -> {
                        val category = call.argument<String>("category").orEmpty()
                        when (category) {
                            NotificationSoundManager.CATEGORY_TODO -> TaskAlarmScheduler.showTestNotification(this)
                            NotificationSoundManager.CATEGORY_HABIT -> HabitReminderScheduler.showTestNotification(this)
                            NotificationSoundManager.CATEGORY_JOURNAL -> JournalReminderScheduler.showTestNotification(this)
                            else -> result.error("INVALID_CATEGORY", "Unknown sound category: $category", null)
                        }
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BACKUP_FILE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveBackupFile" -> {
                        val fileName = call.argument<String>("fileName")?.trim()
                            ?.takeIf { it.isNotEmpty() } ?: "hihuu-backup.json"
                        val content = call.argument<String>("content")
                        if (content == null) {
                            result.error("INVALID_ARGS", "Backup content is required.", null)
                            return@setMethodCallHandler
                        }
                        if (pendingSaveBackupResult != null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        pendingSaveBackupResult = result
                        pendingSaveBackupContent = content
                        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "application/json"
                            putExtra(Intent.EXTRA_TITLE, fileName)
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_CREATE_BACKUP_FILE)
                        } catch (e: ActivityNotFoundException) {
                            pendingSaveBackupResult = null
                            pendingSaveBackupContent = null
                            result.error("NO_FILE_MANAGER", "No file manager available.", e.message)
                        }
                    }

                    "pickBackupFile" -> {
                        if (pendingOpenBackupResult != null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        pendingOpenBackupResult = result
                        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(
                                Intent.EXTRA_MIME_TYPES,
                                arrayOf("application/json", "text/plain"),
                            )
                        }
                        try {
                            @Suppress("DEPRECATION")
                            startActivityForResult(intent, REQ_OPEN_BACKUP_FILE)
                        } catch (e: ActivityNotFoundException) {
                            pendingOpenBackupResult = null
                            result.error("NO_FILE_MANAGER", "No file manager available.", e.message)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQ_CREATE_BACKUP_FILE -> {
                val callback = pendingSaveBackupResult
                val content = pendingSaveBackupContent
                pendingSaveBackupResult = null
                pendingSaveBackupContent = null
                if (callback == null) return
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null || content == null) {
                    callback.success(false)
                    return
                }
                try {
                    contentResolver.openOutputStream(uri, "wt")?.use { out ->
                        out.write(content.toByteArray(Charsets.UTF_8))
                        out.flush()
                    } ?: run {
                        callback.error("WRITE_FAILED", "Could not open output stream.", null)
                        return
                    }
                    callback.success(true)
                } catch (e: Exception) {
                    callback.error("WRITE_FAILED", e.message ?: "Failed to save backup file.", null)
                }
            }

            REQ_OPEN_BACKUP_FILE -> {
                val callback = pendingOpenBackupResult
                pendingOpenBackupResult = null
                if (callback == null) return
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    callback.success(null)
                    return
                }
                try {
                    contentResolver.openInputStream(uri)?.use { input ->
                        val bytes = input.readBytes()
                        if (bytes.size.toLong() > MAX_BACKUP_FILE_BYTES) {
                            callback.error("FILE_TOO_LARGE", "Backup file exceeds 20 MB limit.", null)
                            return
                        }
                        callback.success(String(bytes, Charsets.UTF_8))
                    } ?: run {
                        callback.error("READ_FAILED", "Could not open input stream.", null)
                    }
                } catch (e: Exception) {
                    callback.error("READ_FAILED", e.message ?: "Failed to read backup file.", null)
                }
            }

            REQ_PICK_SOUND_FILE -> {
                val callback = pendingPickSoundResult
                pendingPickSoundResult = null
                if (callback == null) return
                val uri = data?.data
                if (resultCode != Activity.RESULT_OK || uri == null) {
                    callback.success(null)
                    return
                }
                try {
                    val record = NotificationSoundManager.importSoundFromUri(this, uri)
                    callback.success(record.toMap())
                } catch (e: Exception) {
                    callback.error("IMPORT_FAILED", e.message ?: "Failed to import audio file.", null)
                }
            }
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIFICATIONS) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingNotificationPermissionResult?.success(granted)
            pendingNotificationPermissionResult = null
        }
    }
}
