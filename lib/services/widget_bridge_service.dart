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

  /// Writes the current task snapshot + customization settings to native
  /// `SharedPreferences` and asks Android to redraw every widget instance.
  Future<void> pushSnapshot({
    required TaskListModel? activeList,
    required List<TaskItemModel> tasks,
    required WidgetConfig config,
    required bool isSignedIn,
    String? accountEmail,
    String? errorMessage,
  }) async {
    final filteredTasks = config.showCompleted
        ? tasks
        : tasks.where((t) => !t.isCompleted).toList();

    final limited = filteredTasks.take(config.maxTasks).toList();

    final payload = {
      'isSignedIn': isSignedIn,
      'accountEmail': accountEmail,
      'listId': activeList?.id ?? '',
      'listTitle': activeList?.title ?? 'Google Tasks',
      'pendingCount': tasks.where((t) => !t.isCompleted).length,
      'completedCount': tasks.where((t) => t.isCompleted).length,
      'lastSyncedAt': DateTime.now().toIso8601String(),
      'errorMessage': errorMessage,
      'config': config.toJson(),
      'tasks': limited.map((t) => t.toWidgetJson()).toList(),
    };

    await HomeWidget.saveWidgetData<String>(payloadKey, jsonEncode(payload));
    await HomeWidget.updateWidget(
      name: androidProviderName,
      androidName: androidProviderName,
    );
  }

  Future<void> clearWidgetOnSignOut(WidgetConfig config) async {
    await pushSnapshot(
      activeList: null,
      tasks: const [],
      config: config,
      isSignedIn: false,
    );
  }

  Future<bool?> requestPinWidget() async {
    final supported = await HomeWidget.isRequestPinWidgetSupported();
    if (supported != true) return false;
    await HomeWidget.requestPinWidget(
      name: androidProviderName,
      androidName: androidProviderName,
    );
    return true;
  }
}
