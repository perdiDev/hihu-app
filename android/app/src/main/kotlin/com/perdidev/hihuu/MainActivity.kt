package com.perdidev.hihuu

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val ALARM_CHANNEL = "com.perdidev.hihuu/alarms"
        private const val FOCUS_TIMER_CHANNEL = "com.perdidev.hihuu/focus_timer"
        private const val ICON_CHANNEL = "com.perdidev.hihuu/app_icon"
        private const val URL_CHANNEL = "com.perdidev.hihuu/url"
        private val ALLOWED_URL_SCHEMES = setOf("http", "https", "mailto", "tel")
        private const val REQ_POST_NOTIFICATIONS = 4091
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TaskAlarmScheduler.ensureNotificationChannel(this)
        FocusTimerScheduler.ensureChannels(this)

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
