import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/task_item_model.dart';
import 'package:gtask_widget/models/task_priority.dart';
import 'package:gtask_widget/services/google_tasks_service.dart';
import 'package:gtask_widget/services/widget_bridge_service.dart';

void main() {
  group('TaskPriority notes encoding', () {
    test('parses priority prefix and keeps user notes clean', () {
      final parsed = TaskPriority.parseNotes('[P1] Prepare slides');
      expect(parsed.priority, TaskPriority.high);
      expect(parsed.cleanNotes, 'Prepare slides');
    });

    test('returns none when no prefix is present', () {
      final parsed = TaskPriority.parseNotes('Regular note');
      expect(parsed.priority, TaskPriority.none);
      expect(parsed.cleanNotes, 'Regular note');
    });

    test('composes prefix with notes and omits empty notes', () {
      expect(TaskPriority.composeNotes(TaskPriority.medium, 'Check API'), '[P2] Check API');
      expect(TaskPriority.composeNotes(TaskPriority.low, ''), '[P3]');
      expect(TaskPriority.composeNotes(TaskPriority.none, '   '), isNull);
    });
  });

  group('GoogleTasksService.buildHierarchy', () {
    test('groups subtasks under parent and sorts roots by priority', () {
      final tasks = [
        const TaskItemModel(
          id: 't1',
          taskListId: 'list1',
          title: 'Low task',
          priority: TaskPriority.low,
        ),
        const TaskItemModel(
          id: 't2',
          taskListId: 'list1',
          title: 'High task',
          priority: TaskPriority.high,
        ),
        const TaskItemModel(
          id: 'sub1',
          taskListId: 'list1',
          title: 'Subtask A',
          parent: 't2',
        ),
      ];

      final tree = GoogleTasksService.buildHierarchy(tasks);
      expect(tree.length, 2);
      expect(tree.first.id, 't2');
      expect(tree.first.subtasks.length, 1);
      expect(tree.first.subtasks.first.id, 'sub1');
    });
  });

  group('WidgetBridgeService.resolveFocusQueue', () {
    test('puts preferred pending task first and skips completed tasks', () {
      const tasks = [
        TaskItemModel(id: 'a', taskListId: 'l1', title: 'Task A'),
        TaskItemModel(
          id: 'b',
          taskListId: 'l1',
          title: 'Task B',
          isCompleted: true,
        ),
        TaskItemModel(id: 'c', taskListId: 'l1', title: 'Task C'),
        TaskItemModel(id: 'd', taskListId: 'l1', title: 'Task D'),
      ];

      final queue = WidgetBridgeService.resolveFocusQueue(
        tasks,
        preferredTaskId: 'c',
      );
      expect(queue.map((t) => t.id).toList(), ['c', 'a', 'd']);
    });

    test('advances to next pending task when preferred task is completed', () {
      const tasks = [
        TaskItemModel(
          id: 'a',
          taskListId: 'l1',
          title: 'Task A',
          isCompleted: true,
        ),
        TaskItemModel(id: 'b', taskListId: 'l1', title: 'Task B'),
        TaskItemModel(id: 'c', taskListId: 'l1', title: 'Task C'),
      ];

      final queue = WidgetBridgeService.resolveFocusQueue(
        tasks,
        preferredTaskId: 'a',
      );
      expect(queue.map((t) => t.id).toList(), ['b', 'c']);
    });
  });

  group('TaskItemModel dueTime notes encoding', () {
    test('parses priority, time tag, and clean notes in either order', () {
      final parsedA = TaskItemModel.parseTaskNotes('[P1] [T:14:30] Submit deck');
      expect(parsedA.priority, TaskPriority.high);
      expect(parsedA.dueTime, '14:30');
      expect(parsedA.cleanNotes, 'Submit deck');

      final parsedB = TaskItemModel.parseTaskNotes('[T:09:05] [P2] Call vendor');
      expect(parsedB.priority, TaskPriority.medium);
      expect(parsedB.dueTime, '09:05');
      expect(parsedB.cleanNotes, 'Call vendor');
    });

    test('composes priority, valid time tag, and notes cleanly', () {
      expect(
        TaskItemModel.composeTaskNotes(
          TaskPriority.high,
          '18:45',
          'Send report',
        ),
        '[P1] [T:18:45] Send report',
      );
      expect(
        TaskItemModel.composeTaskNotes(TaskPriority.none, '07:00', ''),
        '[T:07:00]',
      );
      expect(
        TaskItemModel.composeTaskNotes(TaskPriority.none, '99:99', 'Note'),
        'Note',
      );
    });

    test('parses and composes repeatDays, starred, and reminder window tags', () {
      final parsed = TaskItemModel.parseTaskNotes(
        '[P1] [T:17:00] [R:1,2,3,4,5] [S] [W:30] Absen pulang kerja',
      );
      expect(parsed.priority, TaskPriority.high);
      expect(parsed.dueTime, '17:00');
      expect(parsed.repeatDays, [1, 2, 3, 4, 5]);
      expect(parsed.isStarred, isTrue);
      expect(parsed.remindBeforeMinutes, 30);
      expect(parsed.cleanNotes, 'Absen pulang kerja');

      expect(
        TaskItemModel.composeTaskNotes(
          TaskPriority.high,
          '17:00',
          'Absen pulang kerja',
          repeatDays: [5, 1, 3, 2, 4, 4],
          isStarred: true,
          remindBeforeMinutes: 60,
        ),
        '[P1] [T:17:00] [R:1,2,3,4,5] [S] Absen pulang kerja',
      );
    });

    test('computes next weekday repeat date accurately across weekends', () {
      final fridayTask = TaskItemModel(
        id: 'r1',
        taskListId: 'l1',
        title: 'Absen pulang',
        due: DateTime(2026, 12, 18), // Friday
        dueTime: '17:00',
        repeatDays: const [1, 2, 3, 4, 5],
      );
      expect(fridayTask.repeatLabel, 'Mon–Fri');
      expect(
        fridayTask.nextRepeatDate(now: DateTime(2026, 12, 18)),
        DateTime(2026, 12, 21), // Monday
      );
    });

    test('skips overdue dates when advancing repeating task from today', () {
      final overdueDaily = TaskItemModel(
        id: 'r2',
        taskListId: 'l1',
        title: 'Minum air',
        due: DateTime(2026, 12, 14), // 5 days overdue
        repeatDays: const [1, 2, 3, 4, 5, 6, 7],
      );
      expect(
        overdueDaily.nextRepeatDate(now: DateTime(2026, 12, 19)),
        DateTime(2026, 12, 20), // tomorrow, not Dec 15
      );

      final futureDaily = overdueDaily.copyWith(due: DateTime(2026, 12, 22));
      expect(
        futureDaily.nextRepeatDate(now: DateTime(2026, 12, 19)),
        DateTime(2026, 12, 23), // keeps advancing from future due date
      );
    });

    test('activates starred reminder window only within lead time', () {
      final clockOut = TaskItemModel(
        id: 's1',
        taskListId: 'l1',
        title: 'Absen pulang',
        due: DateTime(2026, 12, 19),
        dueTime: '17:00',
        isStarred: true,
        remindBeforeMinutes: 60,
      );
      expect(clockOut.isInsideReminderWindow(DateTime(2026, 12, 19, 15, 59)), isFalse);
      expect(clockOut.isInsideReminderWindow(DateTime(2026, 12, 19, 16, 0)), isTrue);
      expect(clockOut.isInsideReminderWindow(DateTime(2026, 12, 19, 16, 45)), isTrue);

      final queue = WidgetBridgeService.resolveFocusQueue(
        [
          const TaskItemModel(id: 'normal', taskListId: 'l1', title: 'Normal'),
          clockOut,
        ],
        now: DateTime(2026, 12, 19, 16, 10),
      );
      expect(queue.first.id, 's1');
    });
  });
}
