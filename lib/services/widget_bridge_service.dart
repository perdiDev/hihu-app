import 'dart:convert';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/focus_session_model.dart';
import '../models/habit_model.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/widget_config.dart';

class WidgetBridgeService {
  static const String androidProviderName = 'GTaskWidgetProvider';
  static const String payloadKey = 'hihuu_payload';
  static const String notesPayloadKey = 'hihuu_notes_widget_payload';
  static const String habitsPayloadKey = 'hihuu_habits_widget_payload';
  static const String focusTimerPayloadKey = 'hihuu_focus_timer_widget_payload';
  static const String themePresetKey = 'hihuu_theme_preset';
  static const String defaultMascotEnabledKey = 'hihuu_default_mascot_enabled';
  static const String configPrefsKey = 'hihuu_config';

  /// Saves the active app theme preset (e.g. `dino`, `neko`, `mochi`, `bloom`,
  /// `petal`) and optional default Dino mascot toggle so native Android widgets
  /// render the matching themed mascot immediately.
  static Future<void> syncThemePreset(
    String presetId, {
    bool? showDefaultMascot,
  }) async {
    try {
      await HomeWidget.saveWidgetData<String>(themePresetKey, presetId);
      if (showDefaultMascot != null) {
        await HomeWidget.saveWidgetData<bool>(
          defaultMascotEnabledKey,
          showDefaultMascot,
        );
      }
      for (final kind in WidgetKind.values) {
        await HomeWidget.updateWidget(
          name: kind.androidProviderName,
          androidName: kind.androidProviderName,
        );
      }
    } catch (_) {
      // Ignore widget bridge errors in headless/test environments.
    }
  }

  static String configPrefsKeyForWidget(int appWidgetId) =>
      '${configPrefsKey}_widget_$appWidgetId';

  static const String configuredWidgetIdsKey = 'hihuu_configured_widget_ids';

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

  /// Loads an independent configuration for a specific Android [appWidgetId],
  /// falling back to the global default config if none is saved yet.
  Future<WidgetConfig> loadConfigForWidget(int appWidgetId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(configPrefsKeyForWidget(appWidgetId));
    if (raw == null || raw.isEmpty) {
      return loadConfig();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return WidgetConfig.fromJson(map);
    } catch (_) {
      return loadConfig();
    }
  }

  /// Saves an independent configuration for a specific Android [appWidgetId]
  /// and mirrors it into `HomeWidget` storage for native providers.
  Future<void> saveConfigForWidget(
    int appWidgetId,
    WidgetConfig config,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final key = configPrefsKeyForWidget(appWidgetId);
    final encoded = jsonEncode(config.toJson());
    await prefs.setString(key, encoded);

    final ids = (prefs.getStringList(configuredWidgetIdsKey) ?? const [])
        .toSet()
      ..add(appWidgetId.toString());
    await prefs.setStringList(configuredWidgetIdsKey, ids.toList());

    try {
      await HomeWidget.saveWidgetData<String>(key, encoded);
    } catch (_) {
      // Ignore in headless/test environments.
    }
  }

  /// Removes the saved configuration for a deleted Android [appWidgetId].
  Future<void> deleteConfigForWidget(int appWidgetId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = configPrefsKeyForWidget(appWidgetId);
    await prefs.remove(key);

    final ids = (prefs.getStringList(configuredWidgetIdsKey) ?? const [])
        .where((id) => id != appWidgetId.toString())
        .toList();
    await prefs.setStringList(configuredWidgetIdsKey, ids);

    try {
      await HomeWidget.saveWidgetData<String?>(key, null);
    } catch (_) {
      // Ignore in headless/test environments.
    }
  }

  /// Lists all `appWidgetId`s that currently have an independent config saved.
  Future<List<int>> listConfiguredWidgetIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(configuredWidgetIdsKey) ?? const [];
    return raw.map(int.tryParse).whereType<int>().toList(growable: false);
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
      if (task.isPendingForToday(clock)) {
        pending.add(task);
      }
      for (final sub in task.subtasks) {
        if (sub.isPendingForToday(clock)) {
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

  /// Flattens and sorts incomplete tasks for the Quiet Focus widget.
  ///
  /// Ordering:
  /// 1. Tasks with a due date/time, ordered by absolute distance to [now]
  ///    so either the most recent overdue task or the nearest upcoming task
  ///    always appears first. Ties prefer overdue, then higher priority.
  /// 2. Undated tasks after dated ones, sorted by priority.
  static List<({TaskItemModel task, String categoryTitle})>
      resolveQuietFocusQueue(
    List<({TaskItemModel task, String categoryTitle})> source, {
    String? categoryId,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final filterId = categoryId?.trim();
    final hasFilter = filterId != null && filterId.isNotEmpty;

    final pending = <({TaskItemModel task, String categoryTitle})>[];
    for (final entry in source) {
      if (hasFilter && entry.task.taskListId != filterId) continue;
      if (entry.task.isPendingForToday(clock)) {
        pending.add(entry);
      }
      for (final sub in entry.task.subtasks) {
        if (sub.isPendingForToday(clock)) {
          pending.add((task: sub, categoryTitle: entry.categoryTitle));
        }
      }
    }

    pending.sort((a, b) {
      final aTarget = a.task.dueDateTime;
      final bTarget = b.task.dueDateTime;
      if (aTarget != null && bTarget != null) {
        final aDelta = aTarget.difference(clock).inMilliseconds;
        final bDelta = bTarget.difference(clock).inMilliseconds;
        final byAbs = aDelta.abs().compareTo(bDelta.abs());
        if (byAbs != 0) return byAbs;
        final aOverdue = aDelta < 0;
        final bOverdue = bDelta < 0;
        if (aOverdue != bOverdue) return aOverdue ? -1 : 1;
        return a.task.priority.sortWeight.compareTo(b.task.priority.sortWeight);
      }
      if (aTarget != null) return -1;
      if (bTarget != null) return 1;
      return a.task.priority.sortWeight.compareTo(b.task.priority.sortWeight);
    });

    return pending;
  }

  /// Determines whether Quiet Focus should display a countdown instead of a
  /// static clock/date label for [dueTarget] at [now].
  static bool shouldShowQuietCountdown({
    required DateTime? dueTarget,
    required QuietCountdownTrigger trigger,
    required int customMinutes,
    DateTime? now,
  }) {
    if (dueTarget == null) return false;
    final clock = now ?? DateTime.now();
    switch (trigger) {
      case QuietCountdownTrigger.never:
        return false;
      case QuietCountdownTrigger.always:
        return true;
      case QuietCountdownTrigger.sameDay:
        final isSameCalendarDay = dueTarget.year == clock.year &&
            dueTarget.month == clock.month &&
            dueTarget.day == clock.day;
        return isSameCalendarDay || dueTarget.isBefore(clock);
      case QuietCountdownTrigger.within15m:
      case QuietCountdownTrigger.within30m:
      case QuietCountdownTrigger.within1h:
      case QuietCountdownTrigger.within3h:
      case QuietCountdownTrigger.within6h:
        final minutes = trigger.fixedMinutes ?? 60;
        return !dueTarget.difference(clock).isNegative
            ? dueTarget.difference(clock) <= Duration(minutes: minutes)
            : true;
      case QuietCountdownTrigger.custom:
        final minutes = customMinutes.clamp(1, 10080);
        return !dueTarget.difference(clock).isNegative
            ? dueTarget.difference(clock) <= Duration(minutes: minutes)
            : true;
    }
  }

  /// Formats a calm relative countdown label such as `in 42m`, `in 1h 15m`,
  /// `Now`, or `5m ago`.
  static String formatQuietCalmCountdown(
    DateTime dueTarget, {
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final diff = dueTarget.difference(clock);
    final absSeconds = diff.inSeconds.abs();

    if (absSeconds < 60) {
      return 'Now';
    }

    final totalMinutes = (diff.isNegative
            ? absSeconds ~/ 60
            : (absSeconds + 59) ~/ 60)
        .clamp(1, 999999);
    final days = totalMinutes ~/ (60 * 24);
    final hours = (totalMinutes % (60 * 24)) ~/ 60;
    final minutes = totalMinutes % 60;

    String span;
    if (days > 0) {
      span = hours > 0 ? '${days}d ${hours}h' : '${days}d';
    } else if (hours > 0) {
      span = minutes > 0 ? '${hours}h ${minutes}m' : '${hours}h';
    } else {
      span = '${minutes}m';
    }

    return diff.isNegative ? '$span ago' : 'in $span';
  }

  /// Formats a live `HH:mm:ss` / `MM:SS` countdown for the in-app preview.
  static String formatQuietLiveTimer(
    DateTime dueTarget, {
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final diff = dueTarget.difference(clock);
    final absSeconds = diff.inSeconds.abs();
    if (absSeconds < 1) return '00:00:00';
    final hours = absSeconds ~/ 3600;
    final minutes = (absSeconds % 3600) ~/ 60;
    final seconds = absSeconds % 60;
    final hh = hours.toString().padLeft(2, '0');
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    final prefix = diff.isNegative ? '+' : '';
    return '$prefix$hh:$mm:$ss';
  }

  /// Formats a quiet static time/date label when not yet inside the countdown
  /// window (or when trigger is set to "Never").
  static String formatQuietStaticTime(
    TaskItemModel task, {
    DateTime? now,
  }) {
    final due = task.due;
    if (due == null) return 'Anytime';
    final clock = now ?? DateTime.now();
    final today = DateTime(clock.year, clock.month, clock.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final dayDiff = dueDay.difference(today).inDays;

    if (task.hasDueTime) {
      if (dayDiff == 0) return task.dueTime!;
      if (dayDiff == 1) return 'Tomorrow · ${task.dueTime!}';
      if (dayDiff == -1) return 'Yesterday · ${task.dueTime!}';
      return '${_quietShortDate(due, clock.year)} · ${task.dueTime!}';
    }

    if (dayDiff == 0) return 'Today';
    if (dayDiff == 1) return 'Tomorrow';
    if (dayDiff == -1) return 'Yesterday';
    return _quietShortDate(due, clock.year);
  }

  static String _quietShortDate(DateTime date, int currentYear) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final label = months[date.month - 1];
    return date.year == currentYear
        ? '${date.day} $label'
        : '${date.day} $label ${date.year}';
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
    List<({TaskItemModel task, String categoryTitle})> quietFocusTasks =
        const [],
    String? quietFocusCategoryTitle,
    String? accountEmail,
    String? errorMessage,
    String? themePreset,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final resolvedThemePreset =
        themePreset ?? prefs.getString('app_theme_preset') ?? 'minimal';
    final pendingTasks = tasks.where((t) => t.isPendingForToday()).toList();
    final completedTasks = tasks
        .where((t) => t.isCompleted || t.isRecurringCompletedToday())
        .toList();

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

    final filteredTasks = config.showCompleted
        ? [...pendingTasks, ...completedTasks]
        : pendingTasks;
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
      'config': {
        ...config.toJson(),
        'themePreset': resolvedThemePreset,
      },
      'themePreset': resolvedThemePreset,
      'tasks': limited.map((t) {
        final json = t.toWidgetJson();
        if (t.isRecurringCompletedToday()) {
          json['isCompleted'] = true;
        }
        return json;
      }).toList(),
      'dueTasks': dueTasks.map((t) => t.toWidgetJson()).toList(),
      'focusListId': focusList?.id,
      'focusListTitle': focusList?.title,
      'focusTask': focusTask?.toWidgetJson(),
      'focusQueue': focusQueue.map((t) => t.toWidgetJson()).toList(),
      'quietFocusCategoryTitle': quietFocusCategoryTitle,
      'quietFocusTasks': quietFocusTasks
          .take(20)
          .map(
            (entry) => {
              ...entry.task.toWidgetJson(),
              'categoryTitle': entry.categoryTitle,
            },
          )
          .toList(),
    };

    await HomeWidget.saveWidgetData<String>(themePresetKey, resolvedThemePreset);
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
    await pushNotesSnapshot(notes: const [], isSignedIn: false);
    await pushHabitsSnapshot(
      items: const [],
      completedToday: 0,
      totalToday: 0,
      topStreak: 0,
      last7DaysAllDone: List<bool>.filled(7, false),
      isSignedIn: false,
    );
    await pushFocusTimerSnapshot(
      mode: FocusTimerMode.focus,
      remainingSeconds: FocusTimerMode.focus.defaultMinutes * 60,
      totalSeconds: FocusTimerMode.focus.defaultMinutes * 60,
      isRunning: false,
      targetEndAtMillis: null,
      activeTaskTitle: null,
      todayFocusMinutes: 0,
      todaySessions: 0,
      streakDays: 0,
      isSignedIn: false,
    );
  }

  /// Builds the serializable Notes widget payload.
  ///
  /// When [isLocked] is `true`, note titles, previews, tags, and IDs are
  /// omitted so private notes never leak onto the home screen.
  static Map<String, Object?> buildNotesPayload({
    required List<NoteModel> notes,
    bool isSignedIn = true,
    bool isLocked = false,
    DateTime? now,
  }) {
    if (!isSignedIn || isLocked) {
      return {
        'isSignedIn': isSignedIn,
        'isLocked': isLocked,
        'totalCount': 0,
        'notes': const <Map<String, Object?>>[],
      };
    }

    final active = notes
        .where((n) => !n.isTrashed && !n.isArchived)
        .toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    final referenceNow = now ?? DateTime.now();
    final items = active.take(6).map((note) {
      final preview = note.previewText.trim().isNotEmpty
          ? note.previewText.replaceAll('\n', ' ').trim()
          : note.checklist.isNotEmpty
              ? note.checklist
                  .take(2)
                  .map((i) => i.text.trim())
                  .where((t) => t.isNotEmpty)
                  .join(' · ')
              : note.tags.isNotEmpty
                  ? note.tags.map((t) => '#$t').join(' ')
                  : '';

      return <String, Object?>{
        'id': note.id,
        'title': note.displayTitle,
        'preview': preview,
        'isPinned': note.isPinned,
        'checklistDone': note.checklistCompletedCount,
        'checklistTotal': note.checklistTotalCount,
        'updatedLabel': _formatCompactTimestamp(note.updatedAt, referenceNow),
      };
    }).toList();

    return {
      'isSignedIn': true,
      'isLocked': false,
      'totalCount': active.length,
      'notes': items,
    };
  }

  /// Pushes the latest non-archived, non-trashed notes snapshot (pinned first,
  /// then most recently edited) to the Android Notes home-screen widget.
  Future<void> pushNotesSnapshot({
    required List<NoteModel> notes,
    bool isSignedIn = true,
    bool isLocked = false,
  }) async {
    final payload = buildNotesPayload(
      notes: notes,
      isSignedIn: isSignedIn,
      isLocked: isLocked,
    );

    try {
      await HomeWidget.saveWidgetData<String>(
        notesPayloadKey,
        jsonEncode(payload),
      );
      await HomeWidget.updateWidget(
        name: WidgetKind.notes.androidProviderName,
        androidName: WidgetKind.notes.androidProviderName,
      );
    } catch (_) {
      // Ignore widget bridge errors in headless/test environments.
    }
  }

  /// Builds the serializable Habits widget payload.
  static Map<String, Object?> buildHabitsPayload({
    required List<
            ({
              HabitModel habit,
              int completedCount,
              bool isCompleted,
              int streak,
            })>
        items,
    required int completedToday,
    required int totalToday,
    required int topStreak,
    required List<bool> last7DaysAllDone,
    bool isSignedIn = true,
    String? dateKey,
  }) {
    if (!isSignedIn) {
      return {
        'isSignedIn': false,
        'dateKey': dateKey ?? '',
        'completedToday': 0,
        'totalToday': 0,
        'topStreak': 0,
        'last7Days': List<bool>.filled(7, false),
        'habits': const <Map<String, Object?>>[],
      };
    }

    final normalized7 = last7DaysAllDone.length == 7
        ? last7DaysAllDone
        : List<bool>.generate(
            7,
            (i) => i < last7DaysAllDone.length ? last7DaysAllDone[i] : false,
          );

    return {
      'isSignedIn': true,
      'dateKey': dateKey ?? '',
      'completedToday': completedToday,
      'totalToday': totalToday,
      'topStreak': topStreak,
      'last7Days': normalized7,
      'habits': items.take(8).map((entry) {
        return <String, Object?>{
          'id': entry.habit.id,
          'title': entry.habit.title,
          'colorHex': entry.habit.colorHex,
          'completedCount': entry.completedCount,
          'targetCount': entry.habit.safeTargetCount,
          'isCompleted': entry.isCompleted,
          'streak': entry.streak,
        };
      }).toList(),
    };
  }

  /// Pushes today's habits & streak snapshot to the Android Habits, Habit
  /// Streak, and Daily Brief widgets.
  Future<void> pushHabitsSnapshot({
    required List<
            ({
              HabitModel habit,
              int completedCount,
              bool isCompleted,
              int streak,
            })>
        items,
    required int completedToday,
    required int totalToday,
    required int topStreak,
    required List<bool> last7DaysAllDone,
    bool isSignedIn = true,
    String? dateKey,
  }) async {
    final payload = buildHabitsPayload(
      items: items,
      completedToday: completedToday,
      totalToday: totalToday,
      topStreak: topStreak,
      last7DaysAllDone: last7DaysAllDone,
      isSignedIn: isSignedIn,
      dateKey: dateKey,
    );

    try {
      await HomeWidget.saveWidgetData<String>(
        habitsPayloadKey,
        jsonEncode(payload),
      );
      for (final kind in const [
        WidgetKind.habits,
        WidgetKind.habitStreak,
        WidgetKind.dailyBrief,
      ]) {
        await HomeWidget.updateWidget(
          name: kind.androidProviderName,
          androidName: kind.androidProviderName,
        );
      }
    } catch (_) {
      // Ignore widget bridge errors in headless/test environments.
    }
  }

  /// Builds the serializable Focus Timer (Pomodoro) widget payload.
  static Map<String, Object?> buildFocusTimerPayload({
    required FocusTimerMode mode,
    required int remainingSeconds,
    required int totalSeconds,
    required bool isRunning,
    required int? targetEndAtMillis,
    required String? activeTaskTitle,
    required int todayFocusMinutes,
    required int todaySessions,
    required int streakDays,
    bool isSignedIn = true,
  }) {
    return {
      'isSignedIn': isSignedIn,
      'mode': mode.name,
      'modeLabel': mode.label,
      'remainingSeconds': remainingSeconds.clamp(0, 86400),
      'totalSeconds': totalSeconds.clamp(1, 86400),
      'isRunning': isRunning,
      'targetEndAtMillis': targetEndAtMillis,
      'activeTaskTitle': activeTaskTitle,
      'todayFocusMinutes': todayFocusMinutes.clamp(0, 10000),
      'todaySessions': todaySessions.clamp(0, 1000),
      'streakDays': streakDays.clamp(0, 10000),
      'updatedAtMillis': DateTime.now().millisecondsSinceEpoch,
    };
  }

  /// Pushes the latest Pomodoro Focus Timer state & today's stats to Android
  /// Focus Timer and Daily Brief widgets.
  Future<void> pushFocusTimerSnapshot({
    required FocusTimerMode mode,
    required int remainingSeconds,
    required int totalSeconds,
    required bool isRunning,
    required int? targetEndAtMillis,
    required String? activeTaskTitle,
    required int todayFocusMinutes,
    required int todaySessions,
    required int streakDays,
    bool isSignedIn = true,
  }) async {
    final payload = buildFocusTimerPayload(
      mode: mode,
      remainingSeconds: remainingSeconds,
      totalSeconds: totalSeconds,
      isRunning: isRunning,
      targetEndAtMillis: targetEndAtMillis,
      activeTaskTitle: activeTaskTitle,
      todayFocusMinutes: todayFocusMinutes,
      todaySessions: todaySessions,
      streakDays: streakDays,
      isSignedIn: isSignedIn,
    );

    try {
      await HomeWidget.saveWidgetData<String>(
        focusTimerPayloadKey,
        jsonEncode(payload),
      );
      for (final kind in const [
        WidgetKind.focusTimer,
        WidgetKind.dailyBrief,
      ]) {
        await HomeWidget.updateWidget(
          name: kind.androidProviderName,
          androidName: kind.androidProviderName,
        );
      }
    } catch (_) {
      // Ignore widget bridge errors in headless/test environments.
    }
  }

  static String _formatCompactTimestamp(DateTime dateTime, DateTime now) {
    final diff = now.difference(dateTime);
    if (diff.inSeconds < 60) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24 &&
        dateTime.day == now.day &&
        dateTime.month == now.month &&
        dateTime.year == now.year) {
      return '${diff.inHours}h';
    }
    if (diff.inDays < 7) return '${diff.inDays.clamp(1, 6)}d';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[dateTime.month - 1]} ${dateTime.day}';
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
