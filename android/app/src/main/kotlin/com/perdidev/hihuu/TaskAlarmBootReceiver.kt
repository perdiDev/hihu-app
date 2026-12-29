package com.perdidev.hihuu

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Restores persisted task alarms after device reboot, app update, or system
 * time/timezone changes.
 */
class TaskAlarmBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED,
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIMEZONE_CHANGED,
            Intent.ACTION_TIME_CHANGED -> {
                TaskAlarmScheduler.rescheduleAllFromStore(context)
                HabitReminderScheduler.rescheduleAllFromStore(context)
                JournalReminderScheduler.rescheduleIfEnabled(context)
                FocusTimerScheduler.rescheduleFromStore(context)
                FocusShieldService.reconcileAfterBoot(context)
                GTaskQuietFocusWidgetProvider.refreshAndReschedule(context)
            }
        }
    }
}
