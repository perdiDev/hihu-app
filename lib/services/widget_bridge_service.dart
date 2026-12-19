import 'dart:convert';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/widget_config.dart';

class WidgetBridgeService {
  static const String androidProviderName = 'GTaskWidgetProvider';
  static const String payloadKey = 'gtask_widget_payload';
  static const String configPrefsKey = 'gtask_widget_config';

  Future<WidgetConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(configPrefsKey);
    if (raw == null || raw.isEmpty) {
      return const WidgetConfig();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return WidgetConfig.fromJson(map);
    } catch (_) {
      return const WidgetConfig();
    }
  }

  Future<void> saveConfig(WidgetConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(configPrefsKey, jsonEncode(config.toJson()));
  }

  /// Flattens pending tasks in display order for the Focus Pin queue.
  ///
  /// Priority order:
  /// 1. Starred tasks currently inside their reminder lead-time window (earliest
  ///    deadline first) so critical tasks like work clock-out always surface.
  /// 2. [preferredTaskId] if still pending.
  /// 3. Remaining pending tasks in display order.
  static List<TaskItemModel> resolveFocusQueue(
    List<TaskItemModel> sourceTasks, {
    String? preferredTaskId,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final pending = <TaskItemModel>[];
    for (final task in sourceTasks) {
      if (!task.isCompleted) {
        pending.add(task);
      }
      for (final sub in task.subtasks) {
        if (!sub.isCompleted) {
          pending.add(sub);
        }
      }
    }

    if (preferredTaskId != null && preferredTaskId.isNotEmpty) {
      final preferredIndex =
          pending.indexWhere((task) => task.id == preferredTaskId);
      if (preferredIndex > 0) {
        final preferred = pending.removeAt(preferredIndex);
        pending.insert(0, preferred);
      }
    }

    // Promote starred tasks that are currently inside their reminder window.
    final activeStarred = pending
        .where((task) => task.isInsideReminderWindow(clock))
        .toList()
      ..sort((a, b) {
        final aTarget = a.dueDateTime;
        final bTarget = b.dueDateTime;
        if (aTarget != null && bTarget != null) {
          return aTarget.compareTo(bTarget);
        }
        return 0;
      });
    if (activeStarred.isNotEmpty) {
      final promotedIds = activeStarred.map((t) => t.id).toSet();
      final rest = pending.where((t) => !promotedIds.contains(t.id)).toList();
      return [...activeStarred, ...rest];
    }

    return pending;
  }

  /// Writes the current task snapshot + customization settings to native
  /// `SharedPreferences` and asks Android to redraw every widget type.
  Future<void> pushSnapshot({
    required TaskListModel? activeList,
    required List<TaskItemModel> tasks,
    required WidgetConfig config,
    required bool isSignedIn,
    TaskListModel? focusList,
    TaskItemModel? focusTask,
    List<TaskItemModel> focusQueue = const [],
    String? accountEmail,
    String? errorMessage,
  }) async {
    final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
    final completedTasks = tasks.where((t) => t.isCompleted).toList();

    final dueTasks = pendingTasks
        .where((t) => t.isOverdue || t.isDueToday)
        .toList()
      ..sort((a, b) {
        if (a.isOverdue != b.isOverdue) {
          return a.isOverdue ? -1 : 1;
        }
        if (a.due != null && b.due != null) {
          final byDate = a.due!.compareTo(b.due!);
          if (byDate != 0) return byDate;
        }
        return a.priority.sortWeight.compareTo(b.priority.sortWeight);
      });

    final overdueCount = pendingTasks.where((t) => t.isOverdue).length;
    final dueTodayCount =
        pendingTasks.where((t) => t.isDueToday && !t.isOverdue).length;

    final filteredTasks = config.showCompleted ? tasks : pendingTasks;
    final limited = filteredTasks.take(config.maxTasks).toList();

    final payload = {
      'isSignedIn': isSignedIn,
      'accountEmail': accountEmail,
      'listId': activeList?.id ?? '',
      'listTitle': activeList?.title ?? 'Google Tasks',
      'pendingCount': pendingTasks.length,
      'completedCount': completedTasks.length,
      'overdueCount': overdueCount,
      'dueTodayCount': dueTodayCount,
      'totalCount': tasks.length,
      'lastSyncedAt': DateTime.now().toIso8601String(),
      'errorMessage': errorMessage,
      'config': config.toJson(),
      'tasks': limited.map((t) => t.toWidgetJson()).toList(),
      'dueTasks': dueTasks.map((t) => t.toWidgetJson()).toList(),
      'focusListId': focusList?.id,
      'focusListTitle': focusList?.title,
      'focusTask': focusTask?.toWidgetJson(),
      'focusQueue': focusQueue.map((t) => t.toWidgetJson()).toList(),
    };

    await HomeWidget.saveWidgetData<String>(payloadKey, jsonEncode(payload));
    for (final kind in WidgetKind.values) {
      await HomeWidget.updateWidget(
        name: kind.androidProviderName,
        androidName: kind.androidProviderName,
      );
    }
  }

  Future<void> clearWidgetOnSignOut(WidgetConfig config) async {
    await pushSnapshot(
      activeList: null,
      tasks: const [],
      config: config,
      isSignedIn: false,
    );
  }

  Future<bool?> requestPinWidget({
    WidgetKind kind = WidgetKind.taskList,
  }) async {
    final supported = await HomeWidget.isRequestPinWidgetSupported();
    if (supported != true) return false;
    await HomeWidget.requestPinWidget(
      name: kind.androidProviderName,
      androidName: kind.androidProviderName,
    );
    return true;
  }
}
