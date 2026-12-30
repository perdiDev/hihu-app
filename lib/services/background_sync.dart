import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/widget_config.dart';
import '../providers/habits_controller.dart';
import 'app_database.dart';
import 'backup_service.dart';
import 'google_auth_service.dart';
import 'google_tasks_service.dart';
import 'session_service.dart';
import 'widget_bridge_service.dart';

const String kPeriodicSyncTaskName = 'hihuu_periodic_sync';
const String kAutoBackupTaskName = 'hihuu_daily_auto_backup';
const String kAutoBackupEnabledKey = 'auto_cloud_backup_enabled_v1';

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
  final authorized = await auth.hasSilentAuthorization(
    const [GoogleAuthService.tasksScope],
  );
  if (!authorized) {
    // Do not wipe the widget to "Sign in required" when silent scope lookup
    // fails in a headless background isolate while a local session still exists.
    return;
  }

  final tasksService = GoogleTasksService(auth);

  try {
    if (uri.host == 'toggle') {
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
        final payloadJson = await BackupService().exportBackupJson(
          session.userId,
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
    final authorized = await auth.hasSilentAuthorization(
      const [GoogleAuthService.tasksScope],
    );
    if (!authorized) {
      // User has not enabled Google Tasks integration (incremental auth) or
      // silent auth is unavailable in this background isolate. Return true so
      // WorkManager does not retry endlessly.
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
