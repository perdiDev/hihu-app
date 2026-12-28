import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'task_item_model.dart';

/// User preferences for automatic to-do alarms and reminders.
class TaskAlarmConfig {
  const TaskAlarmConfig({
    this.enabled = true,
    this.defaultHour = 9,
    this.defaultMinute = 0,
    this.defaultRemindBeforeMinutes = 0,
    this.snoozeMinutes = 10,
    this.onlyTimedTasks = false,
    this.useAlarmClock = true,
  });

  final bool enabled;

  /// Local hour (`0..23`) used when a task has a due date without `[T:HH:mm]`.
  final int defaultHour;

  /// Local minute (`0..59`) used when a task has a due date without `[T:HH:mm]`.
  final int defaultMinute;

  /// Lead time before the due timestamp (`0` = at due time).
  final int defaultRemindBeforeMinutes;

  /// Duration in minutes when tapping "Snooze" on an alarm notification.
  final int snoozeMinutes;

  /// When `true`, only tasks with an explicit `[T:HH:mm]` schedule an alarm.
  final bool onlyTimedTasks;

  /// When `true`, uses `AlarmManager.setAlarmClock` for reliable Doze wakeup.
  final bool useAlarmClock;

  TimeOfDay get defaultTime =>
      TimeOfDay(hour: defaultHour, minute: defaultMinute);

  String get defaultTimeFormatted =>
      '${defaultHour.toString().padLeft(2, '0')}:'
      '${defaultMinute.toString().padLeft(2, '0')}';

  TaskAlarmConfig copyWith({
    bool? enabled,
    int? defaultHour,
    int? defaultMinute,
    int? defaultRemindBeforeMinutes,
    int? snoozeMinutes,
    bool? onlyTimedTasks,
    bool? useAlarmClock,
  }) {
    return TaskAlarmConfig(
      enabled: enabled ?? this.enabled,
      defaultHour: (defaultHour ?? this.defaultHour).clamp(0, 23),
      defaultMinute: (defaultMinute ?? this.defaultMinute).clamp(0, 59),
      defaultRemindBeforeMinutes:
          (defaultRemindBeforeMinutes ?? this.defaultRemindBeforeMinutes)
              .clamp(0, 24 * 60),
      snoozeMinutes: (snoozeMinutes ?? this.snoozeMinutes).clamp(1, 180),
      onlyTimedTasks: onlyTimedTasks ?? this.onlyTimedTasks,
      useAlarmClock: useAlarmClock ?? this.useAlarmClock,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'defaultHour': defaultHour,
        'defaultMinute': defaultMinute,
        'defaultRemindBeforeMinutes': defaultRemindBeforeMinutes,
        'snoozeMinutes': snoozeMinutes,
        'onlyTimedTasks': onlyTimedTasks,
        'useAlarmClock': useAlarmClock,
      };

  String toJsonString() => jsonEncode(toJson());

  factory TaskAlarmConfig.fromJson(Map<String, dynamic> json) {
    return TaskAlarmConfig(
      enabled: json['enabled'] as bool? ?? true,
      defaultHour: (json['defaultHour'] as int? ?? 9).clamp(0, 23),
      defaultMinute: (json['defaultMinute'] as int? ?? 0).clamp(0, 59),
      defaultRemindBeforeMinutes:
          (json['defaultRemindBeforeMinutes'] as int? ?? 0).clamp(0, 24 * 60),
      snoozeMinutes: (json['snoozeMinutes'] as int? ?? 10).clamp(1, 180),
      onlyTimedTasks: json['onlyTimedTasks'] as bool? ?? false,
      useAlarmClock: json['useAlarmClock'] as bool? ?? true,
    );
  }

  factory TaskAlarmConfig.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const TaskAlarmConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return TaskAlarmConfig.fromJson(decoded);
      }
    } catch (_) {
      // Fallback to defaults on corrupted preferences.
    }
    return const TaskAlarmConfig();
  }

  /// Computes the local trigger [DateTime] for [task] under this configuration,
  /// or `null` if no alarm should be scheduled.
  DateTime? calculateTriggerTime(TaskItemModel task, {DateTime? now}) {
    if (!enabled || task.isCompleted || task.due == null) return null;
    if (onlyTimedTasks && !task.hasDueTime) return null;

    final DateTime dueAnchor;
    if (task.hasDueTime) {
      final parts = task.dueTime!.trim().split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      dueAnchor = DateTime(
        task.due!.year,
        task.due!.month,
        task.due!.day,
        hour,
        minute,
      );
    } else {
      dueAnchor = DateTime(
        task.due!.year,
        task.due!.month,
        task.due!.day,
        defaultHour,
        defaultMinute,
      );
    }

    final leadMinutes = task.isStarred && task.remindBeforeMinutes > 0
        ? task.remindBeforeMinutes
        : defaultRemindBeforeMinutes;
    final trigger = dueAnchor.subtract(Duration(minutes: leadMinutes));
    final reference = now ?? DateTime.now();
    if (!trigger.isAfter(reference.subtract(const Duration(seconds: 30)))) {
      return null;
    }
    return trigger;
  }
}

/// Snapshot of runtime alarm/notification permissions on the current device.
class AlarmPermissionStatus {
  const AlarmPermissionStatus({
    this.notificationsGranted = true,
    this.exactAlarmsGranted = true,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  bool get allGranted => notificationsGranted && exactAlarmsGranted;
}

/// Represents a single concrete alarm scheduled with the OS.
class ScheduledTaskAlarm {
  const ScheduledTaskAlarm({
    required this.taskId,
    required this.taskListId,
    required this.title,
    required this.body,
    required this.triggerAt,
    required this.priority,
    required this.snoozeMinutes,
    required this.useAlarmClock,
  });

  final String taskId;
  final String taskListId;
  final String title;
  final String body;
  final DateTime triggerAt;
  final String priority;
  final int snoozeMinutes;
  final bool useAlarmClock;

  Map<String, dynamic> toMap() => {
        'taskId': taskId,
        'taskListId': taskListId,
        'title': title,
        'body': body,
        'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
        'priority': priority,
        'snoozeMinutes': snoozeMinutes,
        'useAlarmClock': useAlarmClock,
      };
}

/// A task marked "Done" directly from an alarm notification action.
class PendingAlarmDoneAction {
  const PendingAlarmDoneAction({
    required this.taskId,
    required this.taskListId,
  });

  final String taskId;
  final String taskListId;
}
