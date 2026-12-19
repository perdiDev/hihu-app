import 'package:googleapis/tasks/v1.dart' as gtasks;
import 'task_priority.dart';

class TaskItemModel {
  const TaskItemModel({
    required this.id,
    required this.taskListId,
    required this.title,
    this.notes = '',
    this.priority = TaskPriority.none,
    this.isCompleted = false,
    this.due,
    this.dueTime,
    this.repeatDays = const [],
    this.isStarred = false,
    this.remindBeforeMinutes = 60,
    this.parent,
    this.position,
    this.updated,
    this.completedAt,
    this.subtasks = const [],
  });

  final String id;
  final String taskListId;
  final String title;
  final String notes;
  final TaskPriority priority;
  final bool isCompleted;
  final DateTime? due;

  /// Optional 24-hour local time string (`HH:mm`), persisted in Google Tasks
  /// `notes` as `[T:HH:mm]` because Google Tasks API v1 strips time from `due`.
  final String? dueTime;

  /// Optional sorted ISO weekdays (`1` = Mon .. `7` = Sun) for recurrence,
  /// persisted in Google Tasks `notes` as `[R:1,2,3,4,5]`.
  final List<int> repeatDays;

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
    r'^\[T:([01]\d|2[0-3]):([0-5]\d)\]\s*',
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

  /// Extracts optional metadata tags (`[P1]`–`[P3]`, `[T:HH:mm]`, `[R:...]`,
  /// `[S]`, `[W:...]`) and clean user notes from raw Google Tasks `notes`.
  static ({
    TaskPriority priority,
    String? dueTime,
    List<int> repeatDays,
    bool isStarred,
    int remindBeforeMinutes,
    String cleanNotes,
  }) parseTaskNotes(String? raw) {
    if (raw == null || raw.isEmpty) {
      return (
        priority: TaskPriority.none,
        dueTime: null,
        repeatDays: const [],
        isStarred: false,
        remindBeforeMinutes: 60,
        cleanNotes: '',
      );
    }

    var working = raw;
    var priority = TaskPriority.none;
    String? dueTime;
    List<int> repeatDays = const [];
    var isStarred = false;
    var remindBeforeMinutes = 60;
    var hasWindow = false;

    for (var i = 0; i < 6; i++) {
      final pParsed = TaskPriority.parseNotes(working);
      if (pParsed.priority != TaskPriority.none &&
          priority == TaskPriority.none) {
        priority = pParsed.priority;
        working = pParsed.cleanNotes;
        continue;
      }

      final tMatch = _timeTagPattern.firstMatch(working);
      if (tMatch != null && dueTime == null) {
        dueTime = '${tMatch.group(1)}:${tMatch.group(2)}';
        working = working.substring(tMatch.end).trimLeft();
        continue;
      }

      final rMatch = _repeatTagPattern.firstMatch(working);
      if (rMatch != null && repeatDays.isEmpty) {
        repeatDays = _normalizeRepeatDays(
          rMatch.group(1)!.split(',').map(int.parse).toList(),
        );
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
      dueTime: dueTime,
      repeatDays: repeatDays,
      isStarred: isStarred,
      remindBeforeMinutes: remindBeforeMinutes,
      cleanNotes: working,
    );
  }

  /// Combines priority, due time, repeat weekdays, starred flag, reminder
  /// window, and plain user notes into Google Tasks `notes`.
  static String? composeTaskNotes(
    TaskPriority priority,
    String? dueTime,
    String? cleanNotes, {
    List<int> repeatDays = const [],
    bool isStarred = false,
    int remindBeforeMinutes = 60,
  }) {
    final parts = <String>[];
    if (priority != TaskPriority.none) {
      parts.add(priority.tag);
    }
    final normalizedTime = dueTime?.trim();
    if (normalizedTime != null && _validTimePattern.hasMatch(normalizedTime)) {
      parts.add('[T:$normalizedTime]');
    }
    final normalizedDays = _normalizeRepeatDays(repeatDays);
    if (normalizedDays.isNotEmpty) {
      parts.add('[R:${normalizedDays.join(',')}]');
    }
    if (isStarred) {
      parts.add('[S]');
      if (remindBeforeMinutes >= 0 && remindBeforeMinutes != 60) {
        parts.add('[W:$remindBeforeMinutes]');
      }
    }
    final trimmedNotes = (cleanNotes ?? '').trim();
    if (trimmedNotes.isNotEmpty) {
      parts.add(trimmedNotes);
    }
    return parts.isEmpty ? null : parts.join(' ');
  }

  static const List<String> _weekdayShortLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  bool get isSubtask => parent != null && parent!.isNotEmpty;

  bool get hasDueTime =>
      dueTime != null && _validTimePattern.hasMatch(dueTime!.trim());

  bool get hasRepeat => repeatDays.isNotEmpty;

  String get repeatLabel {
    final days = _normalizeRepeatDays(repeatDays);
    if (days.isEmpty) return '';
    if (days.length == 7) return 'Daily';
    if (days.length == 5 &&
        days[0] == 1 &&
        days[1] == 2 &&
        days[2] == 3 &&
        days[3] == 4 &&
        days[4] == 5) {
      return 'Mon–Fri';
    }
    if (days.length == 2 && days[0] == 6 && days[1] == 7) {
      return 'Weekends';
    }
    return days.map((d) => _weekdayShortLabels[d - 1]).join(', ');
  }

  /// Computes the next occurrence calendar date matching [repeatDays].
  ///
  /// When [from] is provided, the returned date is strictly after [from].
  /// Otherwise, it is strictly after the later of [due] and today ([now]),
  /// so completing an overdue repeating task skips straight to the next
  /// upcoming occurrence instead of creating another overdue date.
  DateTime? nextRepeatDate({DateTime? from, DateTime? now}) {
    final days = _normalizeRepeatDays(repeatDays);
    if (days.isEmpty) return null;

    final DateTime anchor;
    if (from != null) {
      anchor = from;
    } else {
      final today = now ?? DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      if (due != null) {
        final dueDate = DateTime(due!.year, due!.month, due!.day);
        anchor = dueDate.isAfter(todayDate) ? dueDate : todayDate;
      } else {
        anchor = todayDate;
      }
    }

    var candidate = DateTime(anchor.year, anchor.month, anchor.day);
    for (var i = 1; i <= 7; i++) {
      candidate = candidate.add(const Duration(days: 1));
      if (days.contains(candidate.weekday)) {
        return candidate;
      }
    }
    return null;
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

  int get completedSubtaskCount =>
      subtasks.where((subtask) => subtask.isCompleted).length;

  TaskItemModel copyWith({
    String? id,
    String? taskListId,
    String? title,
    String? notes,
    TaskPriority? priority,
    bool? isCompleted,
    DateTime? due,
    bool clearDue = false,
    String? dueTime,
    bool clearDueTime = false,
    List<int>? repeatDays,
    bool? isStarred,
    int? remindBeforeMinutes,
    String? parent,
    String? position,
    DateTime? updated,
    DateTime? completedAt,
    List<TaskItemModel>? subtasks,
  }) {
    return TaskItemModel(
      id: id ?? this.id,
      taskListId: taskListId ?? this.taskListId,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      priority: priority ?? this.priority,
      isCompleted: isCompleted ?? this.isCompleted,
      due: clearDue ? null : (due ?? this.due),
      dueTime: (clearDue || clearDueTime) ? null : (dueTime ?? this.dueTime),
      repeatDays: repeatDays ?? this.repeatDays,
      isStarred: isStarred ?? this.isStarred,
      remindBeforeMinutes: remindBeforeMinutes ?? this.remindBeforeMinutes,
      parent: parent ?? this.parent,
      position: position ?? this.position,
      updated: updated ?? this.updated,
      completedAt: completedAt ?? this.completedAt,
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

    return TaskItemModel(
      id: task.id ?? '',
      taskListId: taskListId,
      title: task.title ?? '',
      notes: parsed.cleanNotes,
      priority: parsed.priority,
      isCompleted: task.status == 'completed',
      due: dueDate,
      dueTime: dueDate != null ? dueTime : null,
      repeatDays: parsed.repeatDays,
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
        repeatDays: repeatDays,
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
        'isCompleted': isCompleted,
        'due': due != null
            ? '${due!.year.toString().padLeft(4, '0')}-'
                '${due!.month.toString().padLeft(2, '0')}-'
                '${due!.day.toString().padLeft(2, '0')}'
            : null,
        'dueTime': due != null ? dueTime : null,
        'repeatDays': repeatDays,
        'repeatLabel': repeatLabel,
        'isStarred': isStarred,
        'remindBeforeMinutes': remindBeforeMinutes,
        'isOverdue': isOverdue,
        'overdueDays': overdueDays,
        'isDueToday': isDueToday,
        'subtaskTotal': subtasks.length,
        'subtaskDone': completedSubtaskCount,
      };
}
