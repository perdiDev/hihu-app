package com.perdidev.gtaskwidget

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val ALARM_CHANNEL = "com.perdidev.gtaskwidget/alarms"
        private const val REQ_POST_NOTIFICATIONS = 4091
    }

    private var pendingNotificationPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        TaskAlarmScheduler.ensureNotificationChannel(this)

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
