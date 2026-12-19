import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/widget_config.dart';
import '../services/background_sync.dart';
import '../services/google_auth_service.dart';
import '../services/google_tasks_service.dart';
import '../services/widget_bridge_service.dart';

class TasksController extends ChangeNotifier {
  TasksController({
    GoogleAuthService? authService,
    WidgetBridgeService? widgetBridge,
  })  : _authService = authService ?? GoogleAuthService(),
        _widgetBridge = widgetBridge ?? WidgetBridgeService() {
    _tasksService = GoogleTasksService(_authService);
  }

  final GoogleAuthService _authService;
  final WidgetBridgeService _widgetBridge;
  late final GoogleTasksService _tasksService;
  StreamSubscription<GoogleSignInAccount?>? _authSub;

  GoogleSignInAccount? _user;
  List<TaskListModel> _taskLists = [];
  String? _activeListId;
  List<TaskItemModel> _tasks = [];
  WidgetConfig _widgetConfig = const WidgetConfig();

  bool _isInitializing = true;
  bool _isLoading = false;
  bool _isSyncing = false;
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

    _authSub = _authService.onCurrentUserChanged.listen((account) {
      _user = account;
      notifyListeners();
    });

    try {
      final account = await _authService.signInSilently();
      _user = account;
      if (account != null) {
        await refreshAll();
        await schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes);
      } else {
        await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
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
      _errorMessage =
          'Google Sign-In failed. Check OAuth2 SHA-1 & package name setup.\n$e';
      return false;
    } finally {
      _setLoading(false);
    }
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
    String? parentId,
  }) async {
    final targetListId = taskListId ?? _activeListId;
    if (targetListId == null || title.trim().isEmpty) return;

    try {
      await _tasksService.createTask(
        taskListId: targetListId,
        title: title,
        notes: notes,
        priority: priority,
        due: due,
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

  Future<void> toggleTaskCompletion(TaskItemModel task) async {
    final nextCompleted = !task.isCompleted;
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
    } catch (e) {
      // Revert on failure
      _replaceTaskInMemory(task);
      _errorMessage = 'Failed to update task status: $e';
      notifyListeners();
    }
  }

  Future<TaskItemModel?> deleteTask(TaskItemModel task) async {
    try {
      await _tasksService.deleteTask(
        taskListId: task.taskListId,
        taskId: task.id,
      );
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
        return a.priority.sortWeight.compareTo(b.priority.sortWeight);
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
          showCompleted: _widgetConfig.showCompleted,
        );
      } catch (_) {
        // Fallback to active tasks if target fetch fails transiently.
      }
    }

    await _widgetBridge.pushSnapshot(
      activeList: target,
      tasks: widgetTasks,
      config: _widgetConfig,
      isSignedIn: true,
      accountEmail: _user?.email,
    );
  }

  Future<bool?> pinWidgetToHomeScreen() {
    return _widgetBridge.requestPinWidget();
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
