import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';

/// Task service facade backed exclusively by `hihuu-backend`
/// (`BackendWorkspaceClient`).
///
/// Hihuu owns the canonical task data in D1; optional two-way sync with
/// Google Tasks is handled server-side by `GoogleIntegrationAdapter`.
class GoogleTasksService {
  GoogleTasksService(
    GoogleAuthService authService, {
    this.promptIfNecessary = false,
    BackendWorkspaceClient? backendClient,
  }) : _backend = backendClient ?? BackendWorkspaceClient();

  final bool promptIfNecessary;
  final BackendWorkspaceClient _backend;

  /// Whether this service is configured to communicate with `hihuu-backend`.
  bool get isUsingBackend => _backend.isConfigured;

  BackendWorkspaceClient _requireBackend() {
    if (!_backend.isConfigured) {
      throw StateError(
        'Sinkronisasi task memerlukan Hihuu backend (API_BASE_URL belum dikonfigurasi).',
      );
    }
    return _backend;
  }

  // ---------------------------------------------------------------------------
  // Task Lists
  // ---------------------------------------------------------------------------

  Future<List<TaskListModel>> fetchTaskLists() =>
      _requireBackend().fetchTaskLists();

  Future<TaskListModel> createTaskList(
    String title, {
    String? id,
    String? icon,
    String? idempotencyKey,
  }) =>
      _requireBackend().createTaskList(
        title,
        id: id,
        icon: icon,
        idempotencyKey: idempotencyKey,
      );

  Future<TaskListModel> renameTaskList(
    String listId,
    String newTitle, {
    String? icon,
    String? idempotencyKey,
  }) =>
      _requireBackend().renameTaskList(
        listId,
        newTitle,
        icon: icon,
        idempotencyKey: idempotencyKey,
      );

  Future<TaskListModel> setTaskListArchived(
    String listId,
    bool isArchived, {
    String? idempotencyKey,
  }) =>
      _requireBackend().setTaskListArchived(
        listId,
        isArchived,
        idempotencyKey: idempotencyKey,
      );

  Future<void> deleteTaskList(
    String listId, {
    String? idempotencyKey,
  }) =>
      _requireBackend().deleteTaskList(listId, idempotencyKey: idempotencyKey);

  // ---------------------------------------------------------------------------
  // Tasks & Subtasks
  // ---------------------------------------------------------------------------

  /// Fetches tasks in [taskListId] and organizes subtasks under their parents.
  Future<List<TaskItemModel>> fetchTasks(
    String taskListId, {
    bool showCompleted = true,
  }) async {
    final flat = await _requireBackend().fetchTasks(
      taskListId,
      showCompleted: showCompleted,
    );
    return buildHierarchy(flat);
  }

  /// Groups flat tasks into parent tasks with nested [subtasks].
  static List<TaskItemModel> buildHierarchy(List<TaskItemModel> flat) {
    final Map<String, List<TaskItemModel>> childrenByParent = {};
    final List<TaskItemModel> roots = [];

    for (final task in flat) {
      if (task.isSubtask) {
        childrenByParent.putIfAbsent(task.parent!, () => []).add(task);
      } else {
        roots.add(task);
      }
    }

    int compareByPosition(TaskItemModel a, TaskItemModel b) {
      final posA = a.position ?? '';
      final posB = b.position ?? '';
      return posA.compareTo(posB);
    }

    roots.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      final prioCompare = a.priority.sortWeight.compareTo(b.priority.sortWeight);
      if (prioCompare != 0) return prioCompare;
      if (a.due != null && b.due != null) {
        final dueCompare = a.due!.compareTo(b.due!);
        if (dueCompare != 0) return dueCompare;
      } else if (a.due != null) {
        return -1;
      } else if (b.due != null) {
        return 1;
      }
      return compareByPosition(a, b);
    });

    return roots.map((root) {
      final children = childrenByParent[root.id];
      if (children == null || children.isEmpty) {
        return root;
      }
      children.sort(compareByPosition);
      return root.copyWith(subtasks: children);
    }).toList();
  }

  Future<TaskItemModel> createTask({
    String? id,
    required String taskListId,
    required String title,
    String notes = '',
    TaskPriority priority = TaskPriority.none,
    TaskStatus status = TaskStatus.todo,
    DateTime? due,
    String? dueTime,
    List<int> repeatDays = const [],
    TaskRecurrence? recurrence,
    bool isStarred = false,
    int remindBeforeMinutes = 60,
    String? parentId,
    String? idempotencyKey,
  }) =>
      _requireBackend().createTask(
        id: id,
        taskListId: taskListId,
        title: title,
        notes: notes,
        priority: priority,
        status: status,
        due: due,
        dueTime: dueTime,
        recurrence: recurrence,
        isStarred: isStarred,
        remindBeforeMinutes: remindBeforeMinutes,
        parentId: parentId,
        idempotencyKey: idempotencyKey,
      );

  Future<TaskItemModel> updateTask(
    TaskItemModel task, {
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) =>
      _requireBackend().updateTask(
        task,
        idempotencyKey: idempotencyKey,
        clientUpdatedAt: clientUpdatedAt,
        fieldUpdatedAt: fieldUpdatedAt,
      );

  Future<TaskItemModel> patchTaskFields({
    required String taskListId,
    required String taskId,
    required Map<String, Object?> fields,
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) =>
      _requireBackend().patchTaskFields(
        taskListId: taskListId,
        taskId: taskId,
        fields: fields,
        idempotencyKey: idempotencyKey,
        clientUpdatedAt: clientUpdatedAt,
        fieldUpdatedAt: fieldUpdatedAt,
      );

  Future<TaskItemModel> toggleTaskCompletion({
    required String taskListId,
    required String taskId,
    required bool completed,
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) =>
      _requireBackend().toggleTaskCompletion(
        taskListId: taskListId,
        taskId: taskId,
        completed: completed,
        idempotencyKey: idempotencyKey,
        clientUpdatedAt: clientUpdatedAt,
        fieldUpdatedAt: fieldUpdatedAt,
      );

  Future<TaskItemModel?> fetchTaskById({
    required String taskListId,
    required String taskId,
  }) async {
    try {
      final flat =
          await _requireBackend().fetchTasks(taskListId, showCompleted: true);
      for (final t in flat) {
        if (t.id == taskId) return t;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Advances a repeating [task] in place to its next scheduled occurrence
  /// date instead of creating a duplicate task.
  ///
  /// When the recurrence has reached its end date or occurrence count limit,
  /// the task is marked completed with its final `completedCount`.
  /// Returns the updated task, or `null` if [task] has no repeat schedule.
  Future<TaskItemModel?> advanceRepeatingTask(
    TaskItemModel task, {
    DateTime? nextDue,
    DateTime? completedDate,
  }) async {
    final rec = task.effectiveRecurrence;
    if (rec == null) return null;
    final doneDay = completedDate ?? DateTime.now();
    final targetDue = nextDue ?? task.nextRepeatDate(now: doneDay);
    final updatedRec = rec.markOccurrenceCompleted(completedDate: doneDay);

    if (targetDue == null) {
      final finished = task.copyWith(
        isCompleted: true,
        recurrence: updatedRec,
      );
      return updateTask(finished);
    }

    final rescheduled = task.copyWith(
      isCompleted: false,
      status: TaskStatus.todo,
      due: targetDue,
      recurrence: updatedRec,
    );
    return updateTask(rescheduled);
  }

  /// Reverts a recurring task that was completed today back to pending on
  /// [restoreDue] (defaults to today).
  Future<TaskItemModel?> revertRepeatingTaskCompletion(
    TaskItemModel task, {
    DateTime? restoreDue,
  }) async {
    final rec = task.effectiveRecurrence;
    if (rec == null) return null;
    final now = DateTime.now();
    final targetDue = restoreDue != null
        ? DateTime(restoreDue.year, restoreDue.month, restoreDue.day)
        : DateTime(now.year, now.month, now.day);
    final reverted = task.copyWith(
      isCompleted: false,
      due: targetDue,
      recurrence: rec.unmarkOccurrenceCompleted(),
    );
    return updateTask(reverted);
  }

  Future<void> deleteTask({
    required String taskListId,
    required String taskId,
    String? idempotencyKey,
  }) =>
      _requireBackend().deleteTask(
        taskListId: taskListId,
        taskId: taskId,
        idempotencyKey: idempotencyKey,
      );

  /// Moves a task within its list or under a different parent task.
  Future<TaskItemModel> moveTask({
    required String taskListId,
    required String taskId,
    String? previousTaskId,
    String? parentId,
  }) async {
    final existing = await fetchTaskById(
      taskListId: taskListId,
      taskId: taskId,
    );
    if (existing == null) {
      throw StateError('Task not found: $taskId');
    }
    return _requireBackend().updateTask(
      existing.copyWith(parent: parentId),
    );
  }
}
