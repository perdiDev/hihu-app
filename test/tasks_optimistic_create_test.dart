import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/task_alarm_config.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_list_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/models/task_recurrence.dart';
import 'package:hihuu/models/task_status.dart';
import 'package:hihuu/models/user_session.dart';
import 'package:hihuu/models/widget_config.dart';
import 'package:hihuu/providers/tasks_controller.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/google_auth_service.dart';
import 'package:hihuu/services/google_tasks_service.dart';
import 'package:hihuu/services/session_service.dart';
import 'package:hihuu/services/task_alarm_service.dart';
import 'package:hihuu/services/widget_bridge_service.dart';
import 'package:sqflite/sqflite.dart';

class _NoopBatch implements Batch {
  @override
  void insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) {}

  @override
  void rawInsert(String sql, [List<Object?>? arguments]) {}

  @override
  void update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) {}

  @override
  void rawUpdate(String sql, [List<Object?>? arguments]) {}

  @override
  void delete(String table, {String? where, List<Object?>? whereArgs}) {}

  @override
  void rawDelete(String sql, [List<Object?>? arguments]) {}

  @override
  void execute(String sql, [List<Object?>? arguments]) {}

  @override
  Future<List<Object?>> commit({
    bool? exclusive,
    bool? noResult,
    bool? continueOnError,
  }) async =>
      const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopDatabase implements Database, Transaction {
  @override
  bool get isOpen => true;

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {}

  @override
  Future<int> insert(
    String table,
    Map<String, Object?> values, {
    String? nullColumnHack,
    ConflictAlgorithm? conflictAlgorithm,
  }) async =>
      1;

  @override
  Future<int> rawInsert(String sql, [List<Object?>? arguments]) async => 1;

  @override
  Future<int> update(
    String table,
    Map<String, Object?> values, {
    String? where,
    List<Object?>? whereArgs,
    ConflictAlgorithm? conflictAlgorithm,
  }) async =>
      1;

  @override
  Future<int> rawUpdate(String sql, [List<Object?>? arguments]) async => 1;

  @override
  Future<int> delete(
    String table, {
    String? where,
    List<Object?>? whereArgs,
  }) async =>
      1;

  @override
  Future<int> rawDelete(String sql, [List<Object?>? arguments]) async => 1;

  @override
  Batch batch() => _NoopBatch();

  @override
  Future<T> transaction<T>(
    Future<T> Function(Transaction txn) action, {
    bool? exclusive,
  }) =>
      action(this);

  @override
  Future<List<Map<String, Object?>>> query(
    String table, {
    bool? distinct,
    List<String>? columns,
    String? where,
    List<Object?>? whereArgs,
    String? groupBy,
    String? having,
    String? orderBy,
    int? limit,
    int? offset,
  }) async =>
      const [];

  @override
  Future<List<Map<String, Object?>>> rawQuery(
    String sql, [
    List<Object?>? arguments,
  ]) async =>
      const [];

  @override
  Future<void> close() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopDatabaseFactory implements DatabaseFactory {
  final _db = _NoopDatabase();

  @override
  Future<Database> openDatabase(
    String path, {
    OpenDatabaseOptions? options,
  }) async =>
      _db;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSessionService extends SessionService {
  _FakeSessionService(this._session, {required super.database});

  UserSession? _session;

  @override
  Future<UserSession?> loadActiveSession() async => _session;

  @override
  Future<UserSession> saveLocalGuest({String? lastActiveListId}) async {
    _session = UserSession.localGuest(lastActiveListId: lastActiveListId);
    return _session!;
  }

  @override
  Future<void> setLastActiveList(String userId, String listId) async {
    _session = _session?.copyWith(lastActiveListId: listId);
  }

  @override
  Future<void> markVerified(String userId) async {}
}

class _NoopWidgetBridge extends WidgetBridgeService {
  @override
  Future<WidgetConfig> loadConfig() async => const WidgetConfig();

  @override
  Future<void> pushSnapshot({
    required TaskListModel? activeList,
    required List<TaskItemModel> tasks,
    required WidgetConfig config,
    required bool isSignedIn,
    TaskListModel? focusList,
    TaskItemModel? focusTask,
    List<TaskItemModel>? focusQueue,
    List<({TaskItemModel task, String categoryTitle})>? quietFocusTasks,
    String? quietFocusCategoryTitle,
    String? accountEmail,
    String? errorMessage,
    String? themePreset,
  }) async {}

  @override
  Future<void> clearWidgetOnSignOut(WidgetConfig config) async {}
}

class _NoopAlarmService extends TaskAlarmService {
  @override
  Future<TaskAlarmConfig> loadConfig() async => const TaskAlarmConfig();

  @override
  Future<AlarmPermissionStatus> getPermissionStatus() async =>
      const AlarmPermissionStatus();

  @override
  Future<List<ScheduledTaskAlarm>> syncAlarmsForTasks({
    required List<TaskItemModel> tasks,
    required TaskAlarmConfig config,
    DateTime? now,
  }) async =>
      const [];

  @override
  Future<void> cancelAll() async {}
}

class _FakeTasksService extends GoogleTasksService {
  _FakeTasksService() : super(GoogleAuthService());

  final List<String> callLog = [];
  Completer<void>? createListGate;
  Object? createListError;
  Object? createTaskError;
  int fetchTaskListsCalls = 0;
  int fetchTasksCalls = 0;

  @override
  bool get isUsingBackend => true;

  @override
  Future<List<TaskListModel>> fetchTaskLists() async {
    fetchTaskListsCalls += 1;
    callLog.add('fetchTaskLists');
    return const [];
  }

  @override
  Future<List<TaskItemModel>> fetchTasks(
    String taskListId, {
    bool showCompleted = true,
  }) async {
    fetchTasksCalls += 1;
    callLog.add('fetchTasks:$taskListId');
    return const [];
  }

  @override
  Future<TaskListModel> createTaskList(
    String title, {
    String? id,
    String? icon,
    String? idempotencyKey,
  }) async {
    callLog.add('createTaskList:start:$title');
    if (createListGate != null) {
      await createListGate!.future;
    }
    if (createListError != null) {
      throw createListError!;
    }
    callLog.add('createTaskList:done:$title');
    return TaskListModel(
      id: id ?? 'remote-list-id',
      title: title,
      icon: icon,
      updated: DateTime.now(),
    );
  }

  @override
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
  }) async {
    callLog.add('createTask:$taskListId:$title');
    if (createTaskError != null) {
      throw createTaskError!;
    }
    return TaskItemModel(
      id: id ?? 'remote-task-id',
      taskListId: taskListId,
      title: title,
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
  }
}

TasksController _buildController({
  required UserSession session,
  required _FakeTasksService tasksService,
}) {
  final db = AppDatabase.forTesting(factory: _NoopDatabaseFactory());
  return TasksController(
    database: db,
    sessionService: _FakeSessionService(session, database: db),
    widgetBridge: _NoopWidgetBridge(),
    alarmService: _NoopAlarmService(),
    tasksService: tasksService,
    silentTasksService: tasksService,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Optimistic task list & task creation', () {
    test('createTaskList updates state immediately and resets showAllLists',
        () async {
      final service = _FakeTasksService()..createListGate = Completer<void>();
      final controller = _buildController(
        session: const UserSession(
          userId: 'user-1',
          email: 'user@example.com',
          displayName: 'User',
          isActive: true,
        ),
        tasksService: service,
      );
      await controller.initialize();
      await controller.selectAllLists();
      expect(controller.isShowingAllLists, isTrue);

      // Even while remote createTaskList is blocked on createListGate,
      // the list is visible and active immediately without setting isSyncing.
      await controller.createTaskList('Work', icon: 'briefcase');
      expect(controller.taskLists.length, 1);
      expect(controller.taskLists.first.title, 'Work');
      expect(controller.activeListId, controller.taskLists.first.id);
      expect(controller.isShowingAllLists, isFalse);
      expect(controller.isSyncing, isFalse);

      service.createListGate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(service.callLog, contains('createTaskList:done:Work'));
      controller.dispose();
    });

    test('addTask does not drop rapid consecutive entries and waits for list create',
        () async {
      final service = _FakeTasksService()..createListGate = Completer<void>();
      final controller = _buildController(
        session: const UserSession(
          userId: 'user-1',
          email: 'user@example.com',
          displayName: 'User',
          isActive: true,
        ),
        tasksService: service,
      );
      await controller.initialize();

      // Create list (remote call gated) and immediately add 3 tasks in rapid succession
      await controller.createTaskList('Inbox');
      final listId = controller.activeListId!;
      await Future.wait([
        controller.addTask(title: 'Task 1'),
        controller.addTask(title: 'Task 2'),
        controller.addTask(title: 'Task 3'),
      ]);

      // All 3 tasks must be present immediately in memory (none silently dropped)
      expect(controller.allTasks.map((t) => t.title).toSet(), {
        'Task 1',
        'Task 2',
        'Task 3',
      });

      // Remote createTask must NOT have fired before createTaskList finished
      expect(
        service.callLog.where((e) => e.startsWith('createTask:')),
        isEmpty,
      );

      // Release list create gate -> all 3 tasks sync in order after list exists
      service.createListGate!.complete();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final listDoneIdx = service.callLog.indexOf('createTaskList:done:Inbox');
      expect(listDoneIdx, greaterThanOrEqualTo(0));
      final taskCalls = service.callLog
          .where((e) => e.startsWith('createTask:$listId:'))
          .toList();
      expect(taskCalls.length, 3);
      for (final call in taskCalls) {
        expect(service.callLog.indexOf(call), greaterThan(listDoneIdx));
      }
      controller.dispose();
    });

    test('local guest mode creates lists and tasks without touching backend',
        () async {
      final service = _FakeTasksService();
      final controller = _buildController(
        session: UserSession.localGuest(),
        tasksService: service,
      );
      await controller.initialize();

      await controller.createTaskList('Personal');
      await controller.addTask(title: 'Buy milk');

      expect(controller.taskLists.map((l) => l.title), ['Personal']);
      expect(controller.allTasks.map((t) => t.title), ['Buy milk']);
      expect(controller.errorMessage, isNull);
      expect(service.callLog, isEmpty);
      controller.dispose();
    });
  });

  group('Incremental realtime tasks.updated handling', () {
    test('applies list and task deltas without triggering refreshAll()',
        () async {
      final service = _FakeTasksService();
      final controller = _buildController(
        session: const UserSession(
          userId: 'user-1',
          email: 'user@example.com',
          displayName: 'User',
          isActive: true,
        ),
        tasksService: service,
      );
      await controller.initialize();
      service.fetchTaskListsCalls = 0;
      service.fetchTasksCalls = 0;

      // 1. list_created delta
      await controller.applyRealtimeTaskEvent({
        'action': 'list_created',
        'taskListId': 'list-rt-1',
        'list': {
          'id': 'list-rt-1',
          'title': 'Realtime List',
          'isArchived': false,
          'updatedAt': 1700000000,
        },
      });
      expect(controller.taskLists.map((l) => l.id), ['list-rt-1']);

      // Make it active so task deltas are reflected in allTasks
      await controller.selectTaskList('list-rt-1');
      service.fetchTaskListsCalls = 0;
      service.fetchTasksCalls = 0;

      // 2. created delta
      await controller.applyRealtimeTaskEvent({
        'action': 'created',
        'taskListId': 'list-rt-1',
        'taskId': 'task-rt-1',
        'task': {
          'id': 'task-rt-1',
          'taskListId': 'list-rt-1',
          'title': 'From CLI',
          'notes': '',
          'priority': 'high',
          'status': 'todo',
          'isCompleted': false,
          'updatedAt': 1700000001,
        },
      });
      expect(controller.allTasks.length, 1);
      expect(controller.allTasks.first.title, 'From CLI');

      // 3. updated delta
      await controller.applyRealtimeTaskEvent({
        'action': 'updated',
        'taskListId': 'list-rt-1',
        'taskId': 'task-rt-1',
        'task': {
          'id': 'task-rt-1',
          'taskListId': 'list-rt-1',
          'title': 'From CLI (edited)',
          'notes': '',
          'priority': 'high',
          'status': 'done',
          'isCompleted': true,
          'updatedAt': 1700000002,
        },
      });
      expect(controller.allTasks.first.title, 'From CLI (edited)');
      expect(controller.allTasks.first.isCompleted, isTrue);

      // 4. deleted delta
      await controller.applyRealtimeTaskEvent({
        'action': 'deleted',
        'taskListId': 'list-rt-1',
        'taskId': 'task-rt-1',
      });
      expect(controller.allTasks, isEmpty);

      // Zero redundant HTTP refreshes triggered!
      expect(service.fetchTaskListsCalls, 0);
      expect(service.fetchTasksCalls, 0);
      controller.dispose();
    });
  });
}
