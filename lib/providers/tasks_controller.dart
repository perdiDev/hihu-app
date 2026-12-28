import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/task_alarm_config.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/user_session.dart';
import '../models/widget_config.dart';
import '../services/app_database.dart';
import '../services/background_sync.dart';
import '../services/google_auth_service.dart';
import '../services/google_tasks_service.dart';
import '../services/session_service.dart';
import '../services/task_alarm_service.dart';
import '../services/widget_bridge_service.dart';

class TasksController extends ChangeNotifier {
  TasksController({
    GoogleAuthService? authService,
    WidgetBridgeService? widgetBridge,
    TaskAlarmService? alarmService,
    AppDatabase? database,
    SessionService? sessionService,
  })  : _authService = authService ?? GoogleAuthService(),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _alarmService = alarmService ?? TaskAlarmService(),
        _db = database ?? AppDatabase.instance,
        _sessionService = sessionService ?? SessionService(database: database) {
    _tasksService = GoogleTasksService(_authService, promptIfNecessary: true);
    _silentTasksService = GoogleTasksService(
      _authService,
      promptIfNecessary: false,
    );
  }

  final GoogleAuthService _authService;
  final WidgetBridgeService _widgetBridge;
  final TaskAlarmService _alarmService;
  final AppDatabase _db;
  final SessionService _sessionService;
  late final GoogleTasksService _tasksService;
  late final GoogleTasksService _silentTasksService;
  StreamSubscription<GoogleSignInAccount?>? _authSub;
  StreamSubscription<bool>? _reauthSub;

  GoogleSignInAccount? _user;
  UserSession? _session;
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
  bool _needsReauth = false;
  final Set<String> _inFlightToggleIds = <String>{};
  bool _isAddingTask = false;
  String? _errorMessage;
  String _searchQuery = '';
  DateTime? _lastSyncedAt;
  List<String> _taskListOrder = const [];
  final Map<String, List<String>> _taskOrderByListId = {};

  static String _listOrderKey(String userId) => '$userId:order:task_lists';
  static String _taskOrderKey(String userId, String listId) =>
      '$userId:order:tasks:$listId';

  /// Applies a persisted list ID order to [lists]. Lists not present in
  /// [orderedIds] keep their relative order at the end.
  static List<TaskListModel> applyTaskListOrder(
    List<TaskListModel> lists,
    List<String> orderedIds,
  ) {
    if (orderedIds.isEmpty || lists.length <= 1) return lists;
    final indexById = <String, int>{
      for (var i = 0; i < orderedIds.length; i++) orderedIds[i]: i,
    };
    final result = List<TaskListModel>.of(lists);
    result.sort((a, b) {
      final idxA = indexById[a.id];
      final idxB = indexById[b.id];
      if (idxA != null && idxB != null) return idxA.compareTo(idxB);
      if (idxA != null) return -1;
      if (idxB != null) return 1;
      return 0;
    });
    return result;
  }

  /// Applies a persisted pending-task ID order to [tasks]. Tasks in [orderedIds]
  /// stay in that exact order at the top, followed by unordered pending tasks,
  /// followed by completed tasks.
  static List<TaskItemModel> applyTaskOrder(
    List<TaskItemModel> tasks,
    List<String> orderedIds,
  ) {
    if (orderedIds.isEmpty || tasks.length <= 1) return tasks;
    final indexById = <String, int>{
      for (var i = 0; i < orderedIds.length; i++) orderedIds[i]: i,
    };
    final pending = tasks.where((t) => !t.isCompleted).toList();
    final completed = tasks.where((t) => t.isCompleted).toList();
    pending.sort((a, b) {
      final idxA = indexById[a.id];
      final idxB = indexById[b.id];
      if (idxA != null && idxB != null) return idxA.compareTo(idxB);
      if (idxA != null) return -1;
      if (idxB != null) return 1;
      return 0;
    });
    return [...pending, ...completed];
  }

  // Getters
  GoogleSignInAccount? get user => _user;
  UserSession? get session => _session;
  String? get currentUserId => _user?.id ?? _session?.userId;
  String? get currentUserEmail => _user?.email ?? _session?.email;
  bool get isSignedIn => _user != null || _session != null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get needsReauth => _needsReauth;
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
    return _applySearch(_tasks.where((t) => t.isPendingForToday()).toList());
  }

  List<TaskItemModel> get completedTasks {
    return _applySearch(
      _tasks
          .where((t) => t.isCompleted || t.isRecurringCompletedToday())
          .toList(),
    );
  }

  List<TaskItemModel> get upcomingTasks {
    return _applySearch(_tasks.where((t) => t.isFutureRecurring()).toList());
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
  // Lifecycle & Auth (Local-First)
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    // Load local configuration and persisted session concurrently so the first
    // frame renders as fast as possible.
    final configFuture = _widgetBridge.loadConfig();
    final alarmConfigFuture = _alarmService.loadConfig();
    final alarmPermsFuture = _alarmService.getPermissionStatus();
    final sessionFuture = _sessionService.loadActiveSession();

    _widgetConfig = await configFuture;
    _alarmConfig = await alarmConfigFuture;
    _alarmPermissions = await alarmPermsFuture;
    _session = await sessionFuture;

    _authSub = _authService.onCurrentUserChanged.listen((account) {
      _user = account;
      if (account != null) {
        unawaited(_persistSession(account));
      }
      notifyListeners();
    });

    _needsReauth = _authService.needsReauth;
    _reauthSub = _authService.onReauthRequiredChanged.listen((required) {
      if (_needsReauth == required) return;
      _needsReauth = required;
      notifyListeners();
    });

    try {
      final cachedSession = _session;
      if (cachedSession != null) {
        // Seed the session identity so cold-start/background requests can
        // obtain OAuth2 tokens silently without triggering Credential Manager.
        _authService.setSessionHint(
          userId: cachedSession.userId,
          email: cachedSession.email,
        );
        // Fast path: hydrate cached workspace from SQLite and show UI immediately.
        await _hydrateFromDatabase(cachedSession);
        _isInitializing = false;
        notifyListeners();

        // Re-verify Google session and sync in the background (stale-while-revalidate).
        unawaited(_verifySessionAndSyncInBackground());
        return;
      }

      // No local session yet — show AuthScreen directly without triggering
      // Credential Manager's account-picker sheet on cold start.
      await _widgetBridge.clearWidgetOnSignOut(_widgetConfig);
      await _alarmService.cancelAll();
    } catch (e) {
      _errorMessage = 'Failed to initialize session: $e';
    } finally {
      if (_isInitializing) {
        _isInitializing = false;
        notifyListeners();
      }
    }
  }

  Future<void> _hydrateFromDatabase(UserSession session) async {
    try {
      final userId = session.userId;
      _taskListOrder = await _db.getIdOrder(_listOrderKey(userId));
      final lists = applyTaskListOrder(
        await _db.getTaskLists(userId),
        _taskListOrder,
      );
      _taskLists = lists;

      if (lists.isNotEmpty) {
        final preferredListId = session.lastActiveListId ??
            _widgetConfig.selectedTaskListId;
        _activeListId = lists.any((l) => l.id == preferredListId)
            ? preferredListId
            : lists.first.id;

        final activeOrder = await _db.getIdOrder(
          _taskOrderKey(userId, _activeListId!),
        );
        _taskOrderByListId[_activeListId!] = activeOrder;
        _tasks = applyTaskOrder(
          await _db.getTasksForList(userId, _activeListId!),
          activeOrder,
        );
        _lastSyncedAt =
            await _db.getLastSyncTime('$userId:tasks:$_activeListId') ??
                await _db.getLastSyncTime('$userId:task_lists');

        final focusId = focusTargetList?.id;
        if (focusId != null && focusId != _activeListId) {
          final focusOrder = await _db.getIdOrder(
            _taskOrderKey(userId, focusId),
          );
          _taskOrderByListId[focusId] = focusOrder;
          _focusListTasks = applyTaskOrder(
            await _db.getTasksForList(userId, focusId),
            focusOrder,
          );
        } else {
          _focusListTasks = const [];
        }
      } else {
        _activeListId = null;
        _tasks = [];
        _focusListTasks = [];
      }
    } catch (_) {
      // Non-fatal: background sync will repopulate the cache.
    }
  }

  Future<void> _verifySessionAndSyncInBackground() async {
    try {
      final account = _authService.currentUser;
      if (account != null) {
        _user = account;
        _session = await _sessionService.saveFromGoogleAccount(
          account,
          lastActiveListId: _activeListId ?? _session?.lastActiveListId,
        );
        notifyListeners();

        await _runPostSignInSync();
        return;
      }

      final cachedSession = _session;
      if (cachedSession == null) return;
      final authorized = await _authService.hasSilentAuthorization(
        const [GoogleAuthService.tasksScope],
      );
      if (!authorized) return;

      await _runPostSignInSync();
      unawaited(_sessionService.markVerified(cachedSession.userId));
    } catch (_) {
      // Keep showing cached data when offline or temporarily unable to refresh.
    }
  }

  Future<void> _runPostSignInSync() async {
    await refreshAll(silent: true);
    await drainPendingAlarmActions();
    await schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes);
  }

  Future<void> _persistSession(GoogleSignInAccount account) async {
    try {
      _session = await _sessionService.saveFromGoogleAccount(
        account,
        lastActiveListId: _activeListId ?? _session?.lastActiveListId,
      );
    } catch (_) {
      // Non-fatal session write failure.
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
      _needsReauth = false;
      _session = await _sessionService.saveFromGoogleAccount(
        account,
        hasCalendarAccess: _authService.grantedScopes
            .contains(GoogleAuthService.calendarScope),
      );
      await _hydrateFromDatabase(_session!);
      await refreshAll();
      unawaited(schedulePeriodicWidgetSync(_widgetConfig.syncIntervalMinutes));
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
      final previousUserId = currentUserId;
      await _authService.signOut();
      await _sessionService.clearSession(userId: previousUserId);
      _user = null;
      _session = null;
      _needsReauth = false;
      _taskLists = [];
      _tasks = [];
      _focusListTasks = [];
      _quietFocusEntries = [];
      _activeListId = null;
      _taskListOrder = const [];
      _taskOrderByListId.clear();
      _lastSyncedAt = null;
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

    final userId = currentUserId;
    if (userId != null) {
      // Load cached list immediately so tab/list switching feels instant.
      try {
        final order = _taskOrderByListId[listId] ??
            await _db.getIdOrder(_taskOrderKey(userId, listId));
        _taskOrderByListId[listId] = order;
        _tasks = applyTaskOrder(
          await _db.getTasksForList(userId, listId),
          order,
        );
      } catch (_) {
        _tasks = [];
      }
      unawaited(_sessionService.setLastActiveList(userId, listId));
      _session = _session?.copyWith(lastActiveListId: listId);
    }
    notifyListeners();

    await fetchActiveListTasks(silent: _tasks.isNotEmpty);
  }

  // ---------------------------------------------------------------------------
  // Sync & Task Lists CRUD
  // ---------------------------------------------------------------------------

  Future<void> refreshAll({bool silent = false}) async {
    if (!isSignedIn) return;
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
    }
    notifyListeners();

    try {
      final service = silent ? _silentTasksService : _tasksService;
      final userId = currentUserId;
      final fetchedLists = await service.fetchTaskLists();
      if (userId != null && _taskListOrder.isEmpty) {
        _taskListOrder = await _db.getIdOrder(_listOrderKey(userId));
      }
      _taskLists = applyTaskListOrder(fetchedLists, _taskListOrder);

      final now = DateTime.now();
      if (userId != null) {
        unawaited(_db.replaceTaskLists(userId, _taskLists, syncedAt: now));
      }

      if (_taskLists.isEmpty) {
        _activeListId = null;
        _tasks = [];
      } else {
        final stillExists = _taskLists.any((l) => l.id == _activeListId);
        if (!stillExists) {
          final preferred =
              _session?.lastActiveListId ?? _widgetConfig.selectedTaskListId;
          _activeListId = _taskLists.any((l) => l.id == preferred)
              ? preferred
              : _taskLists.first.id;
        }
        final activeId = _activeListId!;
        if (userId != null) {
          unawaited(_sessionService.setLastActiveList(userId, activeId));
          _session = _session?.copyWith(lastActiveListId: activeId);
        }

        final fetchedTasks = await service.fetchTasks(
          activeId,
          showCompleted: true,
        );
        final order = _taskOrderByListId[activeId] ??
            (userId != null
                ? await _db.getIdOrder(_taskOrderKey(userId, activeId))
                : const <String>[]);
        _taskOrderByListId[activeId] = order;
        _tasks = applyTaskOrder(fetchedTasks, order);
        if (userId != null) {
          unawaited(
            _db.replaceTasksForList(userId, activeId, fetchedTasks, syncedAt: now),
          );
        }
      }
      _lastSyncedAt = now;
      notifyListeners();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      if (!silent || _tasks.isEmpty) {
        _errorMessage = 'Could not sync with Google Tasks: $e';
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> fetchActiveListTasks({bool silent = false}) async {
    final listId = _activeListId;
    if (!isSignedIn || listId == null) return;
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
    }
    notifyListeners();

    try {
      final service = silent ? _silentTasksService : _tasksService;
      final fetched = await service.fetchTasks(
        listId,
        showCompleted: true,
      );
      if (_activeListId != listId) return;
      final now = DateTime.now();
      final userId = currentUserId;
      final order = _taskOrderByListId[listId] ??
          (userId != null
              ? await _db.getIdOrder(_taskOrderKey(userId, listId))
              : const <String>[]);
      _taskOrderByListId[listId] = order;
      _tasks = applyTaskOrder(fetched, order);
      _lastSyncedAt = now;

      if (userId != null) {
        unawaited(
          _db.replaceTasksForList(userId, listId, fetched, syncedAt: now),
        );
      }

      if (_widgetConfig.selectedTaskListId == null ||
          _widgetConfig.selectedTaskListId == listId) {
        unawaited(pushCurrentToWidget());
      }
      unawaited(_syncAlarms());
    } catch (e) {
      if (!silent || _tasks.isEmpty) {
        _errorMessage = 'Failed to load tasks: $e';
      }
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
      final userId = currentUserId;
      if (userId != null) {
        unawaited(_db.upsertTaskList(userId, created));
        unawaited(_sessionService.setLastActiveList(userId, created.id));
        _session = _session?.copyWith(lastActiveListId: created.id);
      }
      unawaited(pushCurrentToWidget());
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
      final userId = currentUserId;
      if (userId != null) {
        unawaited(_db.upsertTaskList(userId, updated));
      }
      notifyListeners();
      unawaited(pushCurrentToWidget());
    } catch (e) {
      _errorMessage = 'Failed to rename list: $e';
      notifyListeners();
    }
  }

  Future<void> reorderTaskLists(
    int oldIndex,
    int newIndex, {
    bool adjustNewIndex = true,
  }) async {
    if (oldIndex < 0 || oldIndex >= _taskLists.length) return;
    if (adjustNewIndex && newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= _taskLists.length || oldIndex == newIndex) {
      return;
    }

    final reordered = List<TaskListModel>.of(_taskLists);
    final moved = reordered.removeAt(oldIndex);
    reordered.insert(newIndex, moved);
    _taskLists = reordered;
    _taskListOrder = reordered.map((l) => l.id).toList();
    notifyListeners();

    final userId = currentUserId;
    if (userId != null) {
      unawaited(_db.setIdOrder(_listOrderKey(userId), _taskListOrder));
      unawaited(_db.replaceTaskLists(userId, _taskLists));
    }
  }

  Future<void> reorderPendingTasks(
    int oldIndex,
    int newIndex, {
    bool adjustNewIndex = true,
  }) async {
    final listId = _activeListId;
    if (listId == null) return;
    final pending = _tasks.where((t) => !t.isCompleted).toList();
    if (oldIndex < 0 || oldIndex >= pending.length) return;
    if (adjustNewIndex && newIndex > oldIndex) {
      newIndex -= 1;
    }
    if (newIndex < 0 || newIndex >= pending.length || oldIndex == newIndex) {
      return;
    }

    final completed = _tasks.where((t) => t.isCompleted).toList();
    final moved = pending.removeAt(oldIndex);
    pending.insert(newIndex, moved);

    final previousId = newIndex > 0 ? pending[newIndex - 1].id : null;
    final newOrderIds = pending.map((t) => t.id).toList();

    _taskOrderByListId[listId] = newOrderIds;
    _tasks = [...pending, ...completed];
    notifyListeners();

    final userId = currentUserId;
    if (userId != null) {
      unawaited(_db.setIdOrder(_taskOrderKey(userId, listId), newOrderIds));
    }

    unawaited(pushCurrentToWidget());

    if (isSignedIn) {
      unawaited(
        _silentTasksService
            .moveTask(
              taskListId: listId,
              taskId: moved.id,
              previousTaskId: previousId,
            )
            .catchError((_) => moved),
      );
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
      _taskListOrder = _taskListOrder.where((id) => id != listId).toList();
      _taskOrderByListId.remove(listId);
      final userId = currentUserId;
      if (userId != null) {
        unawaited(_db.deleteTaskListById(userId, listId));
        unawaited(_db.setIdOrder(_listOrderKey(userId), _taskListOrder));
        unawaited(_db.deleteSyncMetaKey(_taskOrderKey(userId, listId)));
      }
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
        if (userId != null) {
          _tasks = await _db.getTasksForList(userId, _activeListId!);
          unawaited(_sessionService.setLastActiveList(userId, _activeListId!));
        }
        notifyListeners();
        unawaited(fetchActiveListTasks(silent: _tasks.isNotEmpty));
      } else {
        notifyListeners();
        unawaited(pushCurrentToWidget());
      }
    } catch (e) {
      _errorMessage = 'Failed to delete list: $e';
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Tasks & Subtasks CRUD (Fast Local-First Updates)
  // ---------------------------------------------------------------------------

  Future<void> addTask({
    required String title,
    String? taskListId,
    String notes = '',
    TaskPriority priority = TaskPriority.none,
    DateTime? due,
    String? dueTime,
    List<int> repeatDays = const [],
    TaskRecurrence? recurrence,
    bool isStarred = false,
    int remindBeforeMinutes = 60,
    String? parentId,
  }) async {
    final targetListId = taskListId ?? _activeListId;
    if (targetListId == null || title.trim().isEmpty || _isAddingTask) return;

    _isAddingTask = true;
    try {
      final created = await _tasksService.createTask(
        taskListId: targetListId,
        title: title,
        notes: notes,
        priority: priority,
        due: due,
        dueTime: dueTime,
        repeatDays: repeatDays,
        recurrence: recurrence,
        isStarred: isStarred,
        remindBeforeMinutes: remindBeforeMinutes,
        parentId: parentId,
      );

      final userId = currentUserId;
      if (userId != null) {
        unawaited(_db.upsertTask(userId, created));
      }

      if (targetListId == _activeListId) {
        _insertTaskInMemory(created);
      } else {
        _activeListId = targetListId;
        if (userId != null) {
          _tasks = await _db.getTasksForList(userId, targetListId);
          unawaited(_sessionService.setLastActiveList(userId, targetListId));
        }
        _insertTaskInMemory(created);
      }
      _lastSyncedAt = DateTime.now();
      notifyListeners();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      _errorMessage = 'Failed to add task: $e';
      notifyListeners();
    } finally {
      _isAddingTask = false;
    }
  }

  Future<void> updateTask(TaskItemModel task) async {
    final previousTasks = _tasks;
    _replaceTaskInMemory(task);
    notifyListeners();

    final userId = currentUserId;
    try {
      final updated = await _tasksService.updateTask(task);
      _replaceTaskInMemory(updated);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, updated));
      }
      _lastSyncedAt = DateTime.now();
      notifyListeners();

      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
    } catch (e) {
      _tasks = previousTasks;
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
      notifyListeners();

      try {
        final saved = await _tasksService.revertRepeatingTaskCompletion(
          task,
          restoreDue: today,
        );
        if (saved != null) {
          _replaceTaskInMemory(saved);
          if (userId != null) {
            unawaited(_db.upsertTask(userId, saved));
          }
        }
        _lastSyncedAt = DateTime.now();
        notifyListeners();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return null;
      } catch (e) {
        _replaceTaskInMemory(task);
        if (userId != null) {
          unawaited(_db.upsertTask(userId, task));
        }
        _errorMessage = 'Failed to undo repeating task: $e';
        notifyListeners();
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
      notifyListeners();

      try {
        final saved = await _tasksService.advanceRepeatingTask(
          task,
          nextDue: nextDue,
          completedDate: now,
        );
        if (saved != null) {
          _replaceTaskInMemory(saved);
          if (userId != null) {
            unawaited(_db.upsertTask(userId, saved));
          }
        }
        _lastSyncedAt = DateTime.now();
        notifyListeners();
        unawaited(pushCurrentToWidget());
        unawaited(_syncAlarms());
        return nextDue;
      } catch (e) {
        _replaceTaskInMemory(task);
        if (userId != null) {
          unawaited(_db.upsertTask(userId, task));
        }
        _errorMessage = 'Failed to reschedule repeating task: $e';
        notifyListeners();
        return null;
      } finally {
        _inFlightToggleIds.remove(task.id);
      }
    }

    // Optimistic UI + local DB update
    final optimistic = task.copyWith(isCompleted: nextCompleted);
    _replaceTaskInMemory(optimistic);
    if (userId != null) {
      unawaited(_db.upsertTask(userId, optimistic));
    }
    notifyListeners();

    try {
      final saved = await _tasksService.toggleTaskCompletion(
        taskListId: task.taskListId,
        taskId: task.id,
        completed: nextCompleted,
      );
      final merged = saved.copyWith(subtasks: task.subtasks);
      _replaceTaskInMemory(merged);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, merged));
      }
      _lastSyncedAt = DateTime.now();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return null;
    } catch (e) {
      // Revert on failure
      _replaceTaskInMemory(task);
      if (userId != null) {
        unawaited(_db.upsertTask(userId, task));
      }
      _errorMessage = 'Failed to update task status: $e';
      notifyListeners();
      return null;
    } finally {
      _inFlightToggleIds.remove(task.id);
    }
  }

  Future<TaskItemModel?> deleteTask(TaskItemModel task) async {
    final previousTasks = _tasks;
    _removeTaskFromMemory(task);
    notifyListeners();

    final userId = currentUserId;
    try {
      await _tasksService.deleteTask(
        taskListId: task.taskListId,
        taskId: task.id,
      );
      if (userId != null) {
        unawaited(_db.deleteTaskById(userId, task.id));
      }
      if (_widgetConfig.focusTaskId == task.id) {
        _widgetConfig = _widgetConfig.copyWith(clearFocusTaskId: true);
        await _widgetBridge.saveConfig(_widgetConfig);
      }
      _lastSyncedAt = DateTime.now();
      unawaited(pushCurrentToWidget());
      unawaited(_syncAlarms());
      return task;
    } catch (e) {
      _tasks = previousTasks;
      _errorMessage = 'Failed to delete task: $e';
      notifyListeners();
      return null;
    }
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
      final filtered = _tasks.where((t) => t.id != created.id).toList();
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
  }

  void _removeTaskFromMemory(TaskItemModel task) {
    if (!task.isSubtask) {
      _tasks = _tasks.where((t) => t.id != task.id).toList();
      return;
    }
    _tasks = _tasks.map((root) {
      if (root.id != task.parent) return root;
      return root.copyWith(
        subtasks: root.subtasks.where((s) => s.id != task.id).toList(),
      );
    }).toList();
  }

  void _replaceTaskInMemory(TaskItemModel updated) {
    if (!updated.isSubtask) {
      final list = _tasks
          .map((t) => t.id == updated.id ? updated : t)
          .toList();
      _sortTasks(list);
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
        final existing = await _silentTasksService.fetchTaskById(
          taskListId: action.taskListId,
          taskId: action.taskId,
        );
        if (existing != null && !existing.isCompleted) {
          if (existing.hasRepeat) {
            await _silentTasksService.advanceRepeatingTask(existing);
          } else {
            await _silentTasksService.toggleTaskCompletion(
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
      await fetchActiveListTasks(silent: true);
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
    final userId = currentUserId;
    if (userId != null) {
      try {
        final cached = await _db.getTasksForList(userId, listId);
        if (cached.isNotEmpty) {
          final order = _taskOrderByListId[listId] ??
              await _db.getIdOrder(_taskOrderKey(userId, listId));
          _taskOrderByListId[listId] = order;
          _focusListTasks = applyTaskOrder(cached, order);
          notifyListeners();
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
              ? await _db.getIdOrder(_taskOrderKey(userId, listId))
              : const <String>[]);
      _focusListTasks = applyTaskOrder(fetched, order);
      if (userId != null) {
        unawaited(_db.replaceTasksForList(userId, listId, fetched));
      }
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
              await _db.getIdOrder(_taskOrderKey(userId, listId));
          _taskOrderByListId[listId] = order;
          final ordered = applyTaskOrder(cached, order);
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
              ? await _db.getIdOrder(_taskOrderKey(userId, listId))
              : const <String>[]);
      return applyTaskOrder(fetched, order);
    } catch (_) {
      return const [];
    }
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
    _reauthSub?.cancel();
    super.dispose();
  }
}
