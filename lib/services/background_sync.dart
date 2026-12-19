import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:workmanager/workmanager.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/widget_config.dart';
import 'google_auth_service.dart';
import 'google_tasks_service.dart';
import 'widget_bridge_service.dart';

const String kPeriodicSyncTaskName = 'gtask_widget_periodic_sync';

/// Entry point invoked by `home_widget` when the user taps an interactive
/// widget control (checkbox toggle or refresh button) while the app is in the
/// background or closed.
@pragma('vm:entry-point')
Future<void> widgetBackgroundCallback(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (uri == null) return;

  final bridge = WidgetBridgeService();
  final config = await bridge.loadConfig();
  final auth = GoogleAuthService();
  final account = await auth.signInSilently();

  if (account == null) {
    await bridge.clearWidgetOnSignOut(config);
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
      accountEmail: account.email,
    );
  } catch (e) {
    await bridge.pushSnapshot(
      activeList: null,
      tasks: const [],
      config: config,
      isSignedIn: true,
      accountEmail: account.email,
      errorMessage: 'Sync failed: $e',
    );
  }
}

/// Entry point invoked periodically by Android WorkManager.
@pragma('vm:entry-point')
void workmanagerCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    WidgetsFlutterBinding.ensureInitialized();
    final bridge = WidgetBridgeService();
    final config = await bridge.loadConfig();
    final auth = GoogleAuthService();
    final account = await auth.signInSilently();

    if (account == null) {
      await bridge.clearWidgetOnSignOut(config);
      return true;
    }

    try {
      final tasksService = GoogleTasksService(auth);
      await _syncActiveListToWidget(
        tasksService: tasksService,
        bridge: bridge,
        config: config,
        accountEmail: account.email,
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
  required String accountEmail,
}) async {
  final lists = await tasksService.fetchTaskLists();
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

Future<void> registerWidgetBackgroundHandlers() async {
  await HomeWidget.registerInteractivityCallback(widgetBackgroundCallback);
}
