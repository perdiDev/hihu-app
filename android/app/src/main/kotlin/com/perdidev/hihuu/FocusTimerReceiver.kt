package com.perdidev.hihuu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class FocusTimerReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != FocusTimerScheduler.ACTION_FOCUS_TIMER_COMPLETE) return

        val mode = intent.getStringExtra(FocusTimerScheduler.EXTRA_MODE) ?: "focus"
        val durationMinutes = intent.getIntExtra(FocusTimerScheduler.EXTRA_DURATION_MINUTES, 25)
        val taskTitle = intent.getStringExtra(FocusTimerScheduler.EXTRA_TASK_TITLE)

        FocusTimerScheduler.clearStore(context)
        FocusTimerScheduler.showCompleteNotification(
            context = context,
            mode = mode,
            durationMinutes = durationMinutes,
            taskTitle = taskTitle,
        )
    }
}
