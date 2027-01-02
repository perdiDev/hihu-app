import 'task_item_model.dart';
import 'task_priority.dart';
import 'task_status.dart';

enum TaskDateFilterMode {
  all,
  today,
  yesterday,
  last7Days,
  thisMonth,
  overdue,
  noDate,
  specificDate,
  dateRange,
}

enum TaskDateBasis {
  any,
  due,
  completed,
}

enum TaskSortOption {
  defaultOrder,
  dueSoonest,
  priorityHighFirst,
  completedNewest,
  completedOldest,
  titleAZ,
}

class TaskFilter {
  const TaskFilter({
    this.statuses = const {},
    this.priorities = const {},
    this.dateMode = TaskDateFilterMode.all,
    this.dateBasis = TaskDateBasis.any,
    this.specificDate,
    this.dateRangeStart,
    this.dateRangeEnd,
    this.starredOnly = false,
    this.recurringOnly = false,
    this.hasSubtasksOnly = false,
    this.sort = TaskSortOption.defaultOrder,
    this.showDates = true,
  });

  final Set<TaskStatus> statuses;
  final Set<TaskPriority> priorities;
  final TaskDateFilterMode dateMode;
  final TaskDateBasis dateBasis;
  final DateTime? specificDate;
  final DateTime? dateRangeStart;
  final DateTime? dateRangeEnd;
  final bool starredOnly;
  final bool recurringOnly;
  final bool hasSubtasksOnly;
  final TaskSortOption sort;
  final bool showDates;

  static const TaskFilter empty = TaskFilter();

  int get activeFilterCount {
    var count = 0;
    if (statuses.isNotEmpty) count++;
    if (priorities.isNotEmpty) count++;
    if (dateMode != TaskDateFilterMode.all) count++;
    if (dateBasis != TaskDateBasis.any && dateMode != TaskDateFilterMode.all) {
      count++;
    }
    if (starredOnly) count++;
    if (recurringOnly) count++;
    if (hasSubtasksOnly) count++;
    if (sort != TaskSortOption.defaultOrder) count++;
    return count;
  }

  bool get hasActiveFilters => activeFilterCount > 0;

  TaskFilter copyWith({
    Set<TaskStatus>? statuses,
    Set<TaskPriority>? priorities,
    TaskDateFilterMode? dateMode,
    TaskDateBasis? dateBasis,
    DateTime? specificDate,
    bool clearSpecificDate = false,
    DateTime? dateRangeStart,
    DateTime? dateRangeEnd,
    bool clearDateRange = false,
    bool? starredOnly,
    bool? recurringOnly,
    bool? hasSubtasksOnly,
    TaskSortOption? sort,
    bool? showDates,
  }) {
    return TaskFilter(
      statuses: statuses ?? this.statuses,
      priorities: priorities ?? this.priorities,
      dateMode: dateMode ?? this.dateMode,
      dateBasis: dateBasis ?? this.dateBasis,
      specificDate:
          clearSpecificDate ? null : (specificDate ?? this.specificDate),
      dateRangeStart:
          clearDateRange ? null : (dateRangeStart ?? this.dateRangeStart),
      dateRangeEnd: clearDateRange ? null : (dateRangeEnd ?? this.dateRangeEnd),
      starredOnly: starredOnly ?? this.starredOnly,
      recurringOnly: recurringOnly ?? this.recurringOnly,
      hasSubtasksOnly: hasSubtasksOnly ?? this.hasSubtasksOnly,
      sort: sort ?? this.sort,
      showDates: showDates ?? this.showDates,
    );
  }

  TaskFilter resetCriteria() => TaskFilter(showDates: showDates);

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns the effective completion timestamp for a task, if any.
  static DateTime? effectiveCompletedDate(TaskItemModel task, {DateTime? now}) {
    if (task.completedAt != null) return task.completedAt!.toLocal();
    if (task.isRecurringCompletedToday(now)) {
      return _dateOnly(now ?? DateTime.now());
    }
    return null;
  }

  DateTime? _targetDateFor(TaskItemModel task, DateTime now) {
    switch (dateBasis) {
      case TaskDateBasis.due:
        return task.due;
      case TaskDateBasis.completed:
        return effectiveCompletedDate(task, now: now);
      case TaskDateBasis.any:
        if (task.isCompleted || task.isRecurringCompletedToday(now)) {
          return effectiveCompletedDate(task, now: now) ?? task.due;
        }
        return task.due;
    }
  }

  bool _matchesDate(TaskItemModel task, DateTime now) {
    if (dateMode == TaskDateFilterMode.all) return true;

    final today = _dateOnly(now);

    if (dateMode == TaskDateFilterMode.overdue) {
      return task.isOverdue;
    }

    final target = _targetDateFor(task, now);
    if (dateMode == TaskDateFilterMode.noDate) {
      return target == null;
    }
    if (target == null) return false;
    final day = _dateOnly(target);

    switch (dateMode) {
      case TaskDateFilterMode.all:
      case TaskDateFilterMode.overdue:
      case TaskDateFilterMode.noDate:
        return true;
      case TaskDateFilterMode.today:
        return _isSameDay(day, today);
      case TaskDateFilterMode.yesterday:
        final yesterday = DateTime(today.year, today.month, today.day - 1);
        return _isSameDay(day, yesterday);
      case TaskDateFilterMode.last7Days:
        final start = DateTime(today.year, today.month, today.day - 6);
        return !day.isBefore(start) && !day.isAfter(today);
      case TaskDateFilterMode.thisMonth:
        return day.year == today.year && day.month == today.month;
      case TaskDateFilterMode.specificDate:
        if (specificDate == null) return true;
        return _isSameDay(day, _dateOnly(specificDate!));
      case TaskDateFilterMode.dateRange:
        if (dateRangeStart == null || dateRangeEnd == null) return true;
        final start = _dateOnly(dateRangeStart!);
        final end = _dateOnly(dateRangeEnd!);
        return !day.isBefore(start) && !day.isAfter(end);
    }
  }

  bool matches(TaskItemModel task, {DateTime? now}) {
    final referenceNow = now ?? DateTime.now();

    if (statuses.isNotEmpty && !statuses.contains(task.effectiveStatus)) {
      return false;
    }
    if (priorities.isNotEmpty && !priorities.contains(task.priority)) {
      return false;
    }
    if (starredOnly && !task.isStarred) return false;
    if (recurringOnly && !task.hasRepeat) return false;
    if (hasSubtasksOnly && task.subtasks.isEmpty) return false;
    if (!_matchesDate(task, referenceNow)) return false;

    return true;
  }

  List<TaskItemModel> apply(List<TaskItemModel> tasks, {DateTime? now}) {
    final referenceNow = now ?? DateTime.now();
    final filtered =
        tasks.where((t) => matches(t, now: referenceNow)).toList();

    switch (sort) {
      case TaskSortOption.defaultOrder:
        return filtered;
      case TaskSortOption.dueSoonest:
        filtered.sort((a, b) {
          final da = a.dueDateTime;
          final db = b.dueDateTime;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return da.compareTo(db);
        });
        return filtered;
      case TaskSortOption.priorityHighFirst:
        filtered.sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
        return filtered;
      case TaskSortOption.completedNewest:
        filtered.sort((a, b) {
          final ca = effectiveCompletedDate(a, now: referenceNow);
          final cb = effectiveCompletedDate(b, now: referenceNow);
          if (ca == null && cb == null) return 0;
          if (ca == null) return 1;
          if (cb == null) return -1;
          return cb.compareTo(ca);
        });
        return filtered;
      case TaskSortOption.completedOldest:
        filtered.sort((a, b) {
          final ca = effectiveCompletedDate(a, now: referenceNow);
          final cb = effectiveCompletedDate(b, now: referenceNow);
          if (ca == null && cb == null) return 0;
          if (ca == null) return 1;
          if (cb == null) return -1;
          return ca.compareTo(cb);
        });
        return filtered;
      case TaskSortOption.titleAZ:
        filtered.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
        return filtered;
    }
  }
}
