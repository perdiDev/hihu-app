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
  final String? parent;
  final String? position;
  final DateTime? updated;
  final DateTime? completedAt;
  final List<TaskItemModel> subtasks;

  bool get isSubtask => parent != null && parent!.isNotEmpty;

  bool get isOverdue {
    if (due == null || isCompleted) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due!.year, due!.month, due!.day);
    return dueDay.isBefore(today);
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
    final parsed = TaskPriority.parseNotes(task.notes);
    return TaskItemModel(
      id: task.id ?? '',
      taskListId: taskListId,
      title: task.title ?? '',
      notes: parsed.cleanNotes,
      priority: parsed.priority,
      isCompleted: task.status == 'completed',
      due: task.due != null ? DateTime.tryParse(task.due!)?.toLocal() : null,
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
      notes: TaskPriority.composeNotes(priority, notes),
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
        'isOverdue': isOverdue,
        'isDueToday': isDueToday,
        'subtaskTotal': subtasks.length,
        'subtaskDone': completedSubtaskCount,
      };
}
