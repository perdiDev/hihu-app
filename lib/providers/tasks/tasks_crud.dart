part of '../tasks_controller.dart';

extension TasksControllerCrud on TasksController {
  // ---------------------------------------------------------------------------
  // Tasks & Subtasks CRUD (Fast Local-First Updates)
  // ---------------------------------------------------------------------------

  Future<void> addTask({
    required String title,
    String? taskListId,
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
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) return;

    var targetListId = taskListId ?? _activeListId ?? _taskLists.firstOrNull?.id;
    if (targetListId == null) {
      await createTaskList('My Tasks');
      targetListId = _activeListId ?? _taskLists.firstOrNull?.id;
      if (targetListId == null) return;
    }

    final userId = currentUserId;
    final taskId = OfflineSyncQueue.newUuidV4();
    final optimisticTask = TaskItemModel(
      id: taskId,
      taskListId: targetListId,
      title: trimmedTitle,
      notes: notes,
      priority: priority,
      status: status,
      isCompleted: status == TaskStatus.done,
      due: due,
      dueTime: dueTime,
      repeatDays: repeatDays,
      recurrence: recurrence,
      isStarred: isStarred,
      remindBeforeMinutes: remindBeforeMinutes,
      parent: parentId,
      updated: DateTime.now(),
    );

    // 1. Optimistic UI + local state update immediately
    if (targetListId != _activeListId) {
      _showAllLists = false;
      _activeListId = targetListId;
      if (userId != null) {
        final order = _taskOrderByListId[targetListId] ??
            await _db
                .getIdOrder(TasksController._taskOrderKey(userId, targetListId));
        _taskOrderByListId[targetListId] = order;
        _tasks = TasksController.applyTaskOrder(
          await _db.getTasksForList(userId, targetListId),
          order,
        );
        unawaited(_sessionService.setLastActiveList(userId, targetListId));
        _session = _session?.copyWith(lastActiveListId: targetListId);
      } else {
        _tasks = [];
      }
    }
    _insertTaskInMemory(optimisticTask);
    _errorMessage = null;
    _notify();

    // 2. Persist locally right away
    if (userId != null) {
      await _db.upsertTask(userId, optimisticTask);
    }

    unawaited(pushCurrentToWidget());
    unawaited(_syncAlarms());

    // 3. Local guest mode: purely local, no backend sync required
    if (isLocalGuest || !isSignedIn) {
      return;
    }

    // 4. Offline fast-path: enqueue immediately without waiting for HTTP timeout
    if (ConnectivityService.instance.isOffline) {
      if (userId != null) {
        await _enqueueCreateTaskMutation(
          userId: userId,
          task: optimisticTask,
        );
      }
      return;
    }

    // 5. Background remote sync (never blocks rapid consecutive task entry)
    unawaited(
      _syncCreatedTaskRemote(
        userId: userId,
        optimisticTask: optimisticTask,
      ),
    );
  }

  Future<void> _enqueueCreateTaskMutation({
    required String userId,
    required TaskItemModel task,
  }) async {
    await _db.enqueuePendingMutation(
      userId: userId,
      operation: 'create',
      entityId: task.id,
      taskListId: task.taskListId,
      payload: OfflineSyncQueue.serializeTask(task),
    );
    _pendingSyncCount = await _db.getPendingMutationCount(userId);
    _notify();
  }

  Future<void> _syncCreatedTaskRemote({
    required String? userId,
    required TaskItemModel optimisticTask,
  }) async {
    final targetListId = optimisticTask.taskListId;
    final pendingListCreate = _inFlightListCreates[targetListId];
    if (pendingListCreate != null) {
      final listSynced = await pendingListCreate;
      if (!listSynced) {
        // Parent list was queued offline or failed; if still present locally,
        // queue this task create behind create_list to preserve FIFO order.
        if (userId != null && _taskLists.any((l) => l.id == targetListId)) {
          await _enqueueCreateTaskMutation(
            userId: userId,
            task: optimisticTask,
          );
        }
        return;
      }
    }

    try {
      final created = await _tasksService.createTask(
        id: optimisticTask.id,
        taskListId: targetListId,
        title: optimisticTask.title,
        notes: optimisticTask.notes,
        priority: optimisticTask.priority,
        status: optimisticTask.status,
        due: optimisticTask.due,
        dueTime: optimisticTask.dueTime,
        repeatDays: optimisticTask.repeatDays,
        recurrence: optimisticTask.effectiveRecurrence,
        isStarred: optimisticTask.isStarred,
        remindBeforeMinutes: optimisticTask.remindBeforeMinutes,
        parentId: optimisticTask.parent,
        idempotencyKey: OfflineSyncQueue.newUuidV4(),
      );

      final existing = _findTaskInList(_tasks, optimisticTask.id) ??
          _findTaskInList(_allListsTasks, optimisticTask.id);
      final merged = existing != null && created.subtasks.isEmpty
          ? created.copyWith(subtasks: existing.subtasks)
          : created;

      if (userId != null) {
        if (merged.id != optimisticTask.id) {
          await _db.deleteTaskById(userId, optimisticTask.id);
        }
        await _db.upsertTask(userId, merged);
      }

      if (merged.id != optimisticTask.id) {
        _removeTaskFromMemory(optimisticTask);
        _insertTaskInMemory(merged);
      } else {
        _replaceTaskInMemory(merged);
      }
      _lastSyncedAt = DateTime.now();
      _notify();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        await _enqueueCreateTaskMutation(
          userId: userId,
          task: optimisticTask,
        );
      } else {
        // Permanent error: rollback only this optimistic task
        _removeTaskFromMemory(optimisticTask);
        if (userId != null) {
          await _db.deleteTaskById(userId, optimisticTask.id);
        }
        _errorMessage = 'Failed to add task: $e';
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
      }
    }
  }

  TaskItemModel? _findTaskInList(List<TaskItemModel> items, String taskId) {
    for (final item in items) {
      if (item.id == taskId) return item;
      if (item.subtasks.isNotEmpty) {
        final match = _findTaskInList(item.subtasks, taskId);
        if (match != null) return match;
      }
    }
    return null;
  }

  Future<void> updateTask(TaskItemModel task) async {
    final previousTasks = _tasks;
    final previousTask = _findTaskInList(previousTasks, task.id);
    _replaceTaskInMemory(task);
    _notify();

    final userId = currentUserId;
    try {
      final updated = await _tasksService.updateTask(task);
      _replaceTaskInMemory(updated);
      if (userId != null) {
        await _db.upsertTask(userId, updated);
      }
      _lastSyncedAt = DateTime.now();
      _notify();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        final nowSec = OfflineSyncQueue.epochSeconds(DateTime.now());
        final patchFields = previousTask != null
            ? OfflineSyncQueue.diffTaskFields(previousTask, task)
            : const <String, Object?>{};
        final payload = <String, Object?>{
          ...OfflineSyncQueue.serializeTask(task),
          'clientUpdatedAt': nowSec,
          if (patchFields.isNotEmpty) ...{
            'patchFields': patchFields,
            'fieldUpdatedAt': <String, int>{
              for (final key in patchFields.keys) key: nowSec,
            },
          },
        };
        await _db.upsertTask(userId, task);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'update',
          entityId: task.id,
          taskListId: task.taskListId,
          payload: payload,
        );
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
      } else {
        _tasks = previousTasks;
        _errorMessage = 'Failed to update task: $e';
        _notify();
      }
    }
  }

  /// Moves [task] (and any subtasks) from its current list to [targetListId].
  ///
  /// Google Tasks API does not support moving tasks across lists directly, so
  /// this creates the task in [targetListId], copies subtasks, and deletes the
  /// original task from [task.taskListId].
  Future<TaskItemModel?> moveTaskToList(
    TaskItemModel task, {
    required String targetListId,
    TaskItemModel? updatedValues,
  }) async {
    final source = updatedValues ?? task;
    if (targetListId == task.taskListId) {
      await updateTask(source);
      return source;
    }

    final previousTasks = _tasks;
    if (task.taskListId == _activeListId) {
      _removeTaskFromMemory(task);
      _notify();
    }

    final userId = currentUserId;
    try {
      var created = await _tasksService.createTask(
        taskListId: targetListId,
        title: source.title,
        notes: source.notes,
        priority: source.priority,
        status: source.status,
        due: source.due,
        dueTime: source.dueTime,
        repeatDays: source.repeatDays,
        recurrence: source.effectiveRecurrence,
        isStarred: source.isStarred,
        remindBeforeMinutes: source.remindBeforeMinutes,
      );

      if (source.isCompleted) {
        created = await _tasksService.toggleTaskCompletion(
          taskListId: targetListId,
          taskId: created.id,
          completed: true,
        );
      }

      final copiedSubtasks = <TaskItemModel>[];
      for (final sub in task.subtasks) {
        var createdSub = await _tasksService.createTask(
          taskListId: targetListId,
          title: sub.title,
          notes: sub.notes,
          priority: sub.priority,
          status: sub.status,
          due: sub.due,
          dueTime: sub.dueTime,
          repeatDays: sub.repeatDays,
          recurrence: sub.effectiveRecurrence,
          isStarred: sub.isStarred,
          remindBeforeMinutes: sub.remindBeforeMinutes,
          parentId: created.id,
        );
        if (sub.isCompleted) {
          createdSub = await _tasksService.toggleTaskCompletion(
            taskListId: targetListId,
            taskId: createdSub.id,
            completed: true,
          );
        }
        copiedSubtasks.add(createdSub);
      }

      final movedTask = created.copyWith(subtasks: copiedSubtasks);

      await _tasksService.deleteTask(
        taskListId: task.taskListId,
        taskId: task.id,
      );

      if (userId != null) {
        await _db.deleteTaskById(userId, task.id);
        await _db.upsertTask(userId, movedTask);
        for (final sub in copiedSubtasks) {
          await _db.upsertTask(userId, sub);
        }
      }

      if (targetListId == _activeListId) {
        _insertTaskInMemory(movedTask);
      }
      if (_widgetConfig.focusTaskId == task.id) {
        _widgetConfig = _widgetConfig.copyWith(focusTaskId: movedTask.id);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      _lastSyncedAt = DateTime.now();
      _notify();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return movedTask;
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        final localTaskId = OfflineSyncQueue.newUuidV4();
        final localSubtasks = <TaskItemModel>[
          for (final sub in task.subtasks)
            sub.copyWith(
              id: OfflineSyncQueue.newUuidV4(),
              taskListId: targetListId,
              parent: localTaskId,
              updated: DateTime.now(),
            ),
        ];
        final localMoved = source.copyWith(
          id: localTaskId,
          taskListId: targetListId,
          clearParent: true,
          updated: DateTime.now(),
          subtasks: localSubtasks,
        );

        await _db.deleteTaskById(userId, task.id);
        await _db.upsertTask(userId, localMoved);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'create',
          entityId: localMoved.id,
          taskListId: targetListId,
          payload: OfflineSyncQueue.serializeTask(localMoved),
        );
        for (final sub in localSubtasks) {
          await _db.upsertTask(userId, sub);
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'create',
            entityId: sub.id,
            taskListId: targetListId,
            payload: OfflineSyncQueue.serializeTask(sub),
          );
        }
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'delete',
          entityId: task.id,
          taskListId: task.taskListId,
          payload: const <String, Object?>{},
        );
        _pendingSyncCount = await _db.getPendingMutationCount(userId);

        if (targetListId == _activeListId) {
          _insertTaskInMemory(localMoved);
        }
        if (_widgetConfig.focusTaskId == task.id) {
          _widgetConfig = _widgetConfig.copyWith(focusTaskId: localMoved.id);
          await _widgetBridge.saveConfig(_widgetConfig);
        }
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return localMoved;
      }
      _tasks = previousTasks;
      _errorMessage = 'Failed to move task: $e';
      _notify();
      return null;
    }
  }

  /// Transitions [task] to [newStatus], delegating completion transitions to
  /// [toggleTaskCompletion] so recurring schedules, alarms, and widgets stay
  /// consistent. Returns the next due date if a recurring task was completed.
  Future<DateTime?> setTaskStatus(
    TaskItemModel task,
    TaskStatus newStatus,
  ) async {
    if (task.effectiveStatus == newStatus) return null;

    if (newStatus == TaskStatus.done) {
      if (!task.isCompleted && !task.isRecurringCompletedToday()) {
        return toggleTaskCompletion(task);
      }
      return null;
    }

    if (task.isRecurringCompletedToday()) {
      await toggleTaskCompletion(task);
      if (newStatus != TaskStatus.todo) {
        final refreshed = _tasks.where((t) => t.id == task.id).firstOrNull;
        if (refreshed != null) {
          await updateTask(
            refreshed.copyWith(
              status: newStatus,
              isCompleted: false,
              clearCompletedAt: true,
            ),
          );
        }
      }
      return null;
    }

    await updateTask(
      task.copyWith(
        status: newStatus,
        isCompleted: false,
        clearCompletedAt: true,
      ),
    );
    return null;
  }

  /// Toggles completion for [task].
  ///
  /// For repeating tasks that are being completed, the existing task is
  /// rescheduled in place to its next repeat date instead of creating a
  /// duplicate copy, and that next due date is returned. Returns `null`
  /// otherwise.
  Future<DateTime?> toggleTaskCompletion(TaskItemModel task) async {
    if (_inFlightToggleIds.contains(task.id)) return null;
    _inFlightToggleIds.add(task.id);

    final userId = currentUserId;

    // Undo a recurring task that was virtually completed today: bring it back
    // to pending on today and clear `lastDone`.
    if (task.isRecurringCompletedToday()) {
      final rec = task.effectiveRecurrence!;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final optimistic = task.copyWith(
        isCompleted: false,
        due: today,
        recurrence: rec.unmarkOccurrenceCompleted(),
      );
      _replaceTaskInMemory(optimistic);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, optimistic));
      }
      _notify();

      try {
        final saved = await _tasksService.revertRepeatingTaskCompletion(
          task,
          restoreDue: today,
        );
        if (saved != null) {
          _replaceTaskInMemory(saved);
          if (userId != null) {
            await _db.upsertTask(userId, saved);
          }
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return null;
      } catch (e) {
        if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'revert_repeat',
            entityId: task.id,
            taskListId: task.taskListId,
            payload: <String, Object?>{
              'task': OfflineSyncQueue.serializeTask(task),
              'restoreDue': today.toIso8601String(),
            },
          );
          _pendingSyncCount = await _db.getPendingMutationCount(userId);
          _notify();
          unawaited(pushCurrentToWidget());
          unawaited(_syncAlarms());
        } else {
          _replaceTaskInMemory(task);
          if (userId != null) {
            unawaited(_db.upsertTask(userId, task));
          }
          _errorMessage = 'Failed to undo repeating task: $e';
          _notify();
        }
        return null;
      } finally {
        _inFlightToggleIds.remove(task.id);
      }
    }

    final nextCompleted = !task.isCompleted;

    if (nextCompleted && task.hasRepeat) {
      final now = DateTime.now();
      final rec = task.effectiveRecurrence!;
      final nextDue = task.nextRepeatDate(now: now);
      final updatedRec = rec.markOccurrenceCompleted(completedDate: now);
      final optimistic = nextDue != null
          ? task.copyWith(
              isCompleted: false,
              due: nextDue,
              recurrence: updatedRec,
            )
          : task.copyWith(
              isCompleted: true,
              recurrence: updatedRec,
            );
      _replaceTaskInMemory(optimistic);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, optimistic));
      }
      _notify();

      try {
        final saved = await _tasksService.advanceRepeatingTask(
          task,
          nextDue: nextDue,
          completedDate: now,
        );
        if (saved != null) {
          _replaceTaskInMemory(saved);
          if (userId != null) {
            await _db.upsertTask(userId, saved);
          }
        }
        _lastSyncedAt = DateTime.now();
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return nextDue;
      } catch (e) {
        if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'advance_repeat',
            entityId: task.id,
            taskListId: task.taskListId,
            payload: <String, Object?>{
              'task': OfflineSyncQueue.serializeTask(task),
              'nextDue': nextDue?.toIso8601String(),
              'completedDate': now.toIso8601String(),
            },
          );
          _pendingSyncCount = await _db.getPendingMutationCount(userId);
          _notify();
          unawaited(pushCurrentToWidget());
          unawaited(_syncAlarms());
          return nextDue;
        }
        _replaceTaskInMemory(task);
        if (userId != null) {
          unawaited(_db.upsertTask(userId, task));
        }
        _errorMessage = 'Failed to reschedule repeating task: $e';
        _notify();
        return null;
      } finally {
        _inFlightToggleIds.remove(task.id);
      }
    }

    // Optimistic UI + local DB update
    final optimistic = task.copyWith(
      isCompleted: nextCompleted,
      completedAt: nextCompleted ? DateTime.now() : null,
      clearCompletedAt: !nextCompleted,
    );
    _replaceTaskInMemory(optimistic);
    if (userId != null) {
      unawaited(_db.upsertTask(userId, optimistic));
    }
    _notify();

    try {
      final saved = await _tasksService.toggleTaskCompletion(
        taskListId: task.taskListId,
        taskId: task.id,
        completed: nextCompleted,
      );
      final merged = saved.copyWith(subtasks: task.subtasks);
      _replaceTaskInMemory(merged);
      if (userId != null) {
        await _db.upsertTask(userId, merged);
      }
      _lastSyncedAt = DateTime.now();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return null;
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        final nowSec = OfflineSyncQueue.epochSeconds(DateTime.now());
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'toggle',
          entityId: task.id,
          taskListId: task.taskListId,
          payload: <String, Object?>{
            'completed': nextCompleted,
            'clientUpdatedAt': nowSec,
            'fieldUpdatedAt': <String, int>{
              'isCompleted': nowSec,
              'status': nowSec,
            },
          },
        );
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return null;
      }
      // Revert on failure
      _replaceTaskInMemory(task);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, task));
      }
      _errorMessage = 'Failed to update task status: $e';
      _notify();
      return null;
    } finally {
      _inFlightToggleIds.remove(task.id);
    }
  }

  Future<TaskItemModel?> deleteTask(
    TaskItemModel task, {
    bool moveToTrash = true,
  }) async {
    final previousTasks = _tasks;
    _removeTaskFromMemory(task);
    _notify();

    final userId = currentUserId;

    Future<void> recordInTrash() async {
      if (!moveToTrash || userId == null) return;
      final listTitle = _taskLists
              .where((l) => l.id == task.taskListId)
              .firstOrNull
              ?.title ??
          '';
      final trashed = TrashedTaskModel(
        id: task.id,
        taskListId: task.taskListId,
        taskListTitle: listTitle,
        task: task,
        trashedAt: DateTime.now(),
      );
      _trashedTasks = [
        trashed,
        ..._trashedTasks.where((t) => t.id != trashed.id),
      ];
      await _db.upsertTrashedTask(userId, trashed);
      _notify();
    }

    if (isLocalGuest && userId != null) {
      await _db.deleteTaskById(userId, task.id);
      await recordInTrash();
      if (_widgetConfig.focusTaskId == task.id) {
        _widgetConfig = _widgetConfig.copyWith(clearFocusTaskId: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      _notify();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return task;
    }

    try {
      await _tasksService.deleteTask(
        taskListId: task.taskListId,
        taskId: task.id,
      );
      if (userId != null) {
        unawaited(_db.deleteTaskById(userId, task.id));
      }
      await recordInTrash();
      if (_widgetConfig.focusTaskId == task.id) {
        _widgetConfig = _widgetConfig.copyWith(clearFocusTaskId: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      _lastSyncedAt = DateTime.now();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return task;
    } catch (e) {
      if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
        await _db.deleteTaskById(userId, task.id);
        final isUnsyncedCreate = OfflineSyncQueue.isLocalId(task.id) ||
            await _db.hasPendingCreateMutation(userId, task.id);
        if (isUnsyncedCreate) {
          await _db.clearPendingMutationsForEntity(userId, task.id);
        } else {
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'delete',
            entityId: task.id,
            taskListId: task.taskListId,
            payload: const <String, Object?>{},
          );
        }
        await recordInTrash();
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        if (_widgetConfig.focusTaskId == task.id) {
          _widgetConfig = _widgetConfig.copyWith(clearFocusTaskId: true);
          await _widgetBridge.saveConfig(_widgetConfig);
        }
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return task;
      }
      _tasks = previousTasks;
      _errorMessage = 'Failed to delete task: $e';
      _notify();
      return null;
    }
  }

  /// Restores a soft-deleted task (and its subtasks) from the 30-day Trash Bin.
  Future<TaskItemModel?> restoreTrashedTask(String trashedTaskId) async {
    final userId = currentUserId;
    final entry =
        _trashedTasks.where((t) => t.id == trashedTaskId).firstOrNull;
    if (entry == null || userId == null) return null;

    final targetListId = _taskLists.any((l) => l.id == entry.taskListId)
        ? entry.taskListId
        : (_activeListId ?? _taskLists.firstOrNull?.id);
    if (targetListId == null) return null;

    final source = entry.task;

    if (isLocalGuest) {
      final localId = OfflineSyncQueue.newUuidV4();
      final localSubs = <TaskItemModel>[
        for (final sub in source.subtasks)
          sub.copyWith(
            id: OfflineSyncQueue.newUuidV4(),
            taskListId: targetListId,
            parent: localId,
            updated: DateTime.now(),
          ),
      ];
      final localTask = source.copyWith(
        id: localId,
        taskListId: targetListId,
        clearParent: true,
        updated: DateTime.now(),
        subtasks: localSubs,
      );
      await _db.upsertTask(userId, localTask);
      for (final sub in localSubs) {
        await _db.upsertTask(userId, sub);
      }
      await _db.deleteTrashedTaskPermanently(userId, entry.id);
      _trashedTasks = _trashedTasks.where((t) => t.id != entry.id).toList();
      if (targetListId == _activeListId) {
        _insertTaskInMemory(localTask);
      }
      _notify();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return localTask;
    }

    try {
      var restored = await _tasksService.createTask(
        taskListId: targetListId,
        title: source.title,
        notes: source.notes,
        priority: source.priority,
        status: source.status,
        due: source.due,
        dueTime: source.dueTime,
        repeatDays: source.repeatDays,
        recurrence: source.effectiveRecurrence,
        isStarred: source.isStarred,
        remindBeforeMinutes: source.remindBeforeMinutes,
      );

      if (source.isCompleted) {
        restored = await _tasksService.toggleTaskCompletion(
          taskListId: targetListId,
          taskId: restored.id,
          completed: true,
        );
      }

      final restoredSubtasks = <TaskItemModel>[];
      for (final sub in source.subtasks) {
        var createdSub = await _tasksService.createTask(
          taskListId: targetListId,
          title: sub.title,
          notes: sub.notes,
          priority: sub.priority,
          status: sub.status,
          due: sub.due,
          dueTime: sub.dueTime,
          repeatDays: sub.repeatDays,
          recurrence: sub.effectiveRecurrence,
          isStarred: sub.isStarred,
          remindBeforeMinutes: sub.remindBeforeMinutes,
          parentId: restored.id,
        );
        if (sub.isCompleted) {
          createdSub = await _tasksService.toggleTaskCompletion(
            taskListId: targetListId,
            taskId: createdSub.id,
            completed: true,
          );
        }
        restoredSubtasks.add(createdSub);
      }

      final fullRestored = restored.copyWith(subtasks: restoredSubtasks);
      await _db.upsertTask(userId, fullRestored);
      for (final sub in restoredSubtasks) {
        await _db.upsertTask(userId, sub);
      }
      await _db.deleteTrashedTaskPermanently(userId, entry.id);
      _trashedTasks = _trashedTasks.where((t) => t.id != entry.id).toList();
      if (targetListId == _activeListId) {
        _insertTaskInMemory(fullRestored);
      }
      _lastSyncedAt = DateTime.now();
      _notify();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return fullRestored;
    } catch (e) {
      if (OfflineSyncQueue.isRetryableNetworkError(e)) {
        final localId = OfflineSyncQueue.newUuidV4();
        final localSubs = <TaskItemModel>[
          for (final sub in source.subtasks)
            sub.copyWith(
              id: OfflineSyncQueue.newUuidV4(),
              taskListId: targetListId,
              parent: localId,
              updated: DateTime.now(),
            ),
        ];
        final localTask = source.copyWith(
          id: localId,
          taskListId: targetListId,
          clearParent: true,
          updated: DateTime.now(),
          subtasks: localSubs,
        );
        await _db.upsertTask(userId, localTask);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: 'create',
          entityId: localTask.id,
          taskListId: targetListId,
          payload: OfflineSyncQueue.serializeTask(localTask),
        );
        for (final sub in localSubs) {
          await _db.upsertTask(userId, sub);
          await _db.enqueuePendingMutation(
            userId: userId,
            operation: 'create',
            entityId: sub.id,
            taskListId: targetListId,
            payload: OfflineSyncQueue.serializeTask(sub),
          );
        }
        await _db.deleteTrashedTaskPermanently(userId, entry.id);
        _trashedTasks = _trashedTasks.where((t) => t.id != entry.id).toList();
        _pendingSyncCount = await _db.getPendingMutationCount(userId);
        if (targetListId == _activeListId) {
          _insertTaskInMemory(localTask);
        }
        _notify();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return localTask;
      }
      _errorMessage = 'Failed to restore task: $e';
      _notify();
      return null;
    }
  }

  Future<void> deleteTrashedTaskPermanently(String trashedTaskId) async {
    final userId = currentUserId;
    if (userId == null) return;
    _trashedTasks = _trashedTasks.where((t) => t.id != trashedTaskId).toList();
    _notify();
    await _db.deleteTrashedTaskPermanently(userId, trashedTaskId);
  }

  Future<void> emptyTaskTrash() async {
    final userId = currentUserId;
    if (userId == null) return;
    if (_trashedTasks.isEmpty) return;
    _trashedTasks = [];
    _notify();
    await _db.emptyTaskTrash(userId);
  }

  Future<void> purgeExpiredTaskTrash({DateTime? now}) async {
    final userId = currentUserId;
    if (userId == null) return;
    final cutoff = TrashRetention.cutoffDate(now: now);
    final before = _trashedTasks.length;
    _trashedTasks = _trashedTasks
        .where((t) => !t.trashedAt.isBefore(cutoff))
        .toList();
    if (_trashedTasks.length != before) {
      _notify();
    }
    await _db.purgeExpiredTrashedTasks(userId, cutoff);
  }

  /// Applies a recurring delete action:
  /// - [mode] == `'thisOnly'`: skips [anchorDate] (or advances `due` past it
  ///   without incrementing `completedCount` / `lastDone`).
  /// - [mode] == `'thisAndFollowing'`: ends the recurrence before [anchorDate]
  ///   so previous completed history stays intact while no future occurrences
  ///   appear; if there is no prior history, deletes the task outright.
  /// - [mode] == `'all'`: deletes the entire recurring task permanently.
  Future<void> deleteRecurringTask(
    TaskItemModel task, {
    required DateTime anchorDate,
    required String mode,
  }) async {
    final rec = task.effectiveRecurrence;
    if (rec == null || mode == 'all') {
      await deleteTask(task);
      return;
    }

    final anchor = DateTime(anchorDate.year, anchorDate.month, anchorDate.day);

    if (mode == 'thisAndFollowing') {
      final hasPriorHistory =
          rec.safeCompletedCount > 0 || rec.lastCompletedDate != null;
      final startDay = rec.startDate != null
          ? DateTime(
              rec.startDate!.year,
              rec.startDate!.month,
              rec.startDate!.day,
            )
          : null;
      if (!hasPriorHistory || (startDay != null && !anchor.isAfter(startDay))) {
        await deleteTask(task);
        return;
      }
      final endedRec = rec.endBefore(anchor);
      final updated = task.copyWith(
        isCompleted: true,
        recurrence: endedRec,
      );
      await updateTask(updated);
      return;
    }

    // mode == 'thisOnly'
    final withSkip = rec.excludeDate(anchor);
    final dueDay = task.due != null
        ? DateTime(task.due!.year, task.due!.month, task.due!.day)
        : null;
    if (dueDay != null &&
        dueDay.year == anchor.year &&
        dueDay.month == anchor.month &&
        dueDay.day == anchor.day) {
      final nextDue = withSkip.nextDate(currentDue: anchor, now: anchor);
      if (nextDue == null) {
        await deleteTask(task);
        return;
      }
      await updateTask(
        task.copyWith(
          isCompleted: false,
          due: nextDue,
          recurrence: withSkip,
        ),
      );
      return;
    }

    // Skipping a projected future date or already-completed today date.
    final nextRec = withSkip.isCompletedOn(anchor)
        ? withSkip.copyWith(clearLastCompletedDate: true)
        : withSkip;
    await updateTask(task.copyWith(recurrence: nextRec));
  }

  void _insertTaskInMemory(TaskItemModel created) {
    if (!created.isSubtask) {
      final listId = created.taskListId;
      if (_showAllLists || _allListsTasks.isNotEmpty) {
        final nextAll = _allListsTasks.where((t) => t.id != created.id).toList()
          ..add(created);
        _allListsTasks = nextAll;
      }
      if (listId != _activeListId) return;
      final filtered = _tasks.where((t) => t.id != created.id).toList();

      if (!created.isCompleted) {
        final existingOrder = _taskOrderByListId[listId];
        final pendingIds = filtered
            .where((t) => !t.isCompleted)
            .map((t) => t.id)
            .toList();
        final nextOrder = <String>[
          if (existingOrder != null && existingOrder.isNotEmpty) ...[
            ...existingOrder.where((id) => id != created.id),
            ...pendingIds.where(
              (id) => id != created.id && !existingOrder.contains(id),
            ),
          ] else
            ...pendingIds,
          created.id,
        ];
        _taskOrderByListId[listId] = nextOrder;

        final userId = currentUserId;
        if (userId != null) {
          unawaited(
            _db.setIdOrder(
              TasksController._taskOrderKey(userId, listId),
              nextOrder,
            ),
          );
        }
      }

      filtered.add(created);
      _sortTasks(filtered);
      _tasks = filtered;
      return;
    }

    _tasks = _tasks.map((root) {
      if (root.id != created.parent) return root;
      final subs = root.subtasks.where((s) => s.id != created.id).toList()
        ..add(created)
        ..sort((a, b) => (a.position ?? '').compareTo(b.position ?? ''));
      return root.copyWith(subtasks: subs);
    }).toList();
    if (_showAllLists || _allListsTasks.isNotEmpty) {
      _allListsTasks = _allListsTasks.map((root) {
        if (root.id != created.parent) return root;
        final subs = root.subtasks.where((s) => s.id != created.id).toList()
          ..add(created)
          ..sort((a, b) => (a.position ?? '').compareTo(b.position ?? ''));
        return root.copyWith(subtasks: subs);
      }).toList();
    }
  }

  void _removeTaskFromMemory(TaskItemModel task) {
    if (!task.isSubtask) {
      _tasks = _tasks.where((t) => t.id != task.id).toList();
      if (_showAllLists || _allListsTasks.isNotEmpty) {
        _allListsTasks = _allListsTasks.where((t) => t.id != task.id).toList();
      }
      return;
    }
    _tasks = _tasks.map((root) {
      if (root.id != task.parent) return root;
      return root.copyWith(
        subtasks: root.subtasks.where((s) => s.id != task.id).toList(),
      );
    }).toList();
    if (_showAllLists || _allListsTasks.isNotEmpty) {
      _allListsTasks = _allListsTasks.map((root) {
        if (root.id != task.parent) return root;
        return root.copyWith(
          subtasks: root.subtasks.where((s) => s.id != task.id).toList(),
        );
      }).toList();
    }
  }

  void _replaceTaskInMemory(TaskItemModel updated) {
    if (!updated.isSubtask) {
      final list =
          _tasks.map((t) => t.id == updated.id ? updated : t).toList();
      _sortTasks(list);
      _tasks = list;
      if (_showAllLists || _allListsTasks.isNotEmpty) {
        _allListsTasks = _allListsTasks
            .map((t) => t.id == updated.id ? updated : t)
            .toList();
      }
      return;
    }

    _tasks = _tasks.map((root) {
      if (root.id != updated.parent) return root;
      final subs =
          root.subtasks.map((s) => s.id == updated.id ? updated : s).toList();
      return root.copyWith(subtasks: subs);
    }).toList();
    if (_showAllLists || _allListsTasks.isNotEmpty) {
      _allListsTasks = _allListsTasks.map((root) {
        if (root.id != updated.parent) return root;
        final subs =
            root.subtasks.map((s) => s.id == updated.id ? updated : s).toList();
        return root.copyWith(subtasks: subs);
      }).toList();
    }
  }

  void _sortTasks(List<TaskItemModel> list) {
    final listId = list.isNotEmpty ? list.first.taskListId : _activeListId;
    final customOrder = listId != null
        ? (_taskOrderByListId[listId] ?? const <String>[])
        : const <String>[];
    final indexById = customOrder.isEmpty
        ? null
        : <String, int>{
            for (var i = 0; i < customOrder.length; i++) customOrder[i]: i,
          };

    list.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      if (!a.isCompleted && indexById != null) {
        final idxA = indexById[a.id];
        final idxB = indexById[b.id];
        if (idxA != null && idxB != null) return idxA.compareTo(idxB);
        if (idxA != null) return -1;
        if (idxB != null) return 1;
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
      return (a.position ?? '').compareTo(b.position ?? '');
    });
  }
}
