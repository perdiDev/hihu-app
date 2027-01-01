import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_alarm_config.dart';
import '../models/task_item_model.dart';

/// Platform abstraction for scheduling OS alarms and reading permissions.
abstract class TaskAlarmBackend {
  Future<AlarmPermissionStatus> getPermissionStatus();
  Future<bool> requestNotificationPermission();
  Future<void> openExactAlarmSettings();
  Future<void> openNotificationSettings();
  Future<int> reconcileAlarms(List<ScheduledTaskAlarm> alarms);
  Future<void> cancelAll();
  Future<void> sendTestNotification();
  Future<List<PendingAlarmDoneAction>> drainPendingDoneActions();
}

/// Android `MethodChannel` implementation backed by `TaskAlarmScheduler.kt`.
class MethodChannelTaskAlarmBackend implements TaskAlarmBackend {
  MethodChannelTaskAlarmBackend({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.perdidev.hihuu/alarms';
  final MethodChannel _channel;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<AlarmPermissionStatus> getPermissionStatus() async {
    if (!_isSupported) return const AlarmPermissionStatus();
    try {
      final map =
          await _channel.invokeMapMethod<String, dynamic>('getPermissionStatus');
      if (map == null) return const AlarmPermissionStatus();
      return AlarmPermissionStatus(
        notificationsGranted: map['notificationsGranted'] as bool? ?? true,
        exactAlarmsGranted: map['exactAlarmsGranted'] as bool? ?? true,
      );
    } on PlatformException {
      return const AlarmPermissionStatus(
        notificationsGranted: false,
        exactAlarmsGranted: false,
      );
    } on MissingPluginException {
      return const AlarmPermissionStatus();
    }
  }

  @override
  Future<bool> requestNotificationPermission() async {
    if (!_isSupported) return true;
    try {
      return await _channel.invokeMethod<bool>('requestNotificationPermission') ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openExactAlarmSettings() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('openExactAlarmSettings');
    } on PlatformException {
      // Ignore on unsupported OEM builds.
    } on MissingPluginException {
      // Ignore in tests/non-Android hosts.
    }
  }

  @override
  Future<void> openNotificationSettings() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('openNotificationSettings');
    } on PlatformException {
      // Ignore on unsupported OEM builds.
    } on MissingPluginException {
      // Ignore in tests/non-Android hosts.
    }
  }

  @override
  Future<int> reconcileAlarms(List<ScheduledTaskAlarm> alarms) async {
    if (!_isSupported) return alarms.length;
    try {
      final count = await _channel.invokeMethod<int>(
        'reconcileAlarms',
        {'alarms': alarms.map((a) => a.toMap()).toList()},
      );
      return count ?? alarms.length;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests/non-Android hosts.
    }
  }

  @override
  Future<void> sendTestNotification() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('sendTestNotification');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests/non-Android hosts.
    }
  }

  @override
  Future<List<PendingAlarmDoneAction>> drainPendingDoneActions() async {
    if (!_isSupported) return const [];
    try {
      final raw = await _channel
          .invokeListMethod<Map<dynamic, dynamic>>('drainPendingDoneActions');
      if (raw == null || raw.isEmpty) return const [];
      return raw
          .map((item) {
            final taskId = item['taskId'] as String?;
            if (taskId == null || taskId.isEmpty) return null;
            return PendingAlarmDoneAction(
              taskId: taskId,
              taskListId: item['taskListId'] as String? ?? '',
            );
          })
          .whereType<PendingAlarmDoneAction>()
          .toList();
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}

/// Manages alarm preferences, schedule computation, and OS alarm reconciliation.
class TaskAlarmService {
  TaskAlarmService({TaskAlarmBackend? backend})
      : _backend = backend ?? MethodChannelTaskAlarmBackend();

  static const String _prefsKeyConfig = 'task_alarm_config_v1';

  /// Safe cap well below Android's per-app AlarmManager quota (500).
  static const int maxScheduledAlarms = 50;

  final TaskAlarmBackend _backend;

  Future<TaskAlarmConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return TaskAlarmConfig.fromJsonString(prefs.getString(_prefsKeyConfig));
  }

  Future<void> saveConfig(TaskAlarmConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyConfig, config.toJsonString());
  }

  Future<AlarmPermissionStatus> getPermissionStatus() =>
      _backend.getPermissionStatus();

  Future<bool> requestNotificationPermission() =>
      _backend.requestNotificationPermission();

  Future<void> openExactAlarmSettings() => _backend.openExactAlarmSettings();

  Future<void> openNotificationSettings() =>
      _backend.openNotificationSettings();

  Future<void> sendTestNotification() => _backend.sendTestNotification();

  Future<void> cancelAll() => _backend.cancelAll();

  Future<List<PendingAlarmDoneAction>> drainPendingDoneActions() =>
      _backend.drainPendingDoneActions();

  /// Computes the sorted, capped list of upcoming [ScheduledTaskAlarm] entries
  /// for [tasks] using [config].
  static List<ScheduledTaskAlarm> buildSchedule({
    required List<TaskItemModel> tasks,
    required TaskAlarmConfig config,
    DateTime? now,
    int maxAlarms = maxScheduledAlarms,
  }) {
    if (!config.enabled) return const [];
    final reference = now ?? DateTime.now();
    final alarms = <ScheduledTaskAlarm>[];

    void collect(TaskItemModel task) {
      final trigger = config.calculateTriggerTime(task, now: reference);
      if (trigger != null) {
        final bodyParts = <String>[];
        if (task.hasDueTime) {
          bodyParts.add('Due ${task.dueTime}');
        } else {
          bodyParts.add('Due today');
        }
        if (task.notes.trim().isNotEmpty) {
          bodyParts.add(task.notes.trim());
        }
        alarms.add(
          ScheduledTaskAlarm(
            taskId: task.id,
            taskListId: task.taskListId,
            title: task.title.trim().isEmpty ? 'Task reminder' : task.title,
            body: bodyParts.join(' · '),
            triggerAt: trigger,
            priority: task.priority.name,
            snoozeMinutes: config.snoozeMinutes,
            useAlarmClock: config.useAlarmClock,
          ),
        );
      }
      for (final sub in task.subtasks) {
        collect(sub);
      }
    }

    for (final task in tasks) {
      collect(task);
    }

    alarms.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    if (alarms.length > maxAlarms) {
      return alarms.sublist(0, maxAlarms);
    }
    return alarms;
  }

  /// Reconciles OS alarms with [tasks] and returns the active upcoming list.
  Future<List<ScheduledTaskAlarm>> syncAlarmsForTasks({
    required List<TaskItemModel> tasks,
    required TaskAlarmConfig config,
    DateTime? now,
  }) async {
    if (!config.enabled) {
      await _backend.cancelAll();
      return const [];
    }
    final schedule = buildSchedule(
      tasks: tasks,
      config: config,
      now: now,
    );
    await _backend.reconcileAlarms(schedule);
    return schedule;
  }
}
