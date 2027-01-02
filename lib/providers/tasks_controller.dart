import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/task_alarm_config.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import '../models/trash_item_model.dart';
import '../models/user_session.dart';
import '../models/widget_config.dart';
import '../services/app_database.dart';
import '../services/backend_auth_client.dart';
import '../services/backend_workspace_client.dart';
import '../services/background_sync.dart';
import '../services/connectivity_service.dart';
import '../services/google_auth_service.dart';
import '../services/google_tasks_service.dart';
import '../services/local_guest_migration_service.dart';
import '../services/note_lock_service.dart';
import '../services/offline_sync_queue.dart';
import '../services/session_service.dart';
import '../services/task_alarm_service.dart';
import '../services/widget_bridge_service.dart';

part 'tasks/tasks_auth_sync.dart';
part 'tasks/tasks_crud.dart';
part 'tasks/tasks_alarms.dart';
part 'tasks/tasks_widget_sync.dart';

/// Primary state controller for Google Tasks, local SQLite cache, alarms,
/// and home screen widgets.
///
/// Method implementations are grouped into cohesive extensions under
/// `lib/providers/tasks/`.
class TasksController extends ChangeNotifier {
  TasksController({
    GoogleAuthService? authService,
    WidgetBridgeService? widgetBridge,
    TaskAlarmService? alarmService,
    AppDatabase? database,
    SessionService? sessionService,
    GoogleTasksService? tasksService,
    GoogleTasksService? silentTasksService,
  })  : _authService = authService ?? GoogleAuthService(),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _alarmService = alarmService ?? TaskAlarmService(),
        _db = database ?? AppDatabase.instance,
        _sessionService = sessionService ?? SessionService(database: database) {
    _tasksService =
        tasksService ?? GoogleTasksService(_authService, promptIfNecessary: true);
    _silentTasksService = silentTasksService ??
        GoogleTasksService(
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
  bool _showAllLists = false;
  List<TaskItemModel> _tasks = [];
  List<TaskItemModel> _allListsTasks = [];
  List<TrashedTaskModel> _trashedTasks = [];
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
  final Map<String, Future<bool>> _inFlightListCreates =
      <String, Future<bool>>{};
  Timer? _realtimeRefreshDebounce;
  String? _errorMessage;
  String _searchQuery = '';
  DateTime? _lastSyncedAt;
  int _pendingSyncCount = 0;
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
  int _lastMergedGuestItemCount = 0;

  /// Number of `local_guest` records merged & queued during the most recent
  /// [signIn] call (0 when no local data was migrated).
  int get lastMergedGuestItemCount => _lastMergedGuestItemCount;
  GoogleSignInAccount? get user => _user;
  UserSession? get session => _session;
  String? get currentUserId => _user?.id ?? _session?.userId;
  String? get currentUserEmail => _user?.email ?? _session?.email;
  bool get isSignedIn => _user != null || _session != null;
  bool get isLocalGuest => _session?.isLocalGuest == true && _user == null;
  bool get isInitializing => _isInitializing;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get needsReauth => _needsReauth;
  bool get isBackendAuthEnabled => _authService.isBackendEnabled;
  String? get errorMessage => _errorMessage;
  String get searchQuery => _searchQuery;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  int get pendingSyncCount => _pendingSyncCount;
  WidgetConfig get widgetConfig => _widgetConfig;
  TaskAlarmConfig get alarmConfig => _alarmConfig;
  AlarmPermissionStatus get alarmPermissions => _alarmPermissions;
  List<ScheduledTaskAlarm> get scheduledAlarms =>
      List.unmodifiable(_scheduledAlarms);
  int get scheduledAlarmCount => _scheduledAlarms.length;
  List<TaskListModel> get taskLists =>
      List.unmodifiable(_taskLists.where((l) => !l.isArchived));
  List<TaskListModel> get archivedTaskLists =>
      List.unmodifiable(_taskLists.where((l) => l.isArchived));
  List<TaskListModel> get allTaskLists => List.unmodifiable(_taskLists);
  String? get activeListId => _activeListId;
  bool get isShowingAllLists => _showAllLists;

  List<TaskItemModel> get _visibleTasks =>
      _showAllLists ? _allListsTasks : _tasks;

  TaskListModel? get activeList {
    final activeLists = _taskLists.where((l) => !l.isArchived).toList();
    if (activeLists.isEmpty) return null;
    if (_activeListId == null) return activeLists.first;
    return activeLists.firstWhere(
      (list) => list.id == _activeListId,
      orElse: () => activeLists.first,
    );
  }

  TaskListModel? get widgetTargetList {
    final activeLists = _taskLists.where((l) => !l.isArchived).toList();
    if (activeLists.isEmpty) return null;
    final targetId = _widgetConfig.selectedTaskListId;
    if (targetId == null) return activeList;
    return activeLists.firstWhere(
      (list) => list.id == targetId,
      orElse: () => activeLists.first,
    );
  }

  TaskListModel? get focusTargetList {
    final activeLists = _taskLists.where((l) => !l.isArchived).toList();
    if (activeLists.isEmpty) return null;
    final listId = _widgetConfig.focusTaskListId;
    if (listId == null) return widgetTargetList;
    final matches = activeLists.where((l) => l.id == listId);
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

  List<TrashedTaskModel> get trashedTasks => List.unmodifiable(_trashedTasks);

  int get trashedCount => _trashedTasks.length;

  List<TaskItemModel> get pendingTasks {
    return _applySearch(_visibleTasks.where((t) => t.isPendingForToday()).toList());
  }

  List<TaskItemModel> get inProgressTasks => pendingTasks
      .where((t) => t.effectiveStatus == TaskStatus.inProgress)
      .toList();

  List<TaskItemModel> get todoTasks =>
      pendingTasks.where((t) => t.effectiveStatus == TaskStatus.todo).toList();

  List<TaskItemModel> get blockedTasks => pendingTasks
      .where((t) => t.effectiveStatus == TaskStatus.blocked)
      .toList();

  List<TaskItemModel> get completedTasks {
    return _applySearch(
      _visibleTasks
          .where((t) => t.isCompleted || t.isRecurringCompletedToday())
          .toList(),
    );
  }

  List<TaskItemModel> get upcomingTasks {
    return _applySearch(
        _visibleTasks.where((t) => t.isFutureRecurring()).toList());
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

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<List<BackendSessionInfo>> listActiveSessions() {
    return _authService.listSessions();
  }

  Future<void> revokeActiveSession(String sessionId) {
    return _authService.revokeSession(sessionId);
  }

  Future<CloudBackupMetadata?> getCloudBackupMetadata() {
    return _authService.getCloudBackupMetadata();
  }

  Future<CloudBackupMetadata> uploadCloudBackup({
    required String payloadJson,
    int version = 1,
    int? notesCount,
    int? focusSessionsCount,
    int? habitsCount,
    int? journalsCount,
  }) {
    return _authService.uploadCloudBackup(
      payloadJson: payloadJson,
      version: version,
      notesCount: notesCount,
      focusSessionsCount: focusSessionsCount,
      habitsCount: habitsCount,
      journalsCount: journalsCount,
    );
  }

  Future<List<CloudBackupSnapshot>> listCloudBackupHistory() {
    return _authService.listCloudBackupHistory();
  }

  Future<CloudBackupData> downloadCloudBackupSnapshot(String snapshotId) {
    return _authService.downloadCloudBackupSnapshot(snapshotId);
  }

  Future<CloudBackupData> downloadCloudBackup() {
    return _authService.downloadCloudBackup();
  }

  Future<Map<String, Object?>> downloadWorkspaceBackup() {
    return _authService.downloadWorkspaceBackup();
  }

  Future<Map<String, Object?>> restoreWorkspaceBackup(
    Map<String, Object?> workspace,
  ) {
    return _authService.restoreWorkspaceBackup(workspace);
  }

  Future<bool> deleteCloudBackup() {
    return _authService.deleteCloudBackup();
  }

  void _notify() => notifyListeners();

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _realtimeRefreshDebounce?.cancel();
    _authSub?.cancel();
    _reauthSub?.cancel();
    super.dispose();
  }
}
