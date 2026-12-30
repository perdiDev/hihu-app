import 'package:googleapis/tasks/v1.dart' as gtasks;
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';

class GoogleTasksService {
  GoogleTasksService(
    this._authService, {
    this.promptIfNecessary = false,
    BackendWorkspaceClient? backendClient,
  }) : _backend = backendClient ?? BackendWorkspaceClient();

  final GoogleAuthService _authService;
  final bool promptIfNecessary;
  final BackendWorkspaceClient _backend;

  bool get _useBackend => _backend.isConfigured;

  Future<T> _withApi<T>(Future<T> Function(gtasks.TasksApi api) action) async {
    final client = _authService.createAuthClient(
      scopes: const [GoogleAuthService.tasksScope],
      promptIfNecessary: promptIfNecessary,
    );
    try {
      final api = gtasks.TasksApi(client);
      return await action(api);
    } finally {
      client.close();
    }
  }

  // ---------------------------------------------------------------------------
  // Task Lists
  // ---------------------------------------------------------------------------

  Future<List<TaskListModel>> fetchTaskLists() async {
    if (_useBackend) return _backend.fetchTaskLists();
    return _withApi((api) async {
      final response = await api.tasklists.list(maxResults: 50);
      final items = response.items ?? const <gtasks.TaskList>[];
      return items.map(TaskListModel.fromGoogle).toList();
    });
  }

  Future<TaskListModel> createTaskList(String title) async {
    if (_useBackend) return _backend.createTaskList(title);
    return _withApi((api) async {
      final created = await api.tasklists.insert(gtasks.TaskList(title: title));
      return TaskListModel.fromGoogle(created);
    });
  }

  Future<TaskListModel> renameTaskList(String listId, String newTitle) async {
    if (_useBackend) return _backend.renameTaskList(listId, newTitle);
    return _withApi((api) async {
      final updated = await api.tasklists.patch(
        gtasks.TaskList(title: newTitle),
        listId,
      );
      return TaskListModel.fromGoogle(updated);
    });
  }

  Future<void> deleteTaskList(String listId) async {
    if (_useBackend) {
      await _backend.deleteTaskList(listId);
      return;
    }
    await _withApi((api) async {
      await api.tasklists.delete(listId);
    });
  }

  // ---------------------------------------------------------------------------
  // Tasks & Subtasks
  // ---------------------------------------------------------------------------

  /// Fetches tasks in [taskListId] and organizes subtasks under their parents.
  Future<List<TaskItemModel>> fetchTasks(
    String taskListId, {
    bool showCompleted = true,
  }) async {
    if (_useBackend) {
      final flat = await _backend.fetchTasks(
        taskListId,
        showCompleted: showCompleted,
      );
      return buildHierarchy(flat);
    }
    return _withApi((api) async {
      final response = await api.tasks.list(
        taskListId,
        maxResults: 100,
        showCompleted: showCompleted,
        showHidden: showCompleted,
      );
      final rawItems = response.items ?? const <gtasks.Task>[];
      final flat = rawItems
          .map((t) => TaskItemModel.fromGoogle(t, taskListId: taskListId))
          .toList();

      return buildHierarchy(flat);
    });
  }

  /// Groups flat Google Tasks into parent tasks with nested [subtasks].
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
  }) async {
    if (_useBackend) {
      return _backend.createTask(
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
      );
    }
    return _withApi((api) async {
      final isDone = status == TaskStatus.done;
      final payload = gtasks.Task(
        title: title.trim(),
        notes: TaskItemModel.composeTaskNotes(
          priority,
          due != null ? dueTime : null,
          notes,
          status: status,
          repeatDays: repeatDays,
          recurrence: recurrence,
          isStarred: isStarred,
          remindBeforeMinutes: remindBeforeMinutes,
        ),
        due: due != null
            ? DateTime.utc(due.year, due.month, due.day).toIso8601String()
            : null,
        status: isDone ? 'completed' : 'needsAction',
      );
      final created = await api.tasks.insert(
        payload,
        taskListId,
        parent: parentId,
      );
      return TaskItemModel.fromGoogle(created, taskListId: taskListId);
    });
  }

  Future<TaskItemModel> updateTask(TaskItemModel task) async {
    if (_useBackend) return _backend.updateTask(task);
    return _withApi((api) async {
      final updated = await api.tasks.update(
        task.toGoogleTask(),
        task.taskListId,
        task.id,
      );
      return TaskItemModel.fromGoogle(updated, taskListId: task.taskListId)
          .copyWith(subtasks: task.subtasks);
    });
  }

  Future<TaskItemModel> toggleTaskCompletion({
    required String taskListId,
    required String taskId,
    required bool completed,
  }) async {
    if (_useBackend) {
      return _backend.toggleTaskCompletion(
        taskListId: taskListId,
        taskId: taskId,
        completed: completed,
      );
    }
    return _withApi((api) async {
      final patched = await api.tasks.patch(
        gtasks.Task(
          id: taskId,
          status: completed ? 'completed' : 'needsAction',
          completed: completed ? DateTime.now().toUtc().toIso8601String() : null,
        ),
        taskListId,
        taskId,
      );
      return TaskItemModel.fromGoogle(patched, taskListId: taskListId);
    });
  }

  Future<TaskItemModel?> fetchTaskById({
    required String taskListId,
    required String taskId,
  }) async {
    if (_useBackend) {
      try {
        final flat = await _backend.fetchTasks(taskListId, showCompleted: true);
        for (final t in flat) {
          if (t.id == taskId) return t;
        }
        return null;
      } catch (_) {
        return null;
      }
    }
    return _withApi((api) async {
      try {
        final raw = await api.tasks.get(taskListId, taskId);
        return TaskItemModel.fromGoogle(raw, taskListId: taskListId);
      } catch (_) {
        return null;
      }
    });
  }

  /// Advances a repeating [task] in place to its next scheduled occurrence
  /// date instead of creating a duplicate task in Google Tasks.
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
  }) async {
    if (_useBackend) {
      await _backend.deleteTask(taskListId: taskListId, taskId: taskId);
      return;
    }
    await _withApi((api) async {
      await api.tasks.delete(taskListId, taskId);
    });
  }

  /// Moves a task within Google Tasks (best-effort remote ordering).
  Future<TaskItemModel> moveTask({
    required String taskListId,
    required String taskId,
    String? previousTaskId,
    String? parentId,
  }) async {
    if (_useBackend) {
      final existing = await fetchTaskById(
        taskListId: taskListId,
        taskId: taskId,
      );
      if (existing == null) {
        throw StateError('Task not found: $taskId');
      }
      return _backend.updateTask(
        existing.copyWith(parent: parentId),
      );
    }
    return _withApi((api) async {
      final moved = await api.tasks.move(
        taskListId,
        taskId,
        previous: previousTaskId,
        parent: parentId,
      );
      return TaskItemModel.fromGoogle(moved, taskListId: taskListId);
    });
  }
}
