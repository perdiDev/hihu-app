import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/widget_config.dart';
import '../providers/habits_controller.dart';
import 'app_database.dart';
import 'backend_workspace_client.dart';
import 'backup_service.dart';
import 'focus_sync_service.dart';
import 'google_auth_service.dart';
import 'google_tasks_service.dart';
import 'habits_sync_service.dart';
import 'notes_journals_sync_service.dart';
import 'session_service.dart';
import 'widget_bridge_service.dart';

const String kPeriodicSyncTaskName = 'hihuu_periodic_sync';
const String kAutoBackupTaskName = 'hihuu_daily_auto_backup';
const String kAutoBackupEnabledKey = 'auto_cloud_backup_enabled_v1';
const String _kNativeWorkspaceTasksCursorPrefix =
    'native_workspace_tasks_cursor_v1:';

/// Entry point invoked by `home_widget` when the user taps an interactive
/// widget control (checkbox toggle or refresh button) while the app is in the
/// background or closed.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (uri == null) return;

  final bridge = WidgetBridgeService();
  final config = await bridge.loadConfig();
  final session = await SessionService().loadActiveSession();

  if (session == null) {
    await bridge.clearWidgetOnSignOut(config);
    return;
  }

  // Local-only habit toggle does not require Google OAuth.
  if (uri.host == 'toggle-habit') {
    final habitId = uri.queryParameters['habitId'];
    if (habitId != null && habitId.isNotEmpty) {
      try {
        final habits = HabitsController(widgetBridge: bridge);
        await habits.initializeIfNeeded(userId: session.userId);
        await habits.toggleOrIncrementHabit(habitId, DateTime.now());
        await habits.syncHabitsWidget();
        habits.dispose();
      } catch (e, stackTrace) {
        debugPrint('widgetBackgroundCallback toggle-habit failed: $e\n$stackTrace');
      }
    }
    return;
  }

  final auth = GoogleAuthService()
    ..setSessionHint(userId: session.userId, email: session.email);
  final useBackend = auth.isBackendEnabled;
  if (!useBackend) {
    final authorized = await auth.hasSilentAuthorization(
      const [GoogleAuthService.tasksScope],
    );
    if (!authorized) {
      // Do not wipe the widget to "Sign in required" when silent scope lookup
      // fails in a headless background isolate while a local session still exists.
      return;
    }
  }

  final tasksService = GoogleTasksService(auth);

  try {
    if (uri.host == 'add-task') {
      final title = uri.queryParameters['title']?.trim() ?? '';
      if (title.isNotEmpty) {
        var listId = uri.queryParameters['listId']?.trim() ?? '';
        if (listId.isEmpty) {
          listId = config.selectedTaskListId ?? '';
        }
        if (listId.isEmpty) {
          final lists = await tasksService.fetchTaskLists();
          if (lists.isNotEmpty) {
            listId = lists.first.id;
          }
        }
        if (listId.isNotEmpty) {
          final priorityParam = uri.queryParameters['priority'];
          final priority = priorityParam == null
              ? TaskPriority.none
              : TaskPriority.values.firstWhere(
                  (p) => p.name == priorityParam,
                  orElse: () => TaskPriority.none,
                );
          final dueParam = uri.queryParameters['due'];
          final parsedDue = dueParam == null ? null : DateTime.tryParse(dueParam);
          final due = parsedDue == null
              ? null
              : DateTime(parsedDue.year, parsedDue.month, parsedDue.day);
          await tasksService.createTask(
            taskListId: listId,
            title: title,
            priority: priority,
            due: due,
          );
        }
      }
    } else if (uri.host == 'toggle') {
      final listId = uri.queryParameters['listId'];
      final taskId = uri.queryParameters['taskId'];
      final nextCompleted = uri.queryParameters['completed'] == 'true';
      if (listId != null &&
          listId.isNotEmpty &&
          taskId != null &&
          taskId.isNotEmpty) {
        final existing = nextCompleted
            ? await tasksService.fetchTaskById(
                taskListId: listId,
                taskId: taskId,
              )
            : null;
        final wasAlreadyCompleted = existing?.isCompleted ?? false;
        if (nextCompleted &&
            existing != null &&
            !wasAlreadyCompleted &&
            existing.hasRepeat) {
          await tasksService.advanceRepeatingTask(existing);
        } else {
          await tasksService.toggleTaskCompletion(
            taskListId: listId,
            taskId: taskId,
            completed: nextCompleted,
          );
        }
      }
    }

    await _syncActiveListToWidget(
      tasksService: tasksService,
      bridge: bridge,
      config: config,
      accountId: session.userId,
      accountEmail: session.email,
    );
  } catch (e, stackTrace) {
    // Keep the existing (optimistically updated) widget snapshot intact on
    // transient sync/network failures instead of replacing it with an empty list.
    debugPrint('widgetBackgroundCallback failed: $e\n$stackTrace');
  }
}

/// Entry point invoked periodically by Android WorkManager.
@pragma('vm:entry-point')
void workmanagerCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final bridge = WidgetBridgeService();
    final config = await bridge.loadConfig();
    final session = await SessionService().loadActiveSession();

    if (session == null) {
      await bridge.clearWidgetOnSignOut(config);
      return true;
    }

    if (session.isLocalGuest) {
      return true;
    }

    if (task == kAutoBackupTaskName) {
      final enabled = await isAutoBackupEnabled();
      if (!enabled) return true;
      final auth = GoogleAuthService()
        ..setSessionHint(userId: session.userId, email: session.email);
      if (!auth.isBackendEnabled) return true;
      try {
        Map<String, Object?>? workspace;
        try {
          workspace = await auth.downloadWorkspaceBackup();
        } catch (e) {
          debugPrint('Auto cloud backup workspace export skipped: $e');
        }
        final payloadJson = await BackupService().exportBackupJson(
          session.userId,
          workspace: workspace,
        );
        final parsed = BackupService.parseAndValidateBackupJson(
          session.userId,
          payloadJson,
        );
        await auth.uploadCloudBackup(
          payloadJson: payloadJson,
          version: BackupService.formatVersion,
          notesCount: parsed.notes.length,
          focusSessionsCount: parsed.focusSessions.length,
          habitsCount: parsed.habits.length,
          journalsCount: parsed.journals.length,
        );
        return true;
      } catch (e, stackTrace) {
        debugPrint('Auto cloud backup failed: $e\n$stackTrace');
        return false;
      }
    }

    final auth = GoogleAuthService()
      ..setSessionHint(userId: session.userId, email: session.email);

    // Always sync native Hihuu domains (tasks, calendar, notes, journals,
    // journal templates, habits, habit logs, focus sessions) and flush their
    // offline outbox queues, even when Google Tasks integration is enabled.
    if (auth.isBackendEnabled) {
      final nativeDomainsOk = await _syncNativeDomainsInBackground(
        session.userId,
      );
      try {
        await _syncNativeWorkspaceToWidget(
          bridge: bridge,
          config: config,
          accountId: session.userId,
          accountEmail: session.email,
        );
      } catch (e) {
        debugPrint('Background native workspace sync failed: $e');
        return false;
      }
      return nativeDomainsOk;
    }

    final authorized = await auth.hasSilentAuthorization(
      const [GoogleAuthService.tasksScope],
    );
    if (!authorized) {
      return true;
    }

    try {
      final tasksService = GoogleTasksService(auth);
      await _syncActiveListToWidget(
        tasksService: tasksService,
        bridge: bridge,
        config: config,
        accountId: session.userId,
        accountEmail: session.email,
      );
      return true;
    } catch (_) {
      return false;
    }
  });
}

Future<bool> _syncNativeDomainsInBackground(String userId) async {
  final notesJournals = NotesJournalsSyncService();
  final habits = HabitsSyncService();
  final focus = FocusSyncService();
  var allOk = true;
  await Future.wait([
    notesJournals.pullNotes(userId).catchError((Object e) {
      allOk = false;
      debugPrint('Background notes sync failed: $e');
      return const NotesJournalsPullResult();
    }),
    notesJournals.pullJournals(userId).catchError((Object e) {
      allOk = false;
      debugPrint('Background journals sync failed: $e');
      return const NotesJournalsPullResult();
    }),
    notesJournals.pullJournalTemplates(userId).catchError((Object e) {
      allOk = false;
      debugPrint('Background journal templates sync failed: $e');
      return const NotesJournalsPullResult();
    }),
    habits.pullAll(userId).catchError((Object e) {
      allOk = false;
      debugPrint('Background habits sync failed: $e');
      return const HabitsPullResult();
    }),
    focus.pullAll(userId).catchError((Object e) {
      allOk = false;
      debugPrint('Background focus sync failed: $e');
      return const FocusPullResult();
    }),
  ]);
  return allOk;
}

Future<void> _syncNativeWorkspaceToWidget({
  required WidgetBridgeService bridge,
  required WidgetConfig config,
  required String accountId,
  required String accountEmail,
}) async {
  final workspace = BackendWorkspaceClient();
  if (!workspace.isConfigured) return;

  final db = AppDatabase.instance;
  final now = DateTime.now();

  // Pull native calendars & upcoming events (best-effort alongside tasks).
  try {
    final calendars = await workspace.fetchCalendars();
    await db.replaceCalendars(accountId, calendars, syncedAt: now);
    final timeMin = DateTime(now.year, now.month, now.day).subtract(
      const Duration(days: 7),
    );
    final timeMax = DateTime(now.year, now.month, now.day).add(
      const Duration(days: 30),
    );
    final events = <CalendarEventModel>[];
    for (final cal in calendars) {
      events.addAll(
        await workspace.fetchEvents(
          calendar: cal,
          timeMin: timeMin,
          timeMax: timeMax,
        ),
      );
    }
    await db.replaceEventsInRange(
      accountId,
      timeMin: timeMin,
      timeMax: timeMax,
      events: events,
      syncedAt: now,
    );
  } catch (e) {
    debugPrint('Background native calendar sync failed: $e');
  }

  // Pull native task lists & tasks, using incremental updatedSince cursor when
  // available so repeated background runs do 1 delta request instead of N+1.
  final lists = await workspace.fetchTaskLists();
  await db.replaceTaskLists(accountId, lists, syncedAt: now);

  if (lists.isEmpty) {
    await bridge.pushSnapshot(
      activeList: null,
      tasks: const [],
      config: config,
      isSignedIn: true,
      accountEmail: accountEmail,
    );
    return;
  }

  final prefs = await SharedPreferences.getInstance();
  final cursorKey = '$_kNativeWorkspaceTasksCursorPrefix$accountId';
  final updatedSince = prefs.getInt(cursorKey);
  final nextCursor = (now.toUtc().millisecondsSinceEpoch ~/ 1000) - 2;

  // Protect any tasks that have unsynced local mutations in the outbox so
  // background pulls never overwrite offline user edits.
  final pendingTaskIds = (await db.getPendingMutations(accountId, includeFailed: true))
      .where((m) => !m.taskListId.startsWith('__'))
      .map((m) => m.entityId)
      .toSet();

  final tasksByListId = <String, List<TaskItemModel>>{};
  if (updatedSince == null) {
    for (final list in lists) {
      final listTasks =
          await workspace.fetchTasks(list.id, showCompleted: true);
      if (pendingTaskIds.isEmpty) {
        tasksByListId[list.id] = listTasks;
        await db.replaceTasksForList(
          accountId,
          list.id,
          listTasks,
          syncedAt: now,
        );
      } else {
        for (final task in listTasks) {
          if (!pendingTaskIds.contains(task.id)) {
            await db.upsertTask(accountId, task);
          }
        }
        tasksByListId[list.id] = await db.getTasksForList(accountId, list.id);
      }
    }
  } else {
    final delta = await workspace.fetchTasksDelta(
      includeCompleted: true,
      includeDeleted: true,
      updatedSince: updatedSince,
    );
    for (final task in delta.tasks) {
      if (!pendingTaskIds.contains(task.id)) {
        await db.upsertTask(accountId, task);
      }
    }
    for (final deletedId in delta.deletedIds) {
      if (!pendingTaskIds.contains(deletedId)) {
        await db.deleteTaskById(accountId, deletedId);
      }
    }
    for (final list in lists) {
      tasksByListId[list.id] = await db.getTasksForList(accountId, list.id);
    }
  }
  await prefs.setInt(cursorKey, nextCursor);
  try {
    await SessionService(database: db).markVerified(accountId);
  } catch (_) {
    // Non-fatal session timestamp failure during background sync.
  }

  final TaskListModel activeList = lists.firstWhere(
    (l) => l.id == config.selectedTaskListId,
    orElse: () => lists.first,
  );

  final activeTasks = tasksByListId[activeList.id] ?? const <TaskItemModel>[];

  TaskListModel focusList = activeList;
  if (config.focusTaskListId != null) {
    final matches = lists.where((l) => l.id == config.focusTaskListId);
    if (matches.isNotEmpty) focusList = matches.first;
  }
  final focusQueue = WidgetBridgeService.resolveFocusQueue(
    tasksByListId[focusList.id] ?? const <TaskItemModel>[],
    preferredTaskId: config.focusTaskId,
  );
  final focusTask = focusQueue.isNotEmpty ? focusQueue.first : null;

  final qCategoryId = config.quietFocusCategoryId;
  String qCategoryTitle = 'All Categories';
  final qRaw = <({TaskItemModel task, String categoryTitle})>[];
  for (final list in lists) {
    if (qCategoryId != null &&
        qCategoryId.isNotEmpty &&
        list.id != qCategoryId) {
      continue;
    }
    if (qCategoryId == list.id) qCategoryTitle = list.title;
    for (final t in tasksByListId[list.id] ?? const <TaskItemModel>[]) {
      if (!t.isCompleted) {
        qRaw.add((task: t, categoryTitle: list.title));
      }
    }
  }
  final qQueue = WidgetBridgeService.resolveQuietFocusQueue(
    qRaw,
    categoryId: qCategoryId,
  );

  await bridge.pushSnapshot(
    activeList: activeList,
    tasks: activeTasks,
    config: config,
    isSignedIn: true,
    focusList: focusList,
    focusTask: focusTask,
    focusQueue: focusQueue,
    quietFocusTasks: qQueue,
    quietFocusCategoryTitle: qCategoryTitle,
    accountEmail: accountEmail,
  );
}

Future<void> _syncActiveListToWidget({
  required GoogleTasksService tasksService,
  required WidgetBridgeService bridge,
  required WidgetConfig config,
  required String accountId,
  required String accountEmail,
}) async {
  final db = AppDatabase.instance;
  final now = DateTime.now();
  final lists = await tasksService.fetchTaskLists();
  try {
    await db.replaceTaskLists(accountId, lists, syncedAt: now);
  } catch (_) {
    // Non-fatal cache write failure during background sync.
  }

  if (lists.isEmpty) {
    await bridge.pushSnapshot(
      activeList: null,
      tasks: const [],
      config: config,
      isSignedIn: true,
      accountEmail: accountEmail,
    );
    return;
  }

  final TaskListModel activeList = lists.firstWhere(
    (l) => l.id == config.selectedTaskListId,
    orElse: () => lists.first,
  );

  final tasks = await tasksService.fetchTasks(
    activeList.id,
    showCompleted: true,
  );
  try {
    await db.replaceTasksForList(accountId, activeList.id, tasks, syncedAt: now);
    await SessionService(database: db).markVerified(accountId);
  } catch (_) {
    // Non-fatal cache write failure during background sync.
  }

  // Resolve the Focus Pin queue (may live in a different list than activeList).
  // Automatically falls back to activeList and advances to the next pending task
  // when the explicitly pinned task is completed or removed.
  TaskListModel focusList = activeList;
  final focusListId = config.focusTaskListId;
  if (focusListId != null) {
    final matchingLists = lists.where((l) => l.id == focusListId);
    if (matchingLists.isNotEmpty) {
      focusList = matchingLists.first;
    }
  }
  final focusSourceTasks = focusList.id == activeList.id
      ? tasks
      : await tasksService.fetchTasks(focusList.id, showCompleted: true);
  final focusQueue = WidgetBridgeService.resolveFocusQueue(
    focusSourceTasks,
    preferredTaskId: config.focusTaskId,
  );
  final focusTask = focusQueue.isNotEmpty ? focusQueue.first : null;

  // Resolve Quiet Focus queue across all categories or the selected category.
  final qCategoryId = config.quietFocusCategoryId;
  String qCategoryTitle = 'All Categories';
  final List<({TaskItemModel task, String categoryTitle})> qRaw = [];
  if (qCategoryId != null && qCategoryId.isNotEmpty) {
    final matching = lists.where((l) => l.id == qCategoryId);
    if (matching.isNotEmpty) {
      final list = matching.first;
      qCategoryTitle = list.title;
      final listTasks = list.id == activeList.id
          ? tasks
          : (list.id == focusList.id
              ? focusSourceTasks
              : await tasksService.fetchTasks(list.id, showCompleted: false));
      for (final t in listTasks) {
        qRaw.add((task: t, categoryTitle: list.title));
      }
    }
  } else {
    for (final list in lists) {
      final listTasks = list.id == activeList.id
          ? tasks
          : (list.id == focusList.id
              ? focusSourceTasks
              : await tasksService.fetchTasks(list.id, showCompleted: false));
      for (final t in listTasks) {
        qRaw.add((task: t, categoryTitle: list.title));
      }
    }
  }
  final qQueue = WidgetBridgeService.resolveQuietFocusQueue(
    qRaw,
    categoryId: qCategoryId,
  );

  await bridge.pushSnapshot(
    activeList: activeList,
    tasks: tasks,
    config: config,
    isSignedIn: true,
    focusList: focusList,
    focusTask: focusTask,
    focusQueue: focusQueue,
    quietFocusTasks: qQueue,
    quietFocusCategoryTitle: qCategoryTitle,
    accountEmail: accountEmail,
  );
}

Future<void> schedulePeriodicWidgetSync(int intervalMinutes) async {
  final safeMinutes = intervalMinutes < 15 ? 15 : intervalMinutes;
  await Workmanager().registerPeriodicTask(
    kPeriodicSyncTaskName,
    kPeriodicSyncTaskName,
    frequency: Duration(minutes: safeMinutes),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

Future<bool> isAutoBackupEnabled() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(kAutoBackupEnabledKey) ?? false;
}

Future<void> setAutoBackupEnabled(bool enabled) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(kAutoBackupEnabledKey, enabled);
  if (enabled) {
    await Workmanager().registerPeriodicTask(
      kAutoBackupTaskName,
      kAutoBackupTaskName,
      frequency: const Duration(hours: 24),
      constraints: Constraints(networkType: NetworkType.connected),
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
    );
  } else {
    await Workmanager().cancelByUniqueName(kAutoBackupTaskName);
  }
}

Future<void> registerWidgetBackgroundHandlers() async {
  await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
}
