import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../services/app_database.dart';
import '../services/widget_bridge_service.dart';

/// Storage abstraction for habits so unit tests can run without SQLite FFI.
abstract class HabitsStore {
  Future<List<HabitModel>> getHabits(String userId);
  Future<void> upsertHabit(HabitModel habit);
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
    DateTime Function()? clock,
  })  : _store = store ?? _AppDatabaseHabitsStore(database ?? AppDatabase.instance),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _clock = clock ?? DateTime.now;

  final HabitsStore _store;
  final WidgetBridgeService _widgetBridge;
  final DateTime Function() _clock;
  final Random _random = Random();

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

  List<HabitModel> get activeHabits =>
      List.unmodifiable(_habits.where((h) => !h.isArchived));

  List<HabitModel> get archivedHabits =>
      List.unmodifiable(_habits.where((h) => h.isArchived));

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
      _isInitialized = true;
      unawaited(syncHabitsWidget());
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
      _isInitialized = true;
      unawaited(syncHabitsWidget());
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

  List<HabitModel> habitsForDate(DateTime date) {
    return _habits
        .where((h) => !h.isArchived && h.isScheduledOn(date))
        .toList();
  }

  bool hasScheduledHabitOn(DateTime date) {
    return _habits.any((h) => !h.isArchived && h.isScheduledOn(date));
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

  /// Current consecutive scheduled-day streak ending at [referenceDate]
  /// (or yesterday if today isn't completed yet).
  int currentStreak(String habitId, {DateTime? referenceDate}) {
    final habit = _findHabit(habitId);
    if (habit == null) return 0;

    final start = _dateOnly(referenceDate ?? _clock());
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
    unawaited(syncHabitsWidget());
  }

  /// Best historical streak across all recorded logs for [habitId].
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
    HabitFrequency frequency = HabitFrequency.daily,
    List<int> targetDays = const [1, 2, 3, 4, 5, 6, 7],
    int targetCount = 1,
    int weeklyTarget = 0,
    String? reminderTime,
  }) async {
    final uid = _userId;
    final trimmed = title.trim();
    if (uid == null || uid.isEmpty || trimmed.isEmpty) return null;

    final now = _clock();
    final habit = HabitModel(
      id: _generateId('hab'),
      userId: uid,
      title: trimmed,
      description: description.trim(),
      iconKey: iconKey,
      colorHex: colorHex,
      frequency: frequency,
      targetDays: frequency == HabitFrequency.specificDays
          ? (targetDays.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : targetDays)
          : const [1, 2, 3, 4, 5, 6, 7],
      targetCount: targetCount < 1 ? 1 : targetCount,
      weeklyTarget: frequency == HabitFrequency.weeklyTarget
          ? weeklyTarget.clamp(1, 7)
          : 0,
      reminderTime: reminderTime,
      sortOrder: _habits.length,
      createdAt: now,
      updatedAt: now,
    );

    _habits = [..._habits, habit];
    notifyListeners();
    await _store.upsertHabit(habit);
    unawaited(syncHabitsWidget());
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
    unawaited(syncHabitsWidget());
  }

  Future<void> toggleArchive(String habitId) async {
    final habit = _findHabit(habitId);
    if (habit == null) return;
    await updateHabit(habit.copyWith(isArchived: !habit.isArchived));
  }

  Future<void> deleteHabit(String habitId) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    _habits = _habits.where((h) => h.id != habitId).toList();
    _logsByKey.removeWhere((_, log) => log.habitId == habitId);
    notifyListeners();
    await _store.deleteHabit(uid, habitId);
    unawaited(syncHabitsWidget());
  }

  /// For single-target habits (`targetCount == 1`), toggles completed/incomplete.
  /// For multi-target habits, increments count until reaching target, and
  /// tapping again when already complete resets to 0.
  Future<void> toggleOrIncrementHabit(String habitId, DateTime date) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    final target = habit.safeTargetCount;
    final currentCount = existing?.completedCount ?? 0;

    final int nextCount;
    if (currentCount >= target) {
      nextCount = 0;
    } else {
      nextCount = currentCount + 1;
    }

    if (nextCount == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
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
    unawaited(syncHabitsWidget());
  }

  Future<void> decrementHabit(String habitId, DateTime date) async {
    final uid = _userId;
    final habit = _findHabit(habitId);
    if (uid == null || uid.isEmpty || habit == null) return;

    final dateKey = HabitLogModel.formatDateKey(date);
    final key = _logKey(habitId, dateKey);
    final existing = _logsByKey[key];
    if (existing == null || existing.completedCount <= 0) return;

    final nextCount = existing.completedCount - 1;
    if (nextCount == 0) {
      _logsByKey.remove(key);
      notifyListeners();
      await _store.deleteHabitLog(uid, habitId, dateKey);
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
    unawaited(syncHabitsWidget());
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
