part of '../tasks_controller.dart';

extension TasksControllerAlarms on TasksController {
  // ---------------------------------------------------------------------------
  // Alarms & Reminders
  // ---------------------------------------------------------------------------

  Future<void> _syncAlarms() async {
    if (!isSignedIn) {
      await _alarmService.cancelAll();
      _scheduledAlarms = const [];
      return;
    }
    try {
      // Collect tasks from active list (and cached focus list if different)
      // while avoiding duplicate task IDs.
      final byId = <String, TaskItemModel>{};
      for (final task in _tasks) {
        byId[task.id] = task;
      }
      for (final task in _focusListTasks) {
        byId.putIfAbsent(task.id, () => task);
      }
      _scheduledAlarms = await _alarmService.syncAlarmsForTasks(
        tasks: byId.values.toList(),
        config: _alarmConfig,
      );
    } catch (_) {
      // Never break primary task flows if alarm scheduling fails transiently.
    }
  }

  Future<void> updateAlarmConfig(TaskAlarmConfig nextConfig) async {
    _alarmConfig = nextConfig;
    await _alarmService.saveConfig(nextConfig);
    await _syncAlarms();
    _notify();
  }

  Future<void> refreshAlarmPermissions() async {
    _alarmPermissions = await _alarmService.getPermissionStatus();
    _notify();
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _alarmService.requestNotificationPermission();
    await refreshAlarmPermissions();
    if (granted) {
      await _syncAlarms();
      _notify();
    }
    return granted;
  }

  Future<void> openExactAlarmSettings() async {
    await _alarmService.openExactAlarmSettings();
  }

  Future<void> openNotificationSettings() async {
    await _alarmService.openNotificationSettings();
  }

  Future<void> sendTestAlarm() async {
    await _alarmService.sendTestNotification();
  }

  Future<void> drainPendingAlarmActions() async {
    if (!isSignedIn) return;
    final actions = await _alarmService.drainPendingDoneActions();
    if (actions.isEmpty) return;

    var changed = false;
    for (final action in actions) {
      try {
        final existing = await _silentTasksService.fetchTaskById(
          taskListId: action.taskListId,
          taskId: action.taskId,
        );
        if (existing != null && !existing.isCompleted) {
          if (existing.hasRepeat) {
            await _silentTasksService.advanceRepeatingTask(existing);
          } else {
            await _silentTasksService.toggleTaskCompletion(
              taskListId: existing.taskListId,
              taskId: existing.id,
              completed: true,
            );
          }
          changed = true;
        }
      } catch (_) {
        // Ignore stale or deleted task IDs from notification actions.
      }
    }
    if (changed) {
      await fetchActiveListTasks(silent: true);
    }
  }
}
