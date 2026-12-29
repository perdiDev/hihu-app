part of '../tasks_controller.dart';

extension TasksControllerWidgetSync on TasksController {
  // ---------------------------------------------------------------------------
  // Widget Customization & Sync
  // ---------------------------------------------------------------------------

  Future<void> updateWidgetConfig(
    WidgetConfig nextConfig, {
    bool rescheduleSync = false,
  }) async {
    _widgetConfig = nextConfig;
    await _widgetBridge.saveConfig(nextConfig);
    _notify();

    if (rescheduleSync) {
      await schedulePeriodicWidgetSync(nextConfig.syncIntervalMinutes);
    }
    await pushCurrentToWidget();
  }

  Future<void> loadFocusListTasks(String listId) async {
    if (!isSignedIn) return;
    if (listId == _activeListId) {
      _focusListTasks = List.of(_tasks);
      _notify();
      return;
    }
    final userId = currentUserId;
    if (userId != null) {
      try {
        final cached = await _db.getTasksForList(userId, listId);
        if (cached.isNotEmpty) {
          final order = _taskOrderByListId[listId] ??
              await _db
                  .getIdOrder(TasksController._taskOrderKey(userId, listId));
          _taskOrderByListId[listId] = order;
          _focusListTasks = TasksController.applyTaskOrder(cached, order);
          _notify();
        }
      } catch (_) {
        // Ignore cache read error.
      }
    }
    try {
      final fetched = await _silentTasksService.fetchTasks(
        listId,
        showCompleted: true,
      );
      final order = _taskOrderByListId[listId] ??
          (userId != null
              ? await _db
                  .getIdOrder(TasksController._taskOrderKey(userId, listId))
              : const <String>[]);
      _focusListTasks = TasksController.applyTaskOrder(fetched, order);
      if (userId != null) {
        unawaited(_db.replaceTasksForList(userId, listId, fetched));
      }
      _notify();
    } catch (_) {
      // Ignore transient load failures in settings dropdown.
    }
  }

  Future<void> pushCurrentToWidget() async {
    if (!isSignedIn) {
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      return;
    }

    final userId = currentUserId;
    final target = widgetTargetList;
    List<TaskItemModel> widgetTasks = _tasks;

    if (target != null && target.id != _activeListId) {
      widgetTasks = await _loadTasksCachedOrRemote(userId, target.id);
    }

    // Resolve the Focus Pin queue (defaults to target list, auto-advances past completed tasks)
    final fList = focusTargetList ?? target;
    List<TaskItemModel> fQueue = const [];
    if (fList != null) {
      List<TaskItemModel> source;
      if (fList.id == _activeListId) {
        source = _tasks;
      } else if (fList.id == target?.id) {
        source = widgetTasks;
      } else {
        source = await _loadTasksCachedOrRemote(userId, fList.id);
        _focusListTasks = source;
      }
      fQueue = WidgetBridgeService.resolveFocusQueue(
        source,
        preferredTaskId: _widgetConfig.focusTaskId,
      );
    }
    final fTask = fQueue.isNotEmpty ? fQueue.first : null;

    // Resolve Quiet Focus queue (filtered by quietFocusCategoryId or across all lists)
    final qCategoryId = _widgetConfig.quietFocusCategoryId;
    final qCategoryTitle = quietFocusCategoryTitle;
    final List<({TaskItemModel task, String categoryTitle})> qSource = [];
    if (qCategoryId != null && qCategoryId.isNotEmpty) {
      final matching = _taskLists.where((l) => l.id == qCategoryId).firstOrNull;
      if (matching != null) {
        List<TaskItemModel> catTasks;
        if (matching.id == _activeListId) {
          catTasks = _tasks;
        } else if (matching.id == target?.id) {
          catTasks = widgetTasks;
        } else if (matching.id == fList?.id) {
          catTasks = _focusListTasks;
        } else {
          catTasks = await _loadTasksCachedOrRemote(userId, matching.id);
        }
        for (final t in catTasks) {
          qSource.add((task: t, categoryTitle: matching.title));
        }
      }
    } else {
      for (final list in _taskLists) {
        List<TaskItemModel> listTasks;
        if (list.id == _activeListId) {
          listTasks = _tasks;
        } else if (list.id == target?.id) {
          listTasks = widgetTasks;
        } else if (list.id == fList?.id) {
          listTasks = _focusListTasks;
        } else {
          listTasks = await _loadTasksCachedOrRemote(
            userId,
            list.id,
            showCompleted: false,
          );
        }
        for (final t in listTasks) {
          qSource.add((task: t, categoryTitle: list.title));
        }
      }
    }
    final qQueue = WidgetBridgeService.resolveQuietFocusQueue(
      qSource,
      categoryId: qCategoryId,
    );
    _quietFocusEntries = qQueue;
    _notify();

    await _widgetBridge.pushSnapshot(
      activeList: target,
      tasks: widgetTasks,
      config: _widgetConfig,
      isSignedIn: true,
      focusList: fList,
      focusTask: fTask,
      focusQueue: fQueue,
      quietFocusTasks: qQueue,
      quietFocusCategoryTitle: qCategoryTitle,
      accountEmail: currentUserEmail,
    );
  }

  Future<List<TaskItemModel>> _loadTasksCachedOrRemote(
    String? userId,
    String listId, {
    bool showCompleted = true,
  }) async {
    if (userId != null) {
      try {
        final cached = await _db.getTasksForList(userId, listId);
        if (cached.isNotEmpty) {
          final order = _taskOrderByListId[listId] ??
              await _db
                  .getIdOrder(TasksController._taskOrderKey(userId, listId));
          _taskOrderByListId[listId] = order;
          final ordered = TasksController.applyTaskOrder(cached, order);
          return showCompleted
              ? ordered
              : ordered.where((t) => !t.isCompleted).toList();
        }
      } catch (_) {
        // Fall through to remote fetch.
      }
    }
    try {
      final fetched = await _silentTasksService.fetchTasks(
        listId,
        showCompleted: showCompleted,
      );
      if (userId != null && showCompleted) {
        unawaited(_db.replaceTasksForList(userId, listId, fetched));
      }
      final order = _taskOrderByListId[listId] ??
          (userId != null
              ? await _db
                  .getIdOrder(TasksController._taskOrderKey(userId, listId))
              : const <String>[]);
      return TasksController.applyTaskOrder(fetched, order);
    } catch (_) {
      return const [];
    }
  }

  Future<bool?> pinWidgetToHomeScreen({
    WidgetKind kind = WidgetKind.taskList,
  }) {
    return _widgetBridge.requestPinWidget(kind: kind);
  }
}
