import 'package:googleapis/tasks/v1.dart' as gtasks;
import 'task_priority.dart';
import 'task_recurrence.dart';
import 'task_status.dart';

class TaskItemModel {
  const TaskItemModel({
    required this.id,
    required this.taskListId,
    required this.title,
    this.notes = '',
    this.priority = TaskPriority.none,
    TaskStatus? status,
    this.isCompleted = false,
    this.due,
    this.dueTime,
    this.repeatDays = const [],
    this.recurrence,
    this.isStarred = false,
    this.remindBeforeMinutes = 60,
    this.parent,
    this.position,
    this.updated,
    this.completedAt,
    this.subtasks = const [],
  }) : status = isCompleted
            ? TaskStatus.done
            : (status == null || status == TaskStatus.done
                ? TaskStatus.todo
                : status);

  final String id;
  final String taskListId;
  final String title;
  final String notes;
  final TaskPriority priority;
  final TaskStatus status;
  final bool isCompleted;
  final DateTime? due;

  /// Optional 24-hour local time string (`HH:mm`), persisted in Google Tasks
  /// `notes` as `[Time:HH.mm]` (and parsed from legacy `[T:HH:mm]`) because
  /// Google Tasks API v1 strips time from `due`.
  final String? dueTime;

  /// Optional sorted ISO weekdays (`1` = Mon .. `7` = Sun) for recurrence
  /// (legacy compatibility; prefer [recurrence]).
  final List<int> repeatDays;

  /// Full recurrence rule persisted in Google Tasks `notes` as
  /// `[Occurent:every 1 week on Mon,Wed,Fri; start=2026-12-19; end=2027-01-31]`.
  final TaskRecurrence? recurrence;

  /// Marks this task as special/starred (`[S]` in `notes`) so Focus Pin
  /// prioritizes it and shows its countdown timer only within
  /// [remindBeforeMinutes] before its deadline.
  final bool isStarred;

  /// Minutes before [dueDateTime] when the Focus Pin countdown timer activates
  /// for a starred task (`0` = always show timer). Persisted as `[W:60]`.
  final int remindBeforeMinutes;

  final String? parent;
  final String? position;
  final DateTime? updated;
  final DateTime? completedAt;
  final List<TaskItemModel> subtasks;

  static final RegExp _timeTagPattern = RegExp(
    r'^\[Time:([01]\d|2[0-3])[.:]([0-5]\d)\]\s*',
    caseSensitive: false,
  );
  static final RegExp _legacyTimeTagPattern = RegExp(
    r'^\[T:([01]\d|2[0-3]):([0-5]\d)\]\s*',
  );
  static final RegExp _occurentTagPattern = RegExp(
    r'^\[(?:Occurent|Occurrence|Recurrent):([^\]]+)\]\s*',
    caseSensitive: false,
  );
  static final RegExp _repeatTagPattern = RegExp(
    r'^\[R:([1-7](?:,[1-7])*)\]\s*',
  );
  static final RegExp _starredTagPattern = RegExp(r'^\[S\]\s*');
  static final RegExp _windowTagPattern = RegExp(r'^\[W:(\d{1,4})\]\s*');
  static final RegExp _validTimePattern = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$');

  static List<int> _normalizeRepeatDays(List<int> days) {
    final unique = days.where((d) => d >= 1 && d <= 7).toSet().toList()..sort();
    return unique;
  }

  /// Normalizes `HH:mm` or `HH.mm` into `HH:mm`, returning `null` if invalid.
  static String? normalizeTimeString(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim().replaceAll('.', ':');
    return _validTimePattern.hasMatch(trimmed) ? trimmed : null;
  }

  /// Extracts optional metadata tags (`[P1]`–`[P3]`, `[Status:doing]`,
  /// `[Status:blocked]`, `[Time:HH.mm]`, `[Occurent:...]`, legacy
  /// `[T:HH:mm]`/`[R:...]`, `[S]`, `[W:...]`) and clean user notes from raw
  /// Google Tasks `notes`.
  static ({
    TaskPriority priority,
    TaskStatus? status,
    String? dueTime,
    List<int> repeatDays,
    TaskRecurrence? recurrence,
    bool isStarred,
    int remindBeforeMinutes,
    String cleanNotes,
  }) parseTaskNotes(String? raw) {
    if (raw == null || raw.isEmpty) {
      return (
        priority: TaskPriority.none,
        status: null,
        dueTime: null,
        repeatDays: const [],
        recurrence: null,
        isStarred: false,
        remindBeforeMinutes: 60,
        cleanNotes: '',
      );
    }

    var working = raw.trimLeft();
    var priority = TaskPriority.none;
    TaskStatus? status;
    String? dueTime;
    List<int> repeatDays = const [];
    TaskRecurrence? recurrence;
    var isStarred = false;
    var remindBeforeMinutes = 60;
    var hasWindow = false;

    for (var i = 0; i < 10; i++) {
      final pParsed = TaskPriority.parseNotes(working);
      if (pParsed.priority != TaskPriority.none &&
          priority == TaskPriority.none) {
        priority = pParsed.priority;
        working = pParsed.cleanNotes;
        continue;
      }

      final statusParsed = TaskStatus.parseNotes(working);
      if (statusParsed.status != null && status == null) {
        status = statusParsed.status;
        working = statusParsed.cleanNotes;
        continue;
      }

      final tMatch = _timeTagPattern.firstMatch(working) ??
          _legacyTimeTagPattern.firstMatch(working);
      if (tMatch != null && dueTime == null) {
        dueTime = '${tMatch.group(1)}:${tMatch.group(2)}';
        working = working.substring(tMatch.end).trimLeft();
        continue;
      }

      final oMatch = _occurentTagPattern.firstMatch(working);
      if (oMatch != null && recurrence == null) {
        final parsedRecurrence = TaskRecurrence.tryParseTagValue(oMatch.group(1)!);
        if (parsedRecurrence != null) {
          recurrence = parsedRecurrence;
          repeatDays = parsedRecurrence.legacyRepeatDays;
        }
        working = working.substring(oMatch.end).trimLeft();
        continue;
      }

      final rMatch = _repeatTagPattern.firstMatch(working);
      if (rMatch != null && repeatDays.isEmpty && recurrence == null) {
        repeatDays = _normalizeRepeatDays(
          rMatch.group(1)!.split(',').map(int.parse).toList(),
        );
        recurrence = TaskRecurrence.fromLegacyDays(repeatDays);
        working = working.substring(rMatch.end).trimLeft();
        continue;
      }

      final sMatch = _starredTagPattern.firstMatch(working);
      if (sMatch != null && !isStarred) {
        isStarred = true;
        working = working.substring(sMatch.end).trimLeft();
        continue;
      }

      final wMatch = _windowTagPattern.firstMatch(working);
      if (wMatch != null && !hasWindow) {
        final parsedWindow = int.tryParse(wMatch.group(1)!);
        if (parsedWindow != null && parsedWindow >= 0) {
          remindBeforeMinutes = parsedWindow;
          hasWindow = true;
        }
        working = working.substring(wMatch.end).trimLeft();
        continue;
      }

      break;
    }

    return (
      priority: priority,
      status: status,
      dueTime: dueTime,
      repeatDays: repeatDays,
      recurrence: recurrence,
      isStarred: isStarred,
      remindBeforeMinutes: remindBeforeMinutes,
      cleanNotes: working,
    );
  }

  /// Combines priority, status (`[Status:doing]` / `[Status:blocked]`), due
  /// time (`[Time:HH.mm]`), recurrence (`[Occurent:...]`), starred flag,
  /// reminder window, and plain user notes into Google Tasks `notes`.
  ///
  /// Uses newlines between `[Time:...]` and `[Occurent:...]` (and notes) for
  /// clean readability inside Google Tasks.
  static String? composeTaskNotes(
    TaskPriority priority,
    String? dueTime,
    String? cleanNotes, {
    TaskStatus status = TaskStatus.todo,
    List<int> repeatDays = const [],
    TaskRecurrence? recurrence,
    bool isStarred = false,
    int remindBeforeMinutes = 60,
  }) {
    final lines = <String>[];
    final headerTokens = <String>[];
    if (priority != TaskPriority.none) {
      headerTokens.add(priority.tag);
    }
    if (status.tag.isNotEmpty) {
      headerTokens.add(status.tag);
    }
    if (isStarred) {
      headerTokens.add('[S]');
      if (remindBeforeMinutes >= 0 && remindBeforeMinutes != 60) {
        headerTokens.add('[W:$remindBeforeMinutes]');
      }
    }

    final normalizedTime = normalizeTimeString(dueTime);
    final effectiveRec = recurrence ?? TaskRecurrence.fromLegacyDays(repeatDays);

    if (normalizedTime != null) {
      if (headerTokens.isNotEmpty) {
        lines.add(headerTokens.join(' '));
      }
      lines.add('[Time:${normalizedTime.replaceAll(':', '.')}]');
      if (effectiveRec != null) {
        lines.add(effectiveRec.toTag());
      }
    } else if (effectiveRec != null) {
      if (headerTokens.isNotEmpty) {
        lines.add(headerTokens.join(' '));
      }
      lines.add(effectiveRec.toTag());
    } else if (headerTokens.isNotEmpty) {
      lines.add(headerTokens.join(' '));
    }

    final trimmedNotes = (cleanNotes ?? '').trim();
    if (trimmedNotes.isNotEmpty) {
      if (lines.isEmpty) {
        return trimmedNotes;
      }
      lines.add(trimmedNotes);
    }
    return lines.isEmpty ? null : lines.join('\n');
  }

  bool get isSubtask => parent != null && parent!.isNotEmpty;

  TaskRecurrence? get effectiveRecurrence =>
      recurrence ?? TaskRecurrence.fromLegacyDays(repeatDays);

  List<int> get effectiveRepeatDays =>
      recurrence != null ? recurrence!.legacyRepeatDays : _normalizeRepeatDays(repeatDays);

  bool get hasDueTime => normalizeTimeString(dueTime) != null;

  bool get hasRepeat => effectiveRecurrence != null;

  String get repeatLabel => effectiveRecurrence?.label ?? '';

  /// Computes the next occurrence calendar date matching [effectiveRecurrence].
  ///
  /// Returns `null` if the task does not repeat or the recurrence has reached
  /// its end date / occurrence count limit.
  DateTime? nextRepeatDate({DateTime? from, DateTime? now}) {
    final rec = effectiveRecurrence;
    if (rec == null) return null;
    return rec.nextDate(currentDue: from ?? due, now: now);
  }

  /// Returns whether [now] is within the reminder countdown window for a
  /// starred task.
  bool isInsideReminderWindow(DateTime now) {
    if (!isStarred || isCompleted) return false;
    final target = dueDateTime;
    if (target == null) return false;
    if (remindBeforeMinutes <= 0) return true;
    final windowStart = target.subtract(Duration(minutes: remindBeforeMinutes));
    return !now.isBefore(windowStart);
  }

  /// Full local deadline timestamp using [dueTime] when set, otherwise end of
  /// the due calendar day (`23:59:59.999`).
  DateTime? get dueDateTime {
    if (due == null) return null;
    if (hasDueTime) {
      final parts = dueTime!.trim().split(':');
      final hour = int.parse(parts[0]);
      final minute = int.parse(parts[1]);
      return DateTime(due!.year, due!.month, due!.day, hour, minute);
    }
    return DateTime(due!.year, due!.month, due!.day, 23, 59, 59, 999);
  }

  bool get isOverdue {
    if (due == null || isCompleted) return false;
    final now = DateTime.now();
    if (hasDueTime) {
      return dueDateTime!.isBefore(now);
    }
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due!.year, due!.month, due!.day);
    return dueDay.isBefore(today);
  }

  int get overdueDays {
    if (!isOverdue || due == null) return 0;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due!.year, due!.month, due!.day);
    return today.difference(dueDay).inDays;
  }

  bool get isDueToday {
    if (due == null) return false;
    final now = DateTime.now();
    return due!.year == now.year &&
        due!.month == now.month &&
        due!.day == now.day;
  }

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns `true` when this is a recurring task whose occurrence for today
  /// has already been completed and rescheduled to a future date.
  bool isRecurringCompletedToday([DateTime? now]) {
    if (isCompleted || !hasRepeat) return false;
    final rec = effectiveRecurrence!;
    final today = _dateOnly(now ?? DateTime.now());
    if (!rec.isCompletedOn(today)) return false;
    if (due == null) return false;
    return _dateOnly(due!).isAfter(today);
  }

  /// Returns `true` when this is a recurring task scheduled for a future day
  /// and NOT completed today (hidden from today's active pending list & widget).
  bool isFutureRecurring([DateTime? now]) {
    if (isCompleted || !hasRepeat || due == null) return false;
    final today = _dateOnly(now ?? DateTime.now());
    final dueDay = _dateOnly(due!);
    if (!dueDay.isAfter(today)) return false;
    return !isRecurringCompletedToday(now);
  }

  /// Returns `true` when this task should appear in the active pending list
  /// for today (includes non-recurring pending tasks, tasks due today, and
  /// overdue tasks).
  bool isPendingForToday([DateTime? now]) {
    if (isCompleted) return false;
    if (isRecurringCompletedToday(now)) return false;
    if (isFutureRecurring(now)) return false;
    return true;
  }

  /// Returns `true` when this task should appear as completed on [day] inside
  /// the calendar agenda (supports virtual "completed today" recurring tasks).
  bool isCompletedOnDate(DateTime day, {DateTime? now}) {
    final target = _dateOnly(day);
    if (isCompleted) {
      return due != null && _isSameDay(due!, target);
    }
    if (hasRepeat && effectiveRecurrence!.isCompletedOn(target)) {
      return true;
    }
    return false;
  }

  /// Returns `true` when this task should appear on [day] in the calendar view
  /// (keeps Calendar synced with the task list while also projecting future
  /// recurring occurrences onto future calendar days).
  bool isVisibleOnDate(DateTime day, {DateTime? now}) {
    final target = _dateOnly(day);
    final today = _dateOnly(now ?? DateTime.now());

    if (hasRepeat) {
      final rec = effectiveRecurrence!;
      // Explicitly skipped/deleted occurrence date
      if (rec.isExcludedOn(target)) return false;
      // Completed on this day (e.g. today after checking off)
      if (rec.isCompletedOn(target)) return true;
      // Direct due date match
      if (due != null && _isSameDay(due!, target)) return true;
      // Keep overdue recurring tasks visible on Today so Calendar matches Tasks
      if (_isSameDay(target, today) &&
          !isCompleted &&
          due != null &&
          _dateOnly(due!).isBefore(today)) {
        return true;
      }
      // Project future recurring occurrences onto future calendar days
      if (!isCompleted &&
          target.isAfter(today) &&
          rec.occursOnDate(target, currentDue: due)) {
        return true;
      }
      return false;
    }

    if (due != null && _isSameDay(due!, target)) return true;
    // Also show overdue non-recurring tasks on Today so Calendar matches Tasks
    if (_isSameDay(target, today) &&
        !isCompleted &&
        due != null &&
        _dateOnly(due!).isBefore(today)) {
      return true;
    }
    return false;
  }

  int get completedSubtaskCount =>
      subtasks.where((subtask) => subtask.isCompleted).length;

  /// Effective progress status, treating recurring tasks completed today as
  /// [TaskStatus.done].
  TaskStatus get effectiveStatus {
    if (isCompleted || isRecurringCompletedToday()) return TaskStatus.done;
    return status == TaskStatus.done ? TaskStatus.todo : status;
  }

  TaskItemModel copyWith({
    String? id,
    String? taskListId,
    String? title,
    String? notes,
    TaskPriority? priority,
    TaskStatus? status,
    bool? isCompleted,
    DateTime? due,
    bool clearDue = false,
    String? dueTime,
    bool clearDueTime = false,
    List<int>? repeatDays,
    TaskRecurrence? recurrence,
    bool clearRecurrence = false,
    bool? isStarred,
    int? remindBeforeMinutes,
    String? parent,
    bool clearParent = false,
    String? position,
    DateTime? updated,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    List<TaskItemModel>? subtasks,
  }) {
    final nextRecurrence =
        clearRecurrence ? null : (recurrence ?? this.recurrence);
    final nextRepeatDays = clearRecurrence
        ? const <int>[]
        : (repeatDays ??
            (recurrence != null ? recurrence.legacyRepeatDays : this.repeatDays));
    final bool nextIsCompleted;
    final TaskStatus nextStatus;
    if (status != null && isCompleted == null) {
      nextStatus = status;
      nextIsCompleted = status == TaskStatus.done;
    } else if (isCompleted != null && status == null) {
      nextIsCompleted = isCompleted;
      nextStatus = isCompleted
          ? TaskStatus.done
          : (this.status == TaskStatus.done ? TaskStatus.todo : this.status);
    } else if (status != null && isCompleted != null) {
      nextIsCompleted = isCompleted;
      nextStatus = isCompleted
          ? TaskStatus.done
          : (status == TaskStatus.done ? TaskStatus.todo : status);
    } else {
      nextIsCompleted = this.isCompleted;
      nextStatus = this.status;
    }
    return TaskItemModel(
      id: id ?? this.id,
      taskListId: taskListId ?? this.taskListId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      priority: priority ?? this.priority,
      status: nextStatus,
      isCompleted: nextIsCompleted,
      due: clearDue ? null : (due ?? this.due),
      dueTime: (clearDue || clearDueTime) ? null : (dueTime ?? this.dueTime),
      repeatDays: nextRepeatDays,
      recurrence: nextRecurrence,
      isStarred: isStarred ?? this.isStarred,
      remindBeforeMinutes: remindBeforeMinutes ?? this.remindBeforeMinutes,
      parent: clearParent ? null : (parent ?? this.parent),
      position: position ?? this.position,
      updated: updated ?? this.updated,
      completedAt:
          clearCompletedAt ? null : (completedAt ?? this.completedAt),
      subtasks: subtasks ?? this.subtasks,
    );
  }

  factory TaskItemModel.fromGoogle(
    gtasks.Task task, {
    required String taskListId,
  }) {
    final parsed = parseTaskNotes(task.notes);
    DateTime? dueDate;
    String? dueTime = parsed.dueTime;

    if (task.due != null) {
      final rawDue = DateTime.tryParse(task.due!);
      if (rawDue != null) {
        final localDue = rawDue.toLocal();
        dueDate = DateTime(localDue.year, localDue.month, localDue.day);
        if (dueTime == null && (rawDue.hour != 0 || rawDue.minute != 0)) {
          final hh = localDue.hour.toString().padLeft(2, '0');
          final mm = localDue.minute.toString().padLeft(2, '0');
          dueTime = '$hh:$mm';
        }
      }
    }

    final completed = task.status == 'completed';
    final resolvedStatus = completed
        ? TaskStatus.done
        : (parsed.status == null || parsed.status == TaskStatus.done
            ? TaskStatus.todo
            : parsed.status!);

    return TaskItemModel(
      id: task.id ?? '',
      taskListId: taskListId,
      title: task.title ?? '',
      notes: parsed.cleanNotes,
      priority: parsed.priority,
      status: resolvedStatus,
      isCompleted: completed,
      due: dueDate,
      dueTime: dueDate != null ? dueTime : null,
      repeatDays: parsed.repeatDays,
      recurrence: parsed.recurrence,
      isStarred: parsed.isStarred,
      remindBeforeMinutes: parsed.remindBeforeMinutes,
      parent: task.parent,
      position: task.position,
      updated: task.updated != null ? DateTime.tryParse(task.updated!) : null,
      completedAt:
          task.completed != null ? DateTime.tryParse(task.completed!) : null,
    );
  }

  gtasks.Task toGoogleTask() {
    return gtasks.Task(
      id: id.isEmpty ? null : id,
      title: title,
      notes: composeTaskNotes(
        priority,
        due != null ? dueTime : null,
        notes,
        status: isCompleted ? TaskStatus.done : status,
        repeatDays: repeatDays,
        recurrence: recurrence,
        isStarred: isStarred,
        remindBeforeMinutes: remindBeforeMinutes,
      ),
      status: isCompleted ? 'completed' : 'needsAction',
      due: due != null
          ? DateTime.utc(due!.year, due!.month, due!.day).toIso8601String()
          : null,
      parent: parent,
    );
  }

  Map<String, dynamic> toWidgetJson() => {
        'id': id,
        'taskListId': taskListId,
        'title': title,
        'notes': notes,
        'priority': priority.name,
        'status': effectiveStatus.name,
        'isCompleted': isCompleted,
        'due': due != null
            ? '${due!.year.toString().padLeft(4, '0')}-'
                '${due!.month.toString().padLeft(2, '0')}-'
                '${due!.day.toString().padLeft(2, '0')}'
            : null,
        'dueTime': due != null ? dueTime : null,
        'repeatDays': effectiveRepeatDays,
        'recurrence': effectiveRecurrence?.toJson(),
        'repeatLabel': repeatLabel,
        'isStarred': isStarred,
        'remindBeforeMinutes': remindBeforeMinutes,
        'isOverdue': isOverdue,
        'overdueDays': overdueDays,
        'isDueToday': isDueToday,
        'isCompletedToday': isRecurringCompletedToday(),
        'isFutureRecurring': isFutureRecurring(),
        'subtaskTotal': subtasks.length,
        'subtaskDone': completedSubtaskCount,
      };
}
