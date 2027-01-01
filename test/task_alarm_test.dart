import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/task_alarm_config.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/services/task_alarm_service.dart';

class _FakeAlarmBackend implements TaskAlarmBackend {
  List<ScheduledTaskAlarm> lastReconciled = const [];
  int cancelAllCalls = 0;

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    lastReconciled = const [];
  }

  @override
  Future<List<PendingAlarmDoneAction>> drainPendingDoneActions() async =>
      const [];

  @override
  Future<AlarmPermissionStatus> getPermissionStatus() async =>
      const AlarmPermissionStatus();

  @override
  Future<void> openExactAlarmSettings() async {}

  @override
  Future<void> openNotificationSettings() async {}

  @override
  Future<int> reconcileAlarms(List<ScheduledTaskAlarm> alarms) async {
    lastReconciled = List.of(alarms);
    return alarms.length;
  }

  @override
  Future<bool> requestNotificationPermission() async => true;

  @override
  Future<void> sendTestNotification() async {}
}

void main() {
  group('TaskAlarmConfig', () {
    test('round-trips JSON serialization and clamps invalid values', () {
      const config = TaskAlarmConfig(
        enabled: true,
        defaultHour: 8,
        defaultMinute: 30,
        defaultRemindBeforeMinutes: 15,
        snoozeMinutes: 20,
        onlyTimedTasks: true,
        useAlarmClock: false,
      );

      final decoded = TaskAlarmConfig.fromJsonString(config.toJsonString());
      expect(decoded.enabled, isTrue);
      expect(decoded.defaultHour, 8);
      expect(decoded.defaultMinute, 30);
      expect(decoded.defaultTimeFormatted, '08:30');
      expect(decoded.defaultRemindBeforeMinutes, 15);
      expect(decoded.snoozeMinutes, 20);
      expect(decoded.onlyTimedTasks, isTrue);
      expect(decoded.useAlarmClock, isFalse);

      final clamped = TaskAlarmConfig.fromJson(const {
        'defaultHour': 99,
        'defaultMinute': -5,
        'snoozeMinutes': 0,
      });
      expect(clamped.defaultHour, 23);
      expect(clamped.defaultMinute, 0);
      expect(clamped.snoozeMinutes, 1);
    });

    test('computes trigger time for timed and date-only tasks', () {
      final now = DateTime(2026, 12, 19, 8, 0);
      const config = TaskAlarmConfig(
        defaultHour: 9,
        defaultMinute: 15,
        defaultRemindBeforeMinutes: 15,
      );

      final timedTask = TaskItemModel(
        id: 't1',
        taskListId: 'l1',
        title: 'Standup',
        due: DateTime(2026, 12, 19),
        dueTime: '10:30',
      );
      expect(
        config.calculateTriggerTime(timedTask, now: now),
        DateTime(2026, 12, 19, 10, 15),
      );

      final dateOnlyTask = TaskItemModel(
        id: 't2',
        taskListId: 'l1',
        title: 'Buy milk',
        due: DateTime(2026, 12, 19),
      );
      expect(
        config.calculateTriggerTime(dateOnlyTask, now: now),
        DateTime(2026, 12, 19, 9, 0),
      );

      final timedOnlyConfig = config.copyWith(onlyTimedTasks: true);
      expect(
        timedOnlyConfig.calculateTriggerTime(dateOnlyTask, now: now),
        isNull,
      );
    });

    test('handles malformed dueTime gracefully without throwing', () {
      final now = DateTime(2026, 12, 19, 8, 0);
      const config = TaskAlarmConfig(
        defaultHour: 9,
        defaultMinute: 15,
        defaultRemindBeforeMinutes: 15,
      );

      for (final bad in const ['invalid', '25:00', '10:99', '10', ':30', '10:30:00']) {
        final task = TaskItemModel(
          id: 'bad-$bad',
          taskListId: 'l1',
          title: 'Malformed time',
          due: DateTime(2026, 12, 19),
          dueTime: bad,
        );
        // Falls back to defaultHour:defaultMinute (09:15 - 15m = 09:00).
        expect(
          config.calculateTriggerTime(task, now: now),
          DateTime(2026, 12, 19, 9, 0),
        );
        // Under onlyTimedTasks, malformed dueTime safely returns null.
        expect(
          config.copyWith(onlyTimedTasks: true).calculateTriggerTime(task, now: now),
          isNull,
        );
      }
    });

    test('uses starred remindBeforeMinutes when greater than zero', () {
      final now = DateTime(2026, 12, 19, 8, 0);
      const config = TaskAlarmConfig(defaultRemindBeforeMinutes: 0);
      final starred = TaskItemModel(
        id: 's1',
        taskListId: 'l1',
        title: 'Flight check-in',
        due: DateTime(2026, 12, 19),
        dueTime: '14:00',
        isStarred: true,
        remindBeforeMinutes: 60,
      );
      expect(
        config.calculateTriggerTime(starred, now: now),
        DateTime(2026, 12, 19, 13, 0),
      );
    });
  });

  group('TaskAlarmService', () {
    test('filters completed/past tasks, includes subtasks, sorts soonest-first', () {
      final now = DateTime(2026, 12, 19, 10, 0);
      final tasks = [
        TaskItemModel(
          id: 'late',
          taskListId: 'l1',
          title: 'Evening review',
          due: DateTime(2026, 12, 19),
          dueTime: '19:00',
          priority: TaskPriority.medium,
          subtasks: [
            TaskItemModel(
              id: 'sub_soon',
              taskListId: 'l1',
              title: 'Prep notes',
              due: DateTime(2026, 12, 19),
              dueTime: '11:00',
              parent: 'late',
            ),
          ],
        ),
        TaskItemModel(
          id: 'past',
          taskListId: 'l1',
          title: 'Missed call',
          due: DateTime(2026, 12, 19),
          dueTime: '08:00',
        ),
        TaskItemModel(
          id: 'done',
          taskListId: 'l1',
          title: 'Completed task',
          isCompleted: true,
          due: DateTime(2026, 12, 19),
          dueTime: '12:00',
        ),
      ];

      final schedule = TaskAlarmService.buildSchedule(
        tasks: tasks,
        config: const TaskAlarmConfig(),
        now: now,
      );

      expect(schedule.map((a) => a.taskId).toList(), ['sub_soon', 'late']);
      expect(schedule.first.body, 'Due 11:00');
    });

    test('enforces maxScheduledAlarms cap and keeps soonest alarms', () {
      final now = DateTime(2026, 12, 19, 0, 0);
      final tasks = List.generate(60, (i) {
        return TaskItemModel(
          id: 't$i',
          taskListId: 'l1',
          title: 'Task $i',
          due: DateTime(2026, 12, 20).add(Duration(days: i)),
          dueTime: '09:00',
        );
      });

      final schedule = TaskAlarmService.buildSchedule(
        tasks: tasks,
        config: const TaskAlarmConfig(),
        now: now,
        maxAlarms: 5,
      );

      expect(schedule.length, 5);
      expect(schedule.map((a) => a.taskId).toList(), ['t0', 't1', 't2', 't3', 't4']);
    });

    test('syncAlarmsForTasks cancels all when disabled', () async {
      final backend = _FakeAlarmBackend();
      final service = TaskAlarmService(backend: backend);

      final result = await service.syncAlarmsForTasks(
        tasks: [
          TaskItemModel(
            id: 't1',
            taskListId: 'l1',
            title: 'Task 1',
            due: DateTime(2026, 12, 20),
            dueTime: '09:00',
          ),
        ],
        config: const TaskAlarmConfig(enabled: false),
      );

      expect(result, isEmpty);
      expect(backend.cancelAllCalls, 1);
    });
  });
}
