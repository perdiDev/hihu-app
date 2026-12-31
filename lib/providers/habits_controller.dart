import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/coach_insight_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/trash_item_model.dart';
import '../services/adaptive_coach_service.dart';
import '../services/app_database.dart';
import '../services/habit_reminder_service.dart';
import '../services/habits_sync_service.dart';
import '../services/widget_bridge_service.dart';

/// Storage abstraction for habits so unit tests can run without SQLite FFI.
abstract class HabitsStore {
  Future<List<HabitModel>> getHabits(String userId);
  Future<void> upsertHabit(HabitModel habit);
  Future<void> updateHabitsSortOrder(
    String userId,
    List<({String id, int sortOrder})> updates,
  );
  Future<void> deleteHabit(String userId, String habitId);
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  });
  Future<void> upsertHabitLog(HabitLogModel log);
  Future<void> deleteHabitLog(String userId, String habitId, String dateKey);
}

class _AppDatabaseHabitsStore implements HabitsStore {
  _AppDatabaseHabitsStore(this._db);
  final AppDatabase _db;

  @override
  Future<List<HabitModel>> getHabits(String userId) => _db.getHabits(userId);

  @override
  Future<void> upsertHabit(HabitModel habit) => _db.upsertHabit(habit);

  @override
  Future<void> updateHabitsSortOrder(
    String userId,
    List<({String id, int sortOrder})> updates,
  ) =>
      _db.updateHabitsSortOrder(userId, updates);

  @override
  Future<void> deleteHabit(String userId, String habitId) =>
      _db.deleteHabit(userId, habitId);

  @override
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) =>
      _db.getHabitLogs(userId, sinceDateKey: sinceDateKey);

  @override
  Future<void> upsertHabitLog(HabitLogModel log) => _db.upsertHabitLog(log);

  @override
  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) =>
      _db.deleteHabitLog(userId, habitId, dateKey);
}

class HabitsController extends ChangeNotifier {
  HabitsController({
    AppDatabase? database,
    HabitsStore? store,
    WidgetBridgeService? widgetBridge,
    HabitReminderService? reminderService,
    HabitsSyncService? syncService,
    DateTime Function()? clock,
  })  : _store = store ?? _AppDatabaseHabitsStore(database ?? AppDatabase.instance),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _reminderService = reminderService ?? HabitReminderService(),
        _syncService = syncService ?? (store == null ? HabitsSyncService(db: database) : null),
        _clock = clock ?? DateTime.now;

  final HabitsStore _store;
  final WidgetBridgeService _widgetBridge;
  final HabitReminderService _reminderService;
  final HabitsSyncService? _syncService;
  final DateTime Function() _clock;
  final Random _random = Random();

  bool get _canSyncRemotely =>
      _syncService != null &&
      _syncService.isConfigured &&
      _userId != null &&
      _userId!.isNotEmpty &&
      _userId != 'local_guest';

  /// Pulls incremental updates & tombstones for habits and logs from backend,
  /// then reloads local state if anything changed.
  Future<void> syncFromBackend() async {
    if (!_canSyncRemotely) return;
    final uid = _userId!;
    try {
      final result = await _syncService!.pullAll(uid);
      if (result.changed) {
        await reload(userId: uid);
      }
    } catch (e) {
      debugPrint('HabitsController.syncFromBackend failed: $e');
    }
  }

  String? _userId;
  bool _isLoading = false;
  bool _isInitialized = false;

  List<HabitModel> _habits = [];
  // Key: "$habitId|$dateKey"
  final Map<String, HabitLogModel> _logsByKey = {};

  String? get userId => _userId;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;

  List<HabitModel> get allHabits => List.unmodifiable(_habits);

  List<HabitLogModel> get allLogs => List.unmodifiable(_logsByKey.values);

  HabitCoachReport get coachReport => AdaptiveCoachService.analyzeHabits(
        habits: _habits,
        logs: _logsByKey.values.toList(),
        now: _clock(),
      );

  List<HabitModel> get activeHabits =>
      List.unmodifiable(_habits.where((h) => !h.isArchived && !h.isTrashed));

  List<HabitModel> get archivedHabits =>
      List.unmodifiable(_habits.where((h) => h.isArchived && !h.isTrashed));

  List<HabitModel> get trashedHabits {
    final list = _habits.where((h) => h.isTrashed).toList()
      ..sort((a, b) => b.effectiveTrashedAt.compareTo(a.effectiveTrashedAt));
    return List.unmodifiable(list);
  }

  int get trashedCount => _habits.where((h) => h.isTrashed).length;

  /// Distinct non-empty categories across active habits, sorted alphabetically.
  List<String> get categories {
    final set = <String>{};
    for (final h in _habits) {
      if (!h.isArchived && !h.isTrashed && h.hasCategory) {
        set.add(h.category.trim());
      }
    }
    final list = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  /// Active habits matching [query] across title, description, and category.
  List<HabitModel> searchHabits(String query) {
    final q = query.trim().toLowerCase();
    final active = _habits.where((h) => !h.isArchived && !h.isTrashed);
    if (q.isEmpty) return active.toList();
    return active
        .where(
          (h) =>
              h.title.toLowerCase().contains(q) ||
              h.description.toLowerCase().contains(q) ||
              h.category.toLowerCase().contains(q),
        )
        .toList();
  }

  static const List<int> streakMilestones = [7, 14, 21, 30, 60, 100, 365];

  /// Returns the milestone number if [habitId]'s current streak matches a
  /// celebration milestone (7, 14, 21, 30, 60, 100, 365).
  int? milestoneFor(String habitId, {DateTime? referenceDate}) {
    final streak = currentStreak(habitId, referenceDate: referenceDate);
    if (streakMilestones.contains(streak)) return streak;
    return null;
  }

  final Map<String, int> _streakCache = {};

  @override
  void notifyListeners() {
    _streakCache.clear();
    super.notifyListeners();
  }

  static String _logKey(String habitId, String dateKey) => '$habitId|$dateKey';

  Future<void> initializeIfNeeded({String? userId}) async {
    final targetUserId = userId;
    if (targetUserId == null || targetUserId.isEmpty) return;
    if (_isInitialized && _userId == targetUserId) return;

    _userId = targetUserId;
    _isLoading = true;
    notifyListeners();

    try {
      final habits = await _store.getHabits(targetUserId);
      final logs = await _store.getHabitLogs(targetUserId);
      _habits = habits;
      _logsByKey
        ..clear()
        ..addEntries(
          logs.map((l) => MapEntry(_logKey(l.habitId, l.dateKey), l)),
        );
      await purgeExpiredTrash();
      _isInitialized = true;
      await drainPendingDoneReminders();
      unawaited(syncHabitsWidget());
      unawaited(syncHabitReminders());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Force-reloads habits and logs from SQLite (e.g. after backup restore).
  Future<void> reload({String? userId}) async {
    final targetUserId = userId ?? _userId;
    if (targetUserId == null || targetUserId.isEmpty) return;

    _userId = targetUserId;
    _isLoading = true;
    notifyListeners();

    try {
      final habits = await _store.getHabits(targetUserId);
      final logs = await _store.getHabitLogs(targetUserId);
      _habits = habits;
      _logsByKey
        ..clear()
        ..addEntries(
          logs.map((l) => MapEntry(_logKey(l.habitId, l.dateKey), l)),
        );
      await purgeExpiredTrash();
      _isInitialized = true;
      await drainPendingDoneReminders();
      unawaited(syncHabitsWidget());
      unawaited(syncHabitReminders());
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _userId = null;
    _isInitialized = false;
    _isLoading = false;
    _habits = [];
    _logsByKey.clear();
    unawaited(_reminderService.cancelAll());
    unawaited(
      _widgetBridge.pushHabitsSnapshot(
        items: const [],
        completedToday: 0,
        totalToday: 0,
        topStreak: 0,
        last7DaysAllDone: List<bool>.filled(7, false),
        isSignedIn: false,
      ),
    );
    notifyListeners();
  }

  /// Syncs today's habits, completion count, top streak, and 7-day dots to
  /// native Android home-screen widgets.
  Future<void> syncHabitsWidget() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final today = _dateOnly(_clock());
    final scheduled = habitsForDate(today);
    final items = scheduled.map((h) {
      return (
        habit: h,
        completedCount: completedCountFor(h.id, today),
        isCompleted: isCompletedOn(h.id, today),
        streak: currentStreak(h.id, referenceDate: today),
      );
    }).toList();

    final completedToday = items.where((i) => i.isCompleted).length;
    var topStreak = 0;
    for (final h in activeHabits) {
      final s = currentStreak(h.id, referenceDate: today);
      if (s > topStreak) topStreak = s;
    }

    final last7DaysAllDone = List<bool>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      final dayHabits = habitsForDate(day);
      if (dayHabits.isEmpty) return false;
      return dayHabits.every((h) => isCompletedOn(h.id, day));
    });

    await _widgetBridge.pushHabitsSnapshot(
      items: items,
      completedToday: completedToday,
      totalToday: scheduled.length,
      topStreak: topStreak,
      last7DaysAllDone: last7DaysAllDone,
      isSignedIn: true,
      dateKey: HabitLogModel.formatDateKey(today),
    );
  }

  /// Reconciles OS reminder notifications for all active habits with a
  /// configured `reminderTime`.
  Future<void> syncHabitReminders() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    await _reminderService.syncRemindersForHabits(
      habits: _habits.where((h) => !h.isTrashed).toList(),
      now: _clock(),
    );
  }

  /// Applies any habit IDs marked "Done" directly from Android notification
  /// actions while the app was closed or backgrounded.
  Future<void> drainPendingDoneReminders() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final ids = await _reminderService.drainPendingDoneHabitIds();
    if (ids.isEmpty) return;
    final today = _dateOnly(_clock());
    for (final habitId in ids) {
      final habit = _findHabit(habitId);
      if (habit == null || habit.isArchived || habit.isTrashed) continue;
      if (!isCompletedOn(habitId, today)) {
        await setHabitCount(habitId, today, habit.safeTargetCount);
      }
    }
  }

  /// Counts completed days for [habitId] strictly before [beforeDate] (if given)
  /// or across all logs.
  int completedDaysCount(String habitId, {DateTime? beforeDate}) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;
    final beforeKey =
        beforeDate != null ? HabitLogModel.formatDateKey(beforeDate) : null;
    var count = 0;
    for (final log in _logsByKey.values) {
      if (log.habitId != habitId) continue;
      if (log.isSkipped) continue;
      if (beforeKey != null && log.dateKey.compareTo(beforeKey) >= 0) continue;
      if (log.completedCount >= habit.safeTargetCount || log.isCompleted) {
        count += 1;
      }
    }
    return count;
  }

  /// Whether [habit] is outside its active date/repetition window on [date].
  bool isHabitEndedOn(HabitModel habit, DateTime date) {
    final day = _dateOnly(date);
    if (habit.endMode == HabitEndMode.date && habit.endDate != null) {
      final end = _dateOnly(habit.endDate!);
      if (day.isAfter(end)) return true;
    }
    if (habit.endMode == HabitEndMode.repetitions &&
        habit.endRepetitions != null &&
        habit.endRepetitions! > 0) {
      final doneBefore = completedDaysCount(habit.id, beforeDate: day);
      if (doneBefore >= habit.endRepetitions!) return true;
    }
    return false;
  }

  /// Whether [habit] is active (started and not ended) on [date].
  bool isHabitInRangeOn(HabitModel habit, DateTime date) {
    final day = _dateOnly(date);
    final start = _dateOnly(habit.startDate ?? habit.createdAt);
    if (day.isBefore(start)) return false;
    return !isHabitEndedOn(habit, day);
  }

  List<HabitModel> habitsForDate(DateTime date) {
    return _habits
        .where(
          (h) =>
              !h.isArchived &&
              !h.isTrashed &&
              isHabitInRangeOn(h, date) &&
              h.isScheduledOn(date),
        )
        .toList();
  }

  List<HabitModel> unscheduledHabitsForDate(DateTime date) {
    return _habits
        .where(
          (h) =>
              !h.isArchived &&
              !h.isTrashed &&
              isHabitInRangeOn(h, date) &&
              !h.isScheduledOn(date),
        )
        .toList();
  }

  bool hasScheduledHabitOn(DateTime date) {
    return _habits.any(
      (h) =>
          !h.isArchived &&
          !h.isTrashed &&
          isHabitInRangeOn(h, date) &&
          h.isScheduledOn(date),
    );
  }

  HabitLogModel? logFor(String habitId, DateTime date) {
    final key = _logKey(habitId, HabitLogModel.formatDateKey(date));
    return _logsByKey[key];
  }

  int completedCountFor(String habitId, DateTime date) {
    return logFor(habitId, date)?.completedCount ?? 0;
  }

  bool isCompletedOn(String habitId, DateTime date) {
    final log = logFor(habitId, date);
    if (log == null) return false;
    final habit = _findHabit(habitId);
    if (habit == null) return log.isCompleted;
    return log.completedCount >= habit.safeTargetCount || log.isCompleted;
  }

  int completedCountForDate(DateTime date) {
    final scheduled = habitsForDate(date);
    return scheduled.where((h) => isCompletedOn(h.id, date)).length;
  }

  /// Returns completion states for the last 7 days ending at [referenceDate]
  /// (oldest first, today/referenceDate last).
  List<bool> last7DaysCompletion(
    String habitId, {
    DateTime? referenceDate,
  }) {
    final end = _dateOnly(referenceDate ?? _clock());
    return List<bool>.generate(7, (i) {
      final day = end.subtract(Duration(days: 6 - i));
      return isCompletedOn(habitId, day);
    });
  }

  /// Current streak ending at [referenceDate].
  ///
  /// - For `daily` and `specificDays` habits: consecutive scheduled days
  ///   (with grace for today if not yet completed).
  /// - For `weeklyTarget` habits: consecutive ISO weeks (Mon-Sun) where
  ///   completed days >= `safeWeeklyTarget` (with grace for the current week
  ///   if not yet met).
  int currentStreak(String habitId, {DateTime? referenceDate}) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;

    final start = _dateOnly(referenceDate ?? _clock());
    final cacheKey = '$habitId|${HabitLogModel.formatDateKey(start)}';
    final cached = _streakCache[cacheKey];
    if (cached != null) return cached;

    if (habit.frequency == HabitFrequency.weeklyTarget) {
      final target = habit.safeWeeklyTarget;
      var weekMonday = start.subtract(Duration(days: start.weekday - 1));
      if (weeklyCompletedCount(habitId, referenceDate: weekMonday) < target) {
        weekMonday = weekMonday.subtract(const Duration(days: 7));
      }
      var streak = 0;
      for (var i = 0; i < 104; i++) {
        if (weeklyCompletedCount(habitId, referenceDate: weekMonday) >=
            target) {
          streak += 1;
          weekMonday = weekMonday.subtract(const Duration(days: 7));
        } else {
          break;
        }
      }
      _streakCache[cacheKey] = streak;
      return streak;
    }

    var streak = 0;
    var cursor = start;

    // Give grace for today if today is scheduled and not yet completed.
    if (habit.isScheduledOn(cursor) &&
        !isCompletedOn(habitId, cursor) &&
        !isSkippedOn(habitId, cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    for (var i = 0; i < 366; i++) {
      if (!habit.isScheduledOn(cursor) || isSkippedOn(habitId, cursor)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (isCompletedOn(habitId, cursor)) {
        streak += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    _streakCache[cacheKey] = streak;
    return streak;
  }

  /// Whether [date] is marked as skipped / streak-frozen for [habitId].
  bool isSkippedOn(String habitId, DateTime date) {
    final key = _logKey(habitId, HabitLogModel.formatDateKey(date));
    return _logsByKey[key]?.isSkipped ?? false;
  }

  /// Count of completed days in the ISO week (Mon-Sun) containing [referenceDate].
  int weeklyCompletedCount(String habitId, {DateTime? referenceDate}) {
    final ref = _dateOnly(referenceDate ?? _clock());
    final monday = ref.subtract(Duration(days: ref.weekday - 1));
    var count = 0;
    for (var i = 0; i < 7; i++) {
      if (isCompletedOn(habitId, monday.add(Duration(days: i)))) {
        count += 1;
      }
    }
    return count;
  }

  /// Toggles Streak Freeze / Skip Day for [habitId] on [date].
  Future<void> toggleSkipDay(String habitId, DateTime date) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final nextSkipped = !(existing?.isSkipped ?? false);

    if (!nextSkipped && (existing?.completedCount ?? 0) == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
      if (_canSyncRemotely && existing != null) {
        unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
      }
      unawaited(syncHabitsWidget());
      return;
    }

    final updated = HabitLogModel(
      id: existing?.id ?? '${habitId}_$dateKey',
      habitId: habitId,
      userId: uid,
      dateKey: dateKey,
      completedCount: nextSkipped ? 0 : (existing?.completedCount ?? 0),
      isCompleted: nextSkipped ? false : (existing?.isCompleted ?? false),
      isSkipped: nextSkipped,
      completedAt: nextSkipped ? null : existing?.completedAt,
      note: existing?.note ?? '',
    );
    _logsByKey[key] = updated;
    notifyListeners();
    await _store.upsertHabitLog(updated);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(updated));
    }
    unawaited(syncHabitsWidget());
  }

  /// Best historical streak across all recorded logs for [habitId].
  ///
  /// Measured in consecutive scheduled days for `daily`/`specificDays`, or
  /// consecutive ISO weeks meeting `safeWeeklyTarget` for `weeklyTarget`.
  int bestStreak(String habitId) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;

    final completedDates = <DateTime>[];
    final skippedSet = <String>{};
    for (final log in _logsByKey.values) {
      if (log.habitId != habitId) continue;
      if (log.isSkipped) {
        skippedSet.add(log.dateKey);
        continue;
      }
      if (log.completedCount < habit.safeTargetCount && !log.isCompleted) {
        continue;
      }
      final dt = HabitLogModel.parseDateKey(log.dateKey);
      if (dt != null) completedDates.add(dt);
    }
    if (completedDates.isEmpty) return 0;
    completedDates.sort();

    if (habit.frequency == HabitFrequency.weeklyTarget) {
      final target = habit.safeWeeklyTarget;
      final countsByWeek = <String, int>{};
      for (final dt in completedDates) {
        final monday = dt.subtract(Duration(days: dt.weekday - 1));
        final key = HabitLogModel.formatDateKey(monday);
        countsByWeek[key] = (countsByWeek[key] ?? 0) + 1;
      }
      final firstMonday = completedDates.first.subtract(
        Duration(days: completedDates.first.weekday - 1),
      );
      final lastMonday = completedDates.last.subtract(
        Duration(days: completedDates.last.weekday - 1),
      );
      var best = 0;
      var current = 0;
      for (var monday = firstMonday;
          !monday.isAfter(lastMonday);
          monday = monday.add(const Duration(days: 7))) {
        final count = countsByWeek[HabitLogModel.formatDateKey(monday)] ?? 0;
        if (count >= target) {
          current += 1;
          if (current > best) best = current;
        } else {
          current = 0;
        }
      }
      return best;
    }

    final completedSet = completedDates
        .map(HabitLogModel.formatDateKey)
        .toSet();
    final first = completedDates.first;
    final last = completedDates.last;
    var best = 0;
    var current = 0;

    for (var day = first;
        !day.isAfter(last);
        day = day.add(const Duration(days: 1))) {
      final key = HabitLogModel.formatDateKey(day);
      if (!habit.isScheduledOn(day) || skippedSet.contains(key)) continue;
      if (completedSet.contains(key)) {
        current += 1;
        if (current > best) best = current;
      } else {
        current = 0;
      }
    }
    return best;
  }

  Future<HabitModel?> createHabit({
    required String title,
    String description = '',
    String iconKey = HabitIcons.defaultKey,
    String colorHex = HabitColors.defaultHex,
    HabitType habitType = HabitType.build,
    HabitFrequency frequency = HabitFrequency.daily,
    List<int> targetDays = const [1, 2, 3, 4, 5, 6, 7],
    int targetCount = 1,
    String unit = '',
    int stepSize = 1,
    String category = '',
    int focusDurationMinutes = 0,
    int weeklyTarget = 0,
    String? reminderTime,
    HabitTimeOfDay timeOfDay = HabitTimeOfDay.anytime,
    DateTime? startDate,
    HabitEndMode endMode = HabitEndMode.none,
    DateTime? endDate,
    int? endRepetitions,
  }) async {
    final uid = _userId;
    final trimmed = title.trim();
    if (uid == null || uid.isEmpty || trimmed.isEmpty) return null;

    final safeTarget = targetCount < 1 ? 1 : targetCount;
    final safeStep = stepSize < 1 ? 1 : stepSize.clamp(1, safeTarget);

    final now = _clock();
    final effectiveStartDate = _dateOnly(startDate ?? now);
    final effectiveEndDate =
        endMode == HabitEndMode.date && endDate != null
            ? _dateOnly(endDate)
            : null;
    final effectiveEndRepetitions =
        endMode == HabitEndMode.repetitions &&
                endRepetitions != null &&
                endRepetitions > 0
            ? endRepetitions
            : null;
    final habit = HabitModel(
      id: _generateId('hab'),
      userId: uid,
      title: trimmed,
      description: description.trim(),
      iconKey: iconKey,
      colorHex: colorHex,
      habitType: habitType,
      frequency: frequency,
      targetDays: frequency == HabitFrequency.specificDays
          ? (targetDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : targetDays)
          : const [1, 2, 3, 4, 5, 6, 7],
      targetCount: safeTarget,
      unit: unit.trim(),
      stepSize: safeStep,
      category: category.trim(),
      focusDurationMinutes:
          focusDurationMinutes < 0 ? 0 : focusDurationMinutes,
      weeklyTarget: frequency == HabitFrequency.weeklyTarget
          ? weeklyTarget.clamp(1, 7)
          : 0,
      reminderTime: reminderTime,
      timeOfDay: timeOfDay,
      startDate: effectiveStartDate,
      endMode: endMode,
      endDate: effectiveEndDate,
      endRepetitions: effectiveEndRepetitions,
      sortOrder: _habits.length,
      createdAt: now,
      updatedAt: now,
    );

    _habits = [..._habits, habit];
    notifyListeners();
    await _store.upsertHabit(habit);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitUpsert(habit));
    }
    unawaited(syncHabitsWidget());
    unawaited(syncHabitReminders());
    return habit;
  }

  Future<void> updateHabit(HabitModel updated) async {
    final index = _habits.indexWhere((h) => h.id == updated.id);
    if (index == -1) return;
    final stamped = updated.copyWith(updatedAt: _clock());
    final next = List<HabitModel>.of(_habits);
    next[index] = stamped;
    _habits = next;
    notifyListeners();
    await _store.upsertHabit(stamped);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitUpsert(stamped));
    }
    unawaited(syncHabitsWidget());
    unawaited(syncHabitReminders());
  }

  /// Moves an active habit from [oldIndex] to [newIndex] (both 0-based indices
  /// in the active habits list, matching Flutter's `onReorderItem` semantics).
  Future<void> reorderActiveHabits(int oldIndex, int newIndex) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final active = _habits.where((h) => !h.isArchived && !h.isTrashed).toList();
    if (oldIndex < 0 ||
        oldIndex >= active.length ||
        newIndex < 0 ||
        newIndex >= active.length ||
        oldIndex == newIndex) {
      return;
    }

    final moved = active.removeAt(oldIndex);
    active.insert(newIndex, moved);

    final updates = <({String id, int sortOrder})>[];
    final reorderedActive = <HabitModel>[];
    for (var i = 0; i < active.length; i++) {
      final h = active[i].copyWith(sortOrder: i);
      reorderedActive.add(h);
      updates.add((id: h.id, sortOrder: i));
    }

    final inactive = _habits.where((h) => h.isArchived || h.isTrashed).toList();
    _habits = [...reorderedActive, ...inactive];
    notifyListeners();
    await _store.updateHabitsSortOrder(uid, updates);
    if (_canSyncRemotely) {
      for (final h in reorderedActive) {
        unawaited(_syncService!.pushHabitUpsert(h));
      }
    }
    unawaited(syncHabitsWidget());
  }

  Future<void> toggleArchive(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit == null || habit.isTrashed) return;
    await updateHabit(habit.copyWith(isArchived: !habit.isArchived));
  }

  /// Soft-deletes a habit into the 30-day Trash Bin while preserving its logs
  /// so streak history is kept intact if restored.
  Future<void> moveToTrash(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit == null || habit.isTrashed) return;
    final now = _clock();
    await updateHabit(
      habit.copyWith(
        isTrashed: true,
        trashedAt: now,
        isArchived: false,
      ),
    );
  }

  /// Restores a soft-deleted habit from the Trash Bin.
  Future<void> restoreFromTrash(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit == null || !habit.isTrashed) return;
    await updateHabit(
      habit.copyWith(
        isTrashed: false,
        clearTrashedAt: true,
      ),
    );
  }

  /// Permanently removes a habit and all of its check-in logs.
  Future<void> deleteHabit(String habitId) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    _habits = _habits.where((h) => h.id != habitId).toList();
    _logsByKey.removeWhere((_, log) => log.habitId == habitId);
    notifyListeners();
    await _store.deleteHabit(uid, habitId);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitDelete(_userId!, habitId));
    }
    unawaited(syncHabitsWidget());
    unawaited(syncHabitReminders());
  }

  Future<void> emptyTrash() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final trashedIds =
        _habits.where((h) => h.isTrashed).map((h) => h.id).toSet();
    if (trashedIds.isEmpty) return;
    _habits = _habits.where((h) => !h.isTrashed).toList();
    _logsByKey.removeWhere((_, log) => trashedIds.contains(log.habitId));
    notifyListeners();
    for (final id in trashedIds) {
      await _store.deleteHabit(uid, id);
      if (_canSyncRemotely) {
        unawaited(_syncService!.pushHabitDelete(_userId!, id));
      }
    }
    unawaited(syncHabitsWidget());
    unawaited(syncHabitReminders());
  }

  Future<void> purgeExpiredTrash({DateTime? now}) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final cutoff = TrashRetention.cutoffDate(now: now ?? _clock());
    final expiredIds = _habits
        .where((h) => h.isTrashed && h.effectiveTrashedAt.isBefore(cutoff))
        .map((h) => h.id)
        .toSet();
    if (expiredIds.isEmpty) return;
    _habits = _habits.where((h) => !expiredIds.contains(h.id)).toList();
    _logsByKey.removeWhere((_, log) => expiredIds.contains(log.habitId));
    notifyListeners();
    for (final id in expiredIds) {
      await _store.deleteHabit(uid, id);
      if (_canSyncRemotely) {
        unawaited(_syncService!.pushHabitDelete(_userId!, id));
      }
    }
  }

  /// Sets an exact completion count for [habitId] on [date] (0 deletes the log
  /// if not skipped). Useful for notification actions and Undo operations.
  Future<void> setHabitCount(String habitId, DateTime date, int count) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final clamped = count < 0 ? 0 : count;

    if (clamped == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
      if (_canSyncRemotely && existing != null) {
        unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
      }
      unawaited(syncHabitsWidget());
      return;
    }

    final isCompleted = clamped >= habit.safeTargetCount;
    final log = HabitLogModel(
      id: existing?.id ?? '${habitId}_$dateKey',
      habitId: habitId,
      userId: uid,
      dateKey: dateKey,
      completedCount: clamped,
      isCompleted: isCompleted,
      isSkipped: false,
      completedAt: isCompleted ? _clock() : existing?.completedAt,
      note: existing?.note ?? '',
    );
    _logsByKey[key] = log;
    notifyListeners();
    await _store.upsertHabitLog(log);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(log));
    }
    unawaited(syncHabitsWidget());
  }

  /// For single-target habits (`targetCount == 1`), toggles completed/incomplete.
  /// For multi-target habits, increments count by `safeStepSize` until reaching
  /// target, and tapping again when already complete resets to 0.
  Future<void> toggleOrIncrementHabit(String habitId, DateTime date) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final target = habit.safeTargetCount;
    final step = habit.safeStepSize;
    final currentCount = existing?.completedCount ?? 0;

    final int nextCount;
    if (currentCount >= target) {
      nextCount = 0;
    } else {
      nextCount = (currentCount + step).clamp(0, target);
    }

    if (nextCount == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
      if (_canSyncRemotely && existing != null) {
        unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
      }
      unawaited(syncHabitsWidget());
      return;
    }

    final isCompleted = nextCount >= target;
    final log = HabitLogModel(
      id: existing?.id ?? '${habitId}_$dateKey',
      habitId: habitId,
      userId: uid,
      dateKey: dateKey,
      completedCount: nextCount,
      isCompleted: isCompleted,
      completedAt: isCompleted ? _clock() : existing?.completedAt,
      note: existing?.note ?? '',
    );
    _logsByKey[key] = log;
    notifyListeners();
    await _store.upsertHabitLog(log);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(log));
    }
    unawaited(syncHabitsWidget());
  }

  /// Logs a relapse on a quit habit for [date], clearing completion and
  /// optionally storing a trigger [note].
  Future<void> logRelapse(
    String habitId,
    DateTime date, {
    String note = '',
  }) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final trimmed = note.trim();

    if (trimmed.isEmpty) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
      if (_canSyncRemotely && existing != null) {
        unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
      }
      unawaited(syncHabitsWidget());
      return;
    }

    final updated = HabitLogModel(
      id: existing?.id ?? '${habitId}_$dateKey',
      habitId: habitId,
      userId: uid,
      dateKey: dateKey,
      completedCount: 0,
      isCompleted: false,
      isSkipped: false,
      completedAt: null,
      note: trimmed,
    );
    _logsByKey[key] = updated;
    notifyListeners();
    await _store.upsertHabitLog(updated);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(updated));
    }
    unawaited(syncHabitsWidget());
  }

  /// Called when a Focus Timer session linked to [habitId] finishes.
  Future<void> recordFocusSessionForHabit(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit == null || habit.isArchived || habit.isTrashed) return;
    final today = _dateOnly(_clock());
    if (isCompletedOn(habitId, today)) return;
    await toggleOrIncrementHabit(habitId, today);
  }

  Future<void> decrementHabit(String habitId, DateTime date) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    if (existing == null || existing.completedCount <= 0) return;

    final nextCount =
        (existing.completedCount - habit.safeStepSize).clamp(0, habit.safeTargetCount);
    if (nextCount == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
      if (_canSyncRemotely) {
        unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
      }
      unawaited(syncHabitsWidget());
      return;
    }

    final isCompleted = nextCount >= habit.safeTargetCount;
    final updated = existing.copyWith(
      completedCount: nextCount,
      isCompleted: isCompleted,
      clearCompletedAt: !isCompleted,
    );
    _logsByKey[key] = updated;
    notifyListeners();
    await _store.upsertHabitLog(updated);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(updated));
    }
    unawaited(syncHabitsWidget());
  }

  /// Updates the daily reflection [note] on [habitId] for [date].
  /// Removes the log row if the note is blank and there is no count or skip.
  Future<void> updateLogNote(
    String habitId,
    DateTime date,
    String note,
  ) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final trimmed = note.trim();

    if (trimmed.isEmpty &&
        (existing == null ||
            (existing.completedCount <= 0 &&
                !existing.isCompleted &&
                !existing.isSkipped))) {
      if (existing != null) {
        _logsByKey.remove(key);
        notifyListeners();
        await _store.deleteHabitLog(uid, habitId, dateKey);
        if (_canSyncRemotely) {
          unawaited(_syncService!.pushHabitLogDelete(_userId!, existing.id, habitId: habitId, dateKey: dateKey));
        }
      }
      return;
    }

    final updated = HabitLogModel(
      id: existing?.id ?? '${habitId}_$dateKey',
      habitId: habitId,
      userId: uid,
      dateKey: dateKey,
      completedCount: existing?.completedCount ?? 0,
      isCompleted: existing?.isCompleted ?? false,
      isSkipped: existing?.isSkipped ?? false,
      completedAt: existing?.completedAt,
      note: trimmed,
    );
    _logsByKey[key] = updated;
    notifyListeners();
    await _store.upsertHabitLog(updated);
    if (_canSyncRemotely) {
      unawaited(_syncService!.pushHabitLogUpsert(updated));
    }
  }

  /// All logs for [habitId] sorted newest-first.
  List<HabitLogModel> logsForHabit(String habitId) {
    final list = _logsByKey.values.where((l) => l.habitId == habitId).toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    return list;
  }

  /// Recent logs for [habitId] that have a non-empty reflection note.
  List<HabitLogModel> notesForHabit(String habitId, {int limit = 20}) {
    final withNotes = _logsByKey.values
        .where((l) => l.habitId == habitId && l.note.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.dateKey.compareTo(a.dateKey));
    if (withNotes.length > limit) return withNotes.sublist(0, limit);
    return withNotes;
  }

  /// Total unique days where [habitId] was completed.
  int totalCompletedDays(String habitId) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;
    var total = 0;
    for (final log in _logsByKey.values) {
      if (log.habitId != habitId || log.isSkipped) continue;
      if (log.completedCount >= habit.safeTargetCount || log.isCompleted) {
        total += 1;
      }
    }
    return total;
  }

  /// Total check-in units accumulated across all logs for [habitId].
  int totalCompletedUnits(String habitId) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;
    var total = 0;
    for (final log in _logsByKey.values) {
      if (log.habitId != habitId || log.isSkipped) continue;
      if (log.completedCount > 0) {
        total += log.completedCount;
      } else if (log.isCompleted) {
        total += habit.safeTargetCount;
      }
    }
    return total;
  }

  /// Earliest relevant date for [habitId] (earlier of `createdAt` and first log).
  DateTime _earliestDateForHabit(HabitModel habit) {
    var earliest = _dateOnly(habit.createdAt);
    for (final log in _logsByKey.values) {
      if (log.habitId != habit.id) continue;
      final dt = HabitLogModel.parseDateKey(log.dateKey);
      if (dt != null && dt.isBefore(earliest)) {
        earliest = dt;
      }
    }
    return earliest;
  }

  /// Completion rate (0.0 .. 1.0) over the last [days] ending at
  /// [referenceDate]. Pass `days: null` for all-time since creation / first log.
  ///
  /// Skipped/frozen days are excluded from the denominator.
  double completionRate(
    String habitId, {
    int? days,
    DateTime? referenceDate,
  }) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0.0;

    final end = _dateOnly(referenceDate ?? _clock());
    final earliest = _earliestDateForHabit(habit);
    final start = days == null
        ? earliest
        : (() {
            final windowStart = end.subtract(Duration(days: days - 1));
            return windowStart.isBefore(earliest) ? earliest : windowStart;
          })();

    if (start.isAfter(end)) return 0.0;

    if (habit.frequency == HabitFrequency.weeklyTarget) {
      final targetPerWeek = habit.safeWeeklyTarget;
      var scheduledTotal = 0;
      var completedTotal = 0;
      final firstMonday = start.subtract(Duration(days: start.weekday - 1));
      final lastMonday = end.subtract(Duration(days: end.weekday - 1));
      for (var mon = firstMonday;
          !mon.isAfter(lastMonday);
          mon = mon.add(const Duration(days: 7))) {
        var weekDone = 0;
        for (var i = 0; i < 7; i++) {
          final d = mon.add(Duration(days: i));
          if (d.isBefore(start) || d.isAfter(end)) continue;
          if (isCompletedOn(habitId, d)) weekDone += 1;
        }
        scheduledTotal += targetPerWeek;
        completedTotal += weekDone.clamp(0, targetPerWeek);
      }
      if (scheduledTotal == 0) return 0.0;
      return (completedTotal / scheduledTotal).clamp(0.0, 1.0);
    }

    var scheduled = 0;
    var completed = 0;
    for (var day = start;
        !day.isAfter(end);
        day = day.add(const Duration(days: 1))) {
      if (!habit.isScheduledOn(day) || isSkippedOn(habitId, day)) continue;
      scheduled += 1;
      if (isCompletedOn(habitId, day)) {
        completed += 1;
      }
    }
    if (scheduled == 0) return 0.0;
    return (completed / scheduled).clamp(0.0, 1.0);
  }

  /// Completion rate (0.0 .. 1.0) per ISO weekday (1 = Mon .. 7 = Sun) over
  /// the last [lookbackDays] ending at [referenceDate].
  Map<int, double> weekdayCompletionRates(
    String habitId, {
    int lookbackDays = 90,
    DateTime? referenceDate,
  }) {
    final result = <int, double>{for (var d = 1; d <= 7; d++) d: 0.0};
    final habit = _findHabit(habitId);
    if (habit == null) return result;

    final end = _dateOnly(referenceDate ?? _clock());
    final earliest = _earliestDateForHabit(habit);
    final windowStart = end.subtract(Duration(days: lookbackDays - 1));
    final start = windowStart.isBefore(earliest) ? earliest : windowStart;

    final scheduled = <int, int>{for (var d = 1; d <= 7; d++) d: 0};
    final completed = <int, int>{for (var d = 1; d <= 7; d++) d: 0};

    for (var day = start;
        !day.isAfter(end);
        day = day.add(const Duration(days: 1))) {
      if (!habit.isScheduledOn(day) || isSkippedOn(habitId, day)) continue;
      final wd = day.weekday;
      scheduled[wd] = (scheduled[wd] ?? 0) + 1;
      if (isCompletedOn(habitId, day)) {
        completed[wd] = (completed[wd] ?? 0) + 1;
      }
    }

    for (var wd = 1; wd <= 7; wd++) {
      final total = scheduled[wd] ?? 0;
      result[wd] = total == 0 ? 0.0 : ((completed[wd] ?? 0) / total).clamp(0.0, 1.0);
    }
    return result;
  }

  /// Average completion rate across all active habits over the last [days].
  double globalCompletionRate({
    required int days,
    DateTime? referenceDate,
  }) {
    final active = activeHabits;
    if (active.isEmpty) return 0.0;
    var sum = 0.0;
    for (final h in active) {
      sum += completionRate(h.id, days: days, referenceDate: referenceDate);
    }
    return (sum / active.length).clamp(0.0, 1.0);
  }

  HabitModel? _findHabit(String habitId) {
    for (final h in _habits) {
      if (h.id == habitId) return h;
    }
    return null;
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  String _generateId(String prefix) {
    final ts = _clock().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(0xFFFFFF).toRadixString(36);
    return '${prefix}_${ts}_$rand';
  }
}
