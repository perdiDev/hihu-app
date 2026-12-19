import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/task_alarm_config.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/widget_config.dart';
import '../services/background_sync.dart';
import '../services/google_auth_service.dart';
import '../services/google_tasks_service.dart';
import '../services/task_alarm_service.dart';
import '../services/widget_bridge_service.dart';

class TasksController extends ChangeNotifier {
  TasksController({
    GoogleAuthService? authService,
    WidgetBridgeService? widgetBridge,
    TaskAlarmService? alarmService,
  })  : _authService = authService ?? GoogleAuthService(),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _alarmService = alarmService ?? TaskAlarmService() {
    _tasksService = GoogleTasksService(_authService);
  }

  final GoogleAuthService _authService;
  final WidgetBridgeService _widgetBridge;
  final TaskAlarmService _alarmService;
  late final GoogleTasksService _tasksService;
  StreamSubscription<GoogleSignInAccount?>? _authSub;

  GoogleSignInAccount? _user;
  List<TaskListModel> _taskLists = [];
  String? _activeListId;
  List<TaskItemModel> _tasks = [];
  List<TaskItemModel> _focusListTasks = [];
  List<({TaskItemModel task, String categoryTitle})> _quietFocusEntries = [];
  WidgetConfig _widgetConfig = const WidgetConfig();
  TaskAlarmConfig _alarmConfig = const TaskAlarmConfig();
  AlarmPermissionStatus _alarmPermissions = const AlarmPermissionStatus();
  List<ScheduledTaskAlarm> _scheduledAlarms = const [];

  bool _isInitializing = true;
  bool _isLoading = false;
  bool _isSyncing = false;
  final Set<String> _inFlightToggleIds = <String>{};
  bool _isAddingTask = false;
  String? _errorMessage;
  String _searchQuery = '';
  DateTime? _lastSyncedAt;

  // Getters
  GoogleSignInAccount? get user => _user;
  bool get isSignedIn => _user != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  WidgetConfig get widgetConfig => _widgetConfig;
  TaskAlarmConfig get alarmConfig => _alarmConfig;
  AlarmPermissionStatus get alarmPermissions => _alarmPermissions;
  List<ScheduledTaskAlarm> get scheduledAlarms =>
      List.unmodifiable(_scheduledAlarms);
  int get scheduledAlarmCount => _scheduledAlarms.length;
  List<TaskListModel> get taskLists => List.unmodifiable(_taskLists);
  String? get activeListId => _activeListId;

  TaskListModel? get activeList {
    if (_taskLists.isEmpty) return null;
    if (_activeListId == null) return _taskLists.first;
    return _taskLists.firstWhere(
      (list) => list.id == _activeListId,
      orElse: () => _taskLists.first,
    );
  }

  TaskListModel? get widgetTargetList {
    if (_taskLists.isEmpty) return null;
    final targetId = _widgetConfig.selectedTaskListId;
    if (targetId == null) return activeList;
    return _taskLists.firstWhere(
      (list) => list.id == targetId,
      orElse: () => _taskLists.first,
    );
  }

  TaskListModel? get focusTargetList {
    if (_taskLists.isEmpty) return null;
    final listId = _widgetConfig.focusTaskListId;
    if (listId == null) return widgetTargetList;
    final matches = _taskLists.where((l) => l.id == listId);
    return matches.isNotEmpty ? matches.first : null;
  }

  List<TaskItemModel> get focusListTasks {
    final targetId = focusTargetList?.id;
    if (targetId == null) return const [];
    if (targetId == _activeListId) return List.unmodifiable(_tasks);
    return List.unmodifiable(_focusListTasks);
  }

  List<TaskItemModel> get focusQueue => WidgetBridgeService.resolveFocusQueue(
        focusListTasks,
        preferredTaskId: _widgetConfig.focusTaskId,
      );

  TaskItemModel? get focusTask {
    final queue = focusQueue;
    return queue.isNotEmpty ? queue.first : null;
  }

  /// Display label for the selected Quiet Focus category (or `All Categories`).
  String get quietFocusCategoryTitle {
    final categoryId = _widgetConfig.quietFocusCategoryId;
    if (categoryId == null || categoryId.isEmpty) {
      return 'All Categories';
    }
    final match = _taskLists.where((l) => l.id == categoryId).firstOrNull;
    return match?.title ?? 'All Categories';
  }

  /// Resolved top task entry for Quiet Focus preview inside the app.
  ({TaskItemModel task, String categoryTitle})? get quietFocusTopEntry {
    final categoryId = _widgetConfig.quietFocusCategoryId;
    final activeTitle = activeList?.title ?? 'My Tasks';
    final source = _quietFocusEntries.isNotEmpty
        ? _quietFocusEntries
        : _tasks
            .map((t) => (task: t, categoryTitle: activeTitle))
            .toList();
    final queue = WidgetBridgeService.resolveQuietFocusQueue(
      source,
      categoryId: categoryId,
    );
    return queue.isNotEmpty ? queue.first : null;
  }

  List<TaskItemModel> get allTasks => List.unmodifiable(_tasks);

  List<TaskItemModel> get pendingTasks {
    return _applySearch(_tasks.where((t) => !t.isCompleted).toList());
  }

  List<TaskItemModel> get completedTasks {
    return _applySearch(_tasks.where((t) => t.isCompleted).toList());
  }

  List<TaskItemModel> _applySearch(List<TaskItemModel> source) {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return source;
    return source.where((t) {
      final matchesRoot = t.title.toLowerCase().contains(q) ||
          t.notes.toLowerCase().contains(q);
      final matchesSubtask =
          t.subtasks.any((s) => s.title.toLowerCase().contains(q));
      return matchesRoot || matchesSubtask;
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Lifecycle & Auth
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    _widgetConfig = await _widgetBridge.loadConfig();
    _alarmConfig = await _alarmService.loadConfig();
    _alarmPermissions = await _alarmService.getPermissionStatus();

    _authSub = _authService.onCurrentUserChanged.listen((account) {
      _user = account;
      notifyListeners();
    });

    try {
      final account = await _authService.signInSilently();
      _user = account;
      if (account != null) {
        await refreshAll();
        await drainPendingAlarmActions();
        await schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes);
      } else {
        await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
        await _alarmService.cancelAll();
      }
    } catch (e) {
      _errorMessage = 'Failed to initialize session: $e';
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> signIn() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final account = await _authService.signIn();
      if (account == null) {
        return false;
      }
      _user = account;
      await refreshAll();
      await schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes);
      return true;
    } catch (e) {
      _errorMessage = _formatSignInError(e);
      return false;
    } finally {
      _setLoading(false);
    }
  }

  String _formatSignInError(Object error) {
    final text = error.toString();
    if (error is PlatformException) {
      if (error.code == 'network_error' || text.contains('ApiException: 7')) {
        return 'Connection failed while signing in to Google. Check your internet connection, VPN/DNS, or emulator network and try again.';
      }
      if (error.code == 'sign_in_canceled' ||
          text.contains('ApiException: 12501')) {
        return 'Google Sign-In was cancelled.';
      }
      if (text.contains('ApiException: 10')) {
        return 'Google Sign-In configuration error (DEVELOPER_ERROR). Check OAuth2 SHA-1 & package name setup.\n$error';
      }
    }
    return 'Google Sign-In failed.\n$error';
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _authService.signOut();
      _user = null;
      _taskLists = [];
      _tasks = [];
      _activeListId = null;
      _errorMessage = null;
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      await _alarmService.cancelAll();
      _scheduledAlarms = const [];
    } finally {
      _setLoading(false);
    }
  }

  // ---------------------------------------------------------------------------
  // Search & Navigation
  // ---------------------------------------------------------------------------

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> selectTaskList(String listId) async {
    if (_activeListId == listId) return;
    _activeListId = listId;
    notifyListeners();
    await fetchActiveListTasks();
  }

  // ---------------------------------------------------------------------------
  // Sync & Task Lists CRUD
  // ---------------------------------------------------------------------------

  Future<void> refreshAll() async {
    if (!isSignedIn) return;
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _taskLists = await _tasksService.fetchTaskLists();
      if (_taskLists.isEmpty) {
        _activeListId = null;
        _tasks = [];
      } else {
        final stillExists = _taskLists.any((l) => l.id == _activeListId);
        if (!stillExists) {
          final preferred = _widgetConfig.selectedTaskListId;
          _activeListId = _taskLists.any((l) => l.id == preferred)
              ? preferred
              : _taskLists.first.id;
        }
        _tasks = await _tasksService.fetchTasks(
          _activeListId!,
          showCompleted: true,
        );
      }
      _lastSyncedAt = DateTime.now();
      await pushCurrentToWidget();
      await _syncAlarms();
    } catch (e) {
      _errorMessage = 'Could not sync with Google Tasks: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> fetchActiveListTasks() async {
    final listId = _activeListId;
    if (!isSignedIn || listId == null) return;
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _tasksService.fetchTasks(listId, showCompleted: true);
      _lastSyncedAt = DateTime.now();
      if (_widgetConfig.selectedTaskListId == null ||
          _widgetConfig.selectedTaskListId == listId) {
        await pushCurrentToWidget();
      }
      await _syncAlarms();
    } catch (e) {
      _errorMessage = 'Failed to load tasks: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> createTaskList(String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    _isSyncing = true;
    notifyListeners();
    try {
      final created = await _tasksService.createTaskList(trimmed);
      _taskLists = [..._taskLists, created];
      _activeListId = created.id;
      _tasks = [];
      await pushCurrentToWidget();
    } catch (e) {
      _errorMessage = 'Failed to create list: $e';
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> renameTaskList(String listId, String newTitle) async {
    final trimmed = newTitle.trim();
    if (trimmed.isEmpty) return;
    try {
      final updated = await _tasksService.renameTaskList(listId, trimmed);
      _taskLists = [
        for (final list in _taskLists) list.id == listId ? updated : list,
      ];
      await pushCurrentToWidget();
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to rename list: $e';
      notifyListeners();
    }
  }

  Future<void> deleteTaskList(String listId) async {
    if (_taskLists.length <= 1) {
      _errorMessage = 'At least one task list must remain.';
      notifyListeners();
      return;
    }
    try {
      await _tasksService.deleteTaskList(listId);
      _taskLists = _taskLists.where((l) => l.id != listId).toList();
      if (_widgetConfig.selectedTaskListId == listId) {
        _widgetConfig = _widgetConfig.copyWith(clearSelectedTaskList: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_widgetConfig.focusTaskListId == listId) {
        _widgetConfig = _widgetConfig.copyWith(
          clearFocusTaskList: true,
          clearFocusTaskId: true,
        );
        _focusListTasks = [];
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_widgetConfig.quietFocusCategoryId == listId) {
        _widgetConfig = _widgetConfig.copyWith(clearQuietFocusCategory: true);
        _quietFocusEntries = [];
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      if (_activeListId == listId) {
        _activeListId = _taskLists.first.id;
        await fetchActiveListTasks();
      } else {
        await pushCurrentToWidget();
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete list: $e';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Tasks & Subtasks CRUD
  // ---------------------------------------------------------------------------

  Future<void> addTask({
    required String title,
    String? taskListId,
    String notes = '',
    TaskPriority priority = TaskPriority.none,
    DateTime? due,
    String? dueTime,
    List<int> repeatDays = const [],
    bool isStarred = false,
    int remindBeforeMinutes = 60,
    String? parentId,
  }) async {
    final targetListId = taskListId ?? _activeListId;
    if (targetListId == null || title.trim().isEmpty || _isAddingTask) return;

    _isAddingTask = true;
    try {
      await _tasksService.createTask(
        taskListId: targetListId,
        title: title,
        notes: notes,
        priority: priority,
        due: due,
        dueTime: dueTime,
        repeatDays: repeatDays,
        isStarred: isStarred,
        remindBeforeMinutes: remindBeforeMinutes,
        parentId: parentId,
      );
      if (targetListId == _activeListId) {
        await fetchActiveListTasks();
      } else {
        _activeListId = targetListId;
        await fetchActiveListTasks();
      }
    } catch (e) {
      _errorMessage = 'Failed to add task: $e';
      notifyListeners();
    } finally {
      _isAddingTask = false;
    }
  }

  Future<void> updateTask(TaskItemModel task) async {
    try {
      await _tasksService.updateTask(task);
      await fetchActiveListTasks();
    } catch (e) {
      _errorMessage = 'Failed to update task: $e';
      notifyListeners();
    }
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

    final nextCompleted = !task.isCompleted;

    if (nextCompleted && task.hasRepeat) {
      final nextDue = task.nextRepeatDate();
      if (nextDue != null) {
        final rescheduled = task.copyWith(
          isCompleted: false,
          due: nextDue,
        );
        _replaceTaskInMemory(rescheduled);
        notifyListeners();

        try {
          await _tasksService.advanceRepeatingTask(task, nextDue: nextDue);
          _lastSyncedAt = DateTime.now();
          await pushCurrentToWidget();
          await _syncAlarms();
          notifyListeners();
          return nextDue;
        } catch (e) {
          _replaceTaskInMemory(task);
          _errorMessage = 'Failed to reschedule repeating task: $e';
          notifyListeners();
          return null;
        } finally {
          _inFlightToggleIds.remove(task.id);
        }
      }
    }

    // Optimistic UI update
    _replaceTaskInMemory(task.copyWith(isCompleted: nextCompleted));
    notifyListeners();

    try {
      await _tasksService.toggleTaskCompletion(
        taskListId: task.taskListId,
        taskId: task.id,
        completed: nextCompleted,
      );
      _lastSyncedAt = DateTime.now();
      await pushCurrentToWidget();
      await _syncAlarms();
      return null;
    } catch (e) {
      // Revert on failure
      _replaceTaskInMemory(task);
      _errorMessage = 'Failed to update task status: $e';
      notifyListeners();
      return null;
    } finally {
      _inFlightToggleIds.remove(task.id);
    }
  }

  Future<TaskItemModel?> deleteTask(TaskItemModel task) async {
    try {
      await _tasksService.deleteTask(
        taskListId: task.taskListId,
        taskId: task.id,
      );
      if (_widgetConfig.focusTaskId == task.id) {
        _widgetConfig = _widgetConfig.copyWith(clearFocusTaskId: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      await fetchActiveListTasks();
      return task;
    } catch (e) {
      _errorMessage = 'Failed to delete task: $e';
      notifyListeners();
      return null;
    }
  }

  void _replaceTaskInMemory(TaskItemModel updated) {
    if (!updated.isSubtask) {
      final list = _tasks
          .map((t) => t.id == updated.id ? updated : t)
          .toList();
      list.sort((a, b) {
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
        return (a.position ?? '').compareTo(b.position ?? '');
      });
      _tasks = list;
      return;
    }

    _tasks = _tasks.map((root) {
      if (root.id != updated.parent) return root;
      final subs = root.subtasks
          .map((s) => s.id == updated.id ? updated : s)
          .toList();
      return root.copyWith(subtasks: subs);
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Alarms & Reminders
  // ---------------------------------------------------------------------------

  Future<void> _syncAlarms() async {
    if (!isSignedIn) {
      await _alarmService.cancelAll();
      _scheduledAlarms = const [];
      return;
    }
    try {
      // Collect tasks from active list (and cached focus list if different)
      // while avoiding duplicate task IDs.
      final byId = <String, TaskItemModel>{};
      for (final task in _tasks) {
        byId[task.id] = task;
      }
      for (final task in _focusListTasks) {
        byId.putIfAbsent(task.id, () => task);
      }
      _scheduledAlarms = await _alarmService.syncAlarmsForTasks(
        tasks: byId.values.toList(),
        config: _alarmConfig,
      );
    } catch (_) {
      // Never break primary task flows if alarm scheduling fails transiently.
    }
  }

  Future<void> updateAlarmConfig(TaskAlarmConfig nextConfig) async {
    _alarmConfig = nextConfig;
    await _alarmService.saveConfig(nextConfig);
    await _syncAlarms();
    notifyListeners();
  }

  Future<void> refreshAlarmPermissions() async {
    _alarmPermissions = await _alarmService.getPermissionStatus();
    notifyListeners();
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await _alarmService.requestNotificationPermission();
    await refreshAlarmPermissions();
    if (granted) {
      await _syncAlarms();
      notifyListeners();
    }
    return granted;
  }

  Future<void> openExactAlarmSettings() async {
    await _alarmService.openExactAlarmSettings();
  }

  Future<void> openNotificationSettings() async {
    await _alarmService.openNotificationSettings();
  }

  Future<void> sendTestAlarm() async {
    await _alarmService.sendTestNotification();
  }

  Future<void> drainPendingAlarmActions() async {
    if (!isSignedIn) return;
    final actions = await _alarmService.drainPendingDoneActions();
    if (actions.isEmpty) return;

    var changed = false;
    for (final action in actions) {
      try {
        final existing = await _tasksService.fetchTaskById(
          taskListId: action.taskListId,
          taskId: action.taskId,
        );
        if (existing != null && !existing.isCompleted) {
          if (existing.hasRepeat) {
            await _tasksService.advanceRepeatingTask(existing);
          } else {
            await _tasksService.toggleTaskCompletion(
              taskListId: existing.taskListId,
              taskId: existing.id,
              completed: true,
            );
          }
          changed = true;
        }
      } catch (_) {
        // Ignore stale or deleted task IDs from notification actions.
      }
    }
    if (changed) {
      await fetchActiveListTasks();
    }
  }

  // ---------------------------------------------------------------------------
  // Widget Customization & Sync
  // ---------------------------------------------------------------------------

  Future<void> updateWidgetConfig(
    WidgetConfig nextConfig, {
    bool rescheduleSync = false,
  }) async {
    _widgetConfig = nextConfig;
    await _widgetBridge.saveConfig(nextConfig);
    notifyListeners();

    if (rescheduleSync) {
      await schedulePeriodicWidgetSync(nextConfig.syncIntervalMinutes);
    }
    await pushCurrentToWidget();
  }

  Future<void> loadFocusListTasks(String listId) async {
    if (!isSignedIn) return;
    if (listId == _activeListId) {
      _focusListTasks = List.of(_tasks);
      notifyListeners();
      return;
    }
    try {
      _focusListTasks = await _tasksService.fetchTasks(
        listId,
        showCompleted: true,
      );
      notifyListeners();
    } catch (_) {
      // Ignore transient load failures in settings dropdown.
    }
  }

  Future<void> pushCurrentToWidget() async {
    if (!isSignedIn) {
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      return;
    }

    final target = widgetTargetList;
    List<TaskItemModel> widgetTasks = _tasks;

    if (target != null && target.id != _activeListId) {
      try {
        widgetTasks = await _tasksService.fetchTasks(
          target.id,
          showCompleted: true,
        );
      } catch (_) {
        // Fallback to active tasks if target fetch fails transiently.
      }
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
        try {
          _focusListTasks = await _tasksService.fetchTasks(
            fList.id,
            showCompleted: true,
          );
        } catch (_) {
          // Keep cached _focusListTasks on transient error.
        }
        source = _focusListTasks;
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
          try {
            catTasks = await _tasksService.fetchTasks(
              matching.id,
              showCompleted: true,
            );
          } catch (_) {
            catTasks = const [];
          }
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
          try {
            listTasks = await _tasksService.fetchTasks(
              list.id,
              showCompleted: false,
            );
          } catch (_) {
            listTasks = const [];
          }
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
    notifyListeners();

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
      accountEmail: _user?.email,
    );
  }

  Future<bool?> pinWidgetToHomeScreen({
    WidgetKind kind = WidgetKind.taskList,
  }) {
    return _widgetBridge.requestPinWidget(kind: kind);
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }
}
