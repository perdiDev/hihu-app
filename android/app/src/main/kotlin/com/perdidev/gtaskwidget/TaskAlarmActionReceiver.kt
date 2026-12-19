package com.perdidev.gtaskwidget

import android.app.NotificationManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class TaskAlarmActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val taskId = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TASK_ID) ?: return
        val notificationId = intent.getIntExtra(
            TaskAlarmScheduler.EXTRA_NOTIFICATION_ID,
            TaskAlarmScheduler.notificationIdFor(taskId),
        )

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(notificationId)

        when (intent.action) {
            TaskAlarmScheduler.ACTION_SNOOZE -> {
                val snoozeMinutes = intent.getIntExtra(
                    TaskAlarmScheduler.EXTRA_SNOOZE_MINUTES,
                    10,
                ).coerceIn(1, 180)
                val alarm = StoredTaskAlarm(
                    taskId = taskId,
                    taskListId = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TASK_LIST_ID).orEmpty(),
                    title = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TITLE) ?: "Task reminder",
                    body = intent.getStringExtra(TaskAlarmScheduler.EXTRA_BODY).orEmpty(),
                    triggerAtMillis = System.currentTimeMillis() + snoozeMinutes * 60_000L,
                    priority = intent.getStringExtra(TaskAlarmScheduler.EXTRA_PRIORITY) ?: "none",
                    snoozeMinutes = snoozeMinutes,
                    useAlarmClock = intent.getBooleanExtra(
                        TaskAlarmScheduler.EXTRA_USE_ALARM_CLOCK,
                        true,
                    ),
                )
                TaskAlarmScheduler.scheduleAlarm(context, alarm, persist = true)
            }

            TaskAlarmScheduler.ACTION_DONE -> {
                TaskAlarmScheduler.cancelAlarm(context, taskId, persist = true)
                val taskListId = intent.getStringExtra(TaskAlarmScheduler.EXTRA_TASK_LIST_ID).orEmpty()
                if (taskId != "__test_alarm__") {
                    TaskAlarmStore.enqueuePendingDone(context, taskId, taskListId)
                }
            }
        }
    }
}
