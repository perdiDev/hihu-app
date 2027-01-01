package com.perdidev.hihuu

/**
 * Centralized, strictly disjoint notification ID and PendingIntent request-code
 * namespaces across all Android schedulers to guarantee zero collisions.
 *
 * Ranges:
 * - Tasks notification & alarm:   100_000 ..   199_999
 * - Tasks action buttons:         200_000 .. 1_799_999
 * - Habits notification & alarm: 2_000_000 .. 2_099_999
 * - Habits snooze alarm:        2_100_000 .. 2_199_999
 * - Habits action buttons:      2_200_000 .. 3_799_999
 * - Focus timer:                4_000_100 .. 4_000_199
 * - Journal reminder:           4_000_200 .. 4_000_299
 */
object NotificationIds {
    private const val BUCKET_SIZE = 100_000

    private const val TASK_BASE = 100_000
    private const val TASK_ACTION_BASE = 200_000

    private const val HABIT_BASE = 2_000_000
    private const val HABIT_SNOOZE_BASE = 2_100_000
    private const val HABIT_ACTION_BASE = 2_200_000

    const val FOCUS_ONGOING_NOTIFICATION_ID = 4_000_100
    const val FOCUS_COMPLETE_NOTIFICATION_ID = 4_000_101
    const val FOCUS_COMPLETE_ALARM_REQUEST_CODE = 4_000_100
    const val FOCUS_OPEN_APP_REQUEST_CODE = 4_000_101

    const val JOURNAL_NOTIFICATION_ID = 4_000_200
    const val JOURNAL_ALARM_REQUEST_CODE = 4_000_200

    /**
     * Bitwise-safe non-negative hash avoiding `abs(Int.MIN_VALUE) < 0`.
     */
    private fun positiveBucket(id: String): Int =
        (id.hashCode() and 0x7FFFFFFF) % BUCKET_SIZE

    fun taskNotificationId(taskId: String): Int =
        TASK_BASE + positiveBucket(taskId)

    fun taskAlarmRequestCode(taskId: String): Int =
        taskNotificationId(taskId)

    fun taskActionRequestCode(taskId: String, salt: Int): Int =
        TASK_ACTION_BASE + (positiveBucket(taskId) * 16) + (salt and 0x0F)

    fun habitNotificationId(habitId: String): Int =
        HABIT_BASE + positiveBucket(habitId)

    fun habitAlarmRequestCode(habitId: String, isSnooze: Boolean = false): Int =
        if (isSnooze) HABIT_SNOOZE_BASE + positiveBucket(habitId) else habitNotificationId(habitId)

    fun habitActionRequestCode(habitId: String, salt: Int): Int =
        HABIT_ACTION_BASE + (positiveBucket(habitId) * 16) + (salt and 0x0F)
}
