import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/task_item_model.dart';
import 'package:gtask_widget/models/task_list_model.dart';
import 'package:gtask_widget/models/task_priority.dart';
import 'package:gtask_widget/models/task_recurrence.dart';
import 'package:gtask_widget/providers/tasks_controller.dart';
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

    test('composes priority, valid time tag, and notes with newline format', () {
      expect(
        TaskItemModel.composeTaskNotes(
          TaskPriority.high,
          '18:45',
          'Send report',
        ),
        '[P1]\n[Time:18.45]\nSend report',
      );
      expect(
        TaskItemModel.composeTaskNotes(TaskPriority.none, '12:23', ''),
        '[Time:12.23]',
      );
      expect(
        TaskItemModel.composeTaskNotes(TaskPriority.none, '99:99', 'Note'),
        'Note',
      );
    });

    test('parses legacy tags and composes [Time:HH.mm] enter [Occurent:...]', () {
      final parsedLegacy = TaskItemModel.parseTaskNotes(
        '[P1] [T:17:00] [R:1,2,3,4,5] [S] [W:30] Absen pulang kerja',
      );
      expect(parsedLegacy.priority, TaskPriority.high);
      expect(parsedLegacy.dueTime, '17:00');
      expect(parsedLegacy.repeatDays, [1, 2, 3, 4, 5]);
      expect(parsedLegacy.recurrence?.frequency, RecurrenceFrequency.week);
      expect(parsedLegacy.recurrence?.daysOfWeek, [1, 2, 3, 4, 5]);
      expect(parsedLegacy.isStarred, isTrue);
      expect(parsedLegacy.remindBeforeMinutes, 30);
      expect(parsedLegacy.cleanNotes, 'Absen pulang kerja');

      final composed = TaskItemModel.composeTaskNotes(
        TaskPriority.high,
        '12:23',
        'Absen pulang kerja',
        repeatDays: [5, 1, 3, 2, 4, 4],
        isStarred: true,
        remindBeforeMinutes: 60,
      );
      expect(
        composed,
        '[P1] [S]\n[Time:12.23]\n[Occurent:every 1 week on Mon,Tue,Wed,Thu,Fri]\nAbsen pulang kerja',
      );

      final roundTrip = TaskItemModel.parseTaskNotes(composed);
      expect(roundTrip.priority, TaskPriority.high);
      expect(roundTrip.isStarred, isTrue);
      expect(roundTrip.dueTime, '12:23');
      expect(roundTrip.recurrence?.daysOfWeek, [1, 2, 3, 4, 5]);
      expect(roundTrip.cleanNotes, 'Absen pulang kerja');
    });

    test('parses and composes full [Occurent:...] rules with start, end, and count', () {
      final byDate = TaskItemModel.parseTaskNotes(
        '[Time:12.23]\n[Occurent:every 2 weeks on Mon,Wed,Fri; start=2026-12-19; end=2027-01-31]\nStandup',
      );
      expect(byDate.dueTime, '12:23');
      expect(byDate.cleanNotes, 'Standup');
      expect(byDate.recurrence, isNotNull);
      expect(byDate.recurrence!.frequency, RecurrenceFrequency.week);
      expect(byDate.recurrence!.interval, 2);
      expect(byDate.recurrence!.daysOfWeek, [1, 3, 5]);
      expect(byDate.recurrence!.startDate, DateTime(2026, 12, 19));
      expect(byDate.recurrence!.endType, RecurrenceEndType.onDate);
      expect(byDate.recurrence!.endDate, DateTime(2027, 1, 31));

      expect(
        TaskItemModel.composeTaskNotes(
          TaskPriority.none,
          '12:23',
          'Standup',
          recurrence: byDate.recurrence,
        ),
        '[Time:12.23]\n[Occurent:every 2 weeks on Mon,Wed,Fri; start=2026-12-19; end=2027-01-31]\nStandup',
      );

      final byCount = TaskRecurrence(
        frequency: RecurrenceFrequency.month,
        interval: 1,
        dayOfMonth: 15,
        startDate: DateTime(2026, 12, 15),
        endType: RecurrenceEndType.afterCount,
        maxOccurrences: 6,
        completedCount: 2,
      );
      final encoded = TaskItemModel.composeTaskNotes(
        TaskPriority.none,
        '09:00',
        'Pay rent',
        recurrence: byCount,
      );
      expect(
        encoded,
        '[Time:09.00]\n[Occurent:every 1 month on day 15; start=2026-12-15; count=6; done=2]\nPay rent',
      );

      final parsedCount = TaskItemModel.parseTaskNotes(encoded);
      expect(parsedCount.recurrence, byCount);
      expect(
        TaskRecurrence.tryFromJsonString(byCount.toJsonString()),
        byCount,
      );
    });

    test('enforces end date, occurrence count, and month/year clamping', () {
      final endingByDate = TaskRecurrence(
        frequency: RecurrenceFrequency.day,
        interval: 2,
        startDate: DateTime(2026, 12, 19),
        endType: RecurrenceEndType.onDate,
        endDate: DateTime(2026, 12, 22),
      );
      expect(
        endingByDate.nextDate(
          currentDue: DateTime(2026, 12, 19),
          now: DateTime(2026, 12, 19),
        ),
        DateTime(2026, 12, 21),
      );
      expect(
        endingByDate.nextDate(
          currentDue: DateTime(2026, 12, 21),
          now: DateTime(2026, 12, 21),
        ),
        isNull,
      );

      final endingByCount = TaskRecurrence(
        frequency: RecurrenceFrequency.day,
        interval: 1,
        startDate: DateTime(2026, 12, 19),
        endType: RecurrenceEndType.afterCount,
        maxOccurrences: 3,
        completedCount: 1,
      );
      expect(
        endingByCount.nextDate(
          currentDue: DateTime(2026, 12, 19),
          now: DateTime(2026, 12, 19),
        ),
        DateTime(2026, 12, 20),
      );
      expect(
        endingByCount.markOccurrenceCompleted().nextDate(
          currentDue: DateTime(2026, 12, 20),
          now: DateTime(2026, 12, 20),
        ),
        isNull,
      );

      final monthEnd = TaskRecurrence(
        frequency: RecurrenceFrequency.month,
        interval: 1,
        dayOfMonth: 31,
        startDate: DateTime(2027, 1, 31),
      );
      expect(
        monthEnd.nextDate(
          currentDue: DateTime(2027, 1, 31),
          now: DateTime(2027, 1, 31),
        ),
        DateTime(2027, 2, 28),
      );

      final leapYear = TaskRecurrence(
        frequency: RecurrenceFrequency.year,
        interval: 1,
        startDate: DateTime(2024, 2, 29),
      );
      expect(
        leapYear.nextDate(
          currentDue: DateTime(2024, 2, 29),
          now: DateTime(2024, 2, 29),
        ),
        DateTime(2025, 2, 28),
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

  group('Custom drag-and-drop ordering', () {
    test('applyTaskOrder places ordered pending tasks first and keeps completed last', () {
      const tasks = [
        TaskItemModel(id: 'a', taskListId: 'l1', title: 'A', priority: TaskPriority.high),
        TaskItemModel(id: 'b', taskListId: 'l1', title: 'B', priority: TaskPriority.low),
        TaskItemModel(id: 'c', taskListId: 'l1', title: 'C'),
        TaskItemModel(id: 'd', taskListId: 'l1', title: 'D', isCompleted: true),
        TaskItemModel(id: 'new1', taskListId: 'l1', title: 'New'),
      ];

      final reordered = TasksController.applyTaskOrder(tasks, ['c', 'b', 'a']);
      expect(
        reordered.map((t) => t.id).toList(),
        ['c', 'b', 'a', 'new1', 'd'],
      );
    });

    test('applyTaskOrder keeps original order when saved order is empty', () {
      const tasks = [
        TaskItemModel(id: 'a', taskListId: 'l1', title: 'A'),
        TaskItemModel(id: 'b', taskListId: 'l1', title: 'B'),
      ];

      final unchanged = TasksController.applyTaskOrder(tasks, const []);
      expect(unchanged.map((t) => t.id).toList(), ['a', 'b']);
    });

    test('applyTaskListOrder respects custom order and appends new lists', () {
      const lists = [
        TaskListModel(id: 'l1', title: 'Work'),
        TaskListModel(id: 'l2', title: 'Personal'),
        TaskListModel(id: 'l3', title: 'Groceries'),
        TaskListModel(id: 'l4', title: 'Ideas'),
      ];

      final reordered = TasksController.applyTaskListOrder(lists, ['l3', 'l1']);
      expect(
        reordered.map((l) => l.id).toList(),
        ['l3', 'l1', 'l2', 'l4'],
      );
    });
  });

  group('Recurring visibility, lastDone, and calendar sync', () {
    test('round-trips lastDone in [Occurent:...] tag and JSON', () {
      final rec = TaskRecurrence(
        frequency: RecurrenceFrequency.day,
        interval: 1,
        startDate: DateTime(2026, 12, 1),
        completedCount: 3,
        lastCompletedDate: DateTime(2026, 12, 20),
      );

      final tag = rec.toTag();
      expect(tag, contains('lastDone=2026-12-20'));
      final parsed = TaskRecurrence.tryParseTagValue(
        tag.substring('[Occurent:'.length, tag.length - 1),
      );
      expect(parsed, rec);
      expect(parsed?.isCompletedOn(DateTime(2026, 12, 20)), isTrue);
      expect(parsed?.isCompletedOn(DateTime(2026, 12, 21)), isFalse);

      final fromJson = TaskRecurrence.fromJson(rec.toJson());
      expect(fromJson, rec);
    });

    test('markOccurrenceCompleted and unmarkOccurrenceCompleted toggle state', () {
      const rec = TaskRecurrence(frequency: RecurrenceFrequency.day);
      final done = rec.markOccurrenceCompleted(
        completedDate: DateTime(2026, 12, 20),
      );
      expect(done.completedCount, 1);
      expect(done.lastCompletedDate, DateTime(2026, 12, 20));

      final undone = done.unmarkOccurrenceCompleted();
      expect(undone.completedCount, 0);
      expect(undone.lastCompletedDate, isNull);
    });

    test('shows completed recurring task today and hides future occurrence', () {
      final today = DateTime(2026, 12, 20);
      final tomorrow = DateTime(2026, 12, 21);

      final doneToday = TaskItemModel(
        id: 'rd1',
        taskListId: 'l1',
        title: 'Olahraga',
        due: tomorrow,
        recurrence: TaskRecurrence(
          frequency: RecurrenceFrequency.day,
          completedCount: 1,
          lastCompletedDate: today,
        ),
      );

      expect(doneToday.isRecurringCompletedToday(today), isTrue);
      expect(doneToday.isPendingForToday(today), isFalse);
      expect(doneToday.isFutureRecurring(today), isFalse);

      // Calendar stays synced: completed on today, pending on tomorrow
      expect(doneToday.isVisibleOnDate(today, now: today), isTrue);
      expect(doneToday.isCompletedOnDate(today, now: today), isTrue);
      expect(doneToday.isVisibleOnDate(tomorrow, now: today), isTrue);
      expect(doneToday.isCompletedOnDate(tomorrow, now: today), isFalse);

      // Next day: no longer "completed today", becomes pending for today
      expect(doneToday.isRecurringCompletedToday(tomorrow), isFalse);
      expect(doneToday.isPendingForToday(tomorrow), isTrue);
    });

    test('hides future recurring task from pending today & widget queue', () {
      final today = DateTime(2026, 12, 20);
      final nextWeek = DateTime(2026, 12, 27);

      final future = TaskItemModel(
        id: 'rf1',
        taskListId: 'l1',
        title: 'Bayar listrik',
        due: nextWeek,
        recurrence: const TaskRecurrence(
          frequency: RecurrenceFrequency.week,
          daysOfWeek: [7],
        ),
      );

      expect(future.isFutureRecurring(today), isTrue);
      expect(future.isPendingForToday(today), isFalse);
      expect(future.isRecurringCompletedToday(today), isFalse);
      expect(
        WidgetBridgeService.resolveFocusQueue([future], now: today),
        isEmpty,
      );

      // Calendar still projects it onto its scheduled day
      expect(future.isVisibleOnDate(today, now: today), isFalse);
      expect(future.isVisibleOnDate(nextWeek, now: today), isTrue);
      expect(
        future.isVisibleOnDate(DateTime(2027, 1, 3), now: today),
        isTrue,
      );
    });

    test('supports skip/excludedDates and endBefore for recurring deletes', () {
      final start = DateTime(2026, 12, 20);
      final skippedDay = DateTime(2026, 12, 21);
      final afterSkip = DateTime(2026, 12, 22);

      final rec = TaskRecurrence(
        frequency: RecurrenceFrequency.day,
        startDate: start,
      ).excludeDate(skippedDay);

      final tag = rec.toTag();
      expect(tag, contains('skip=2026-12-21'));
      final parsed = TaskRecurrence.tryParseTagValue(
        tag.substring('[Occurent:'.length, tag.length - 1),
      );
      expect(parsed, rec);
      expect(parsed?.isExcludedOn(skippedDay), isTrue);
      expect(parsed?.occursOnDate(skippedDay, currentDue: start), isFalse);
      expect(
        parsed?.nextDate(currentDue: start, now: start),
        afterSkip,
      );

      final task = TaskItemModel(
        id: 'rx1',
        taskListId: 'l1',
        title: 'Minum vitamin',
        due: start,
        recurrence: parsed,
      );
      expect(task.isVisibleOnDate(skippedDay, now: start), isFalse);
      expect(task.isVisibleOnDate(afterSkip, now: start), isTrue);

      final ended = parsed!.endBefore(DateTime(2026, 12, 25));
      expect(ended.endType, RecurrenceEndType.onDate);
      expect(ended.endDate, DateTime(2026, 12, 24));
      expect(ended.occursOnDate(DateTime(2026, 12, 24), currentDue: start), isTrue);
      expect(ended.occursOnDate(DateTime(2026, 12, 25), currentDue: start), isFalse);
    });
  });
}
