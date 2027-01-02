import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/task_filter.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/models/task_status.dart';

void main() {
  final now = DateTime(2027, 1, 10, 14, 0);

  TaskItemModel makeTask({
    required String id,
    String title = 'Task',
    TaskPriority priority = TaskPriority.none,
    TaskStatus status = TaskStatus.todo,
    bool isCompleted = false,
    DateTime? due,
    DateTime? completedAt,
    bool isStarred = false,
    List<int> repeatDays = const [],
    List<TaskItemModel> subtasks = const [],
  }) {
    return TaskItemModel(
      id: id,
      taskListId: 'list-1',
      title: title,
      priority: priority,
      status: status,
      isCompleted: isCompleted,
      due: due,
      completedAt: completedAt,
      isStarred: isStarred,
      repeatDays: repeatDays,
      subtasks: subtasks,
    );
  }

  group('TaskFilter', () {
    test('filters completed tasks by specific completed date', () {
      final tasks = [
        makeTask(
          id: 'old',
          isCompleted: true,
          completedAt: DateTime(2026, 12, 20, 9, 30),
        ),
        makeTask(
          id: 'today',
          isCompleted: true,
          completedAt: DateTime(2027, 1, 10, 10, 0),
        ),
        makeTask(
          id: 'pending-same-due',
          due: DateTime(2026, 12, 20),
        ),
      ];

      final filter = TaskFilter(
        dateBasis: TaskDateBasis.completed,
        dateMode: TaskDateFilterMode.specificDate,
        specificDate: DateTime(2026, 12, 20),
      );

      final result = filter.apply(tasks, now: now);
      expect(result.map((t) => t.id), ['old']);
    });

    test('filters by date range using auto basis', () {
      final tasks = [
        makeTask(id: 'before', due: DateTime(2027, 1, 1)),
        makeTask(id: 'in-due', due: DateTime(2027, 1, 5)),
        makeTask(
          id: 'in-completed',
          isCompleted: true,
          completedAt: DateTime(2027, 1, 7, 18, 0),
        ),
        makeTask(id: 'after', due: DateTime(2027, 1, 12)),
      ];

      final filter = TaskFilter(
        dateMode: TaskDateFilterMode.dateRange,
        dateRangeStart: DateTime(2027, 1, 4),
        dateRangeEnd: DateTime(2027, 1, 8),
      );

      final result = filter.apply(tasks, now: now);
      expect(result.map((t) => t.id), ['in-due', 'in-completed']);
    });

    test('filters by last 7 days, yesterday, and no date', () {
      final tasks = [
        makeTask(id: 'no-date'),
        makeTask(id: 'yesterday', due: DateTime(2027, 1, 9)),
        makeTask(id: 'day-6', due: DateTime(2027, 1, 4)),
        makeTask(id: 'day-8', due: DateTime(2027, 1, 2)),
      ];

      expect(
        const TaskFilter(dateMode: TaskDateFilterMode.noDate)
            .apply(tasks, now: now)
            .map((t) => t.id),
        ['no-date'],
      );
      expect(
        const TaskFilter(dateMode: TaskDateFilterMode.yesterday)
            .apply(tasks, now: now)
            .map((t) => t.id),
        ['yesterday'],
      );
      expect(
        const TaskFilter(dateMode: TaskDateFilterMode.last7Days)
            .apply(tasks, now: now)
            .map((t) => t.id),
        ['yesterday', 'day-6'],
      );
    });

    test('combines status, priority, starred, recurring, and subtasks', () {
      final sub = makeTask(id: 'sub-1');
      final match = makeTask(
        id: 'match',
        status: TaskStatus.inProgress,
        priority: TaskPriority.high,
        isStarred: true,
        repeatDays: const [1, 3],
        subtasks: [sub],
      );
      final wrongPriority = makeTask(
        id: 'wrong-prio',
        status: TaskStatus.inProgress,
        priority: TaskPriority.low,
        isStarred: true,
        repeatDays: const [1, 3],
        subtasks: [sub],
      );

      final filter = const TaskFilter(
        statuses: {TaskStatus.inProgress},
        priorities: {TaskPriority.high},
        starredOnly: true,
        recurringOnly: true,
        hasSubtasksOnly: true,
      );

      final result = filter.apply([match, wrongPriority], now: now);
      expect(result.map((t) => t.id), ['match']);
      expect(filter.activeFilterCount, 5);
    });

    test('sorts by completedNewest, completedOldest, priority, and title', () {
      final a = makeTask(
        id: 'a',
        title: 'Beta',
        priority: TaskPriority.low,
        isCompleted: true,
        completedAt: DateTime(2027, 1, 2, 10, 0),
      );
      final b = makeTask(
        id: 'b',
        title: 'Alpha',
        priority: TaskPriority.high,
        isCompleted: true,
        completedAt: DateTime(2027, 1, 9, 10, 0),
      );
      final c = makeTask(
        id: 'c',
        title: 'Gamma',
        priority: TaskPriority.none,
      );

      expect(
        const TaskFilter(sort: TaskSortOption.completedNewest)
            .apply([a, b, c], now: now)
            .map((t) => t.id),
        ['b', 'a', 'c'],
      );
      expect(
        const TaskFilter(sort: TaskSortOption.completedOldest)
            .apply([a, b, c], now: now)
            .map((t) => t.id),
        ['a', 'b', 'c'],
      );
      expect(
        const TaskFilter(sort: TaskSortOption.priorityHighFirst)
            .apply([a, b, c], now: now)
            .map((t) => t.id),
        ['b', 'a', 'c'],
      );
      expect(
        const TaskFilter(sort: TaskSortOption.titleAZ)
            .apply([a, b, c], now: now)
            .map((t) => t.id),
        ['b', 'a', 'c'],
      );
    });

    test('resetCriteria preserves showDates toggle', () {
      const filter = TaskFilter(
        starredOnly: true,
        sort: TaskSortOption.titleAZ,
        showDates: false,
      );
      final reset = filter.resetCriteria();
      expect(reset.hasActiveFilters, isFalse);
      expect(reset.showDates, isFalse);
    });
  });
}
