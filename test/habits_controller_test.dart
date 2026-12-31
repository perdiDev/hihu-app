import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/providers/habits_controller.dart';
import 'package:hihuu/services/habit_reminder_service.dart';

class _InMemoryHabitsStore implements HabitsStore {
  final List<HabitModel> habits = [];
  final Map<String, HabitLogModel> logs = {};

  static String _key(String habitId, String dateKey) => '$habitId|$dateKey';

  @override
  Future<List<HabitModel>> getHabits(String userId) async {
    final matching = habits.where((h) => h.userId == userId).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return matching;
  }

  @override
  Future<void> upsertHabit(HabitModel habit) async {
    final idx = habits.indexWhere((h) => h.id == habit.id);
    if (idx >= 0) {
      habits[idx] = habit;
    } else {
      habits.add(habit);
    }
  }

  @override
  Future<void> updateHabitsSortOrder(
    String userId,
    List<({String id, int sortOrder})> updates,
  ) async {
    for (final u in updates) {
      final idx = habits.indexWhere((h) => h.userId == userId && h.id == u.id);
      if (idx >= 0) {
        habits[idx] = habits[idx].copyWith(sortOrder: u.sortOrder);
      }
    }
  }

  @override
  Future<void> deleteHabit(String userId, String habitId) async {
    habits.removeWhere((h) => h.userId == userId && h.id == habitId);
    logs.removeWhere((_, l) => l.userId == userId && l.habitId == habitId);
  }

  @override
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) async =>
      logs.values.where((l) => l.userId == userId).toList();

  @override
  Future<void> upsertHabitLog(HabitLogModel log) async {
    logs[_key(log.habitId, log.dateKey)] = log;
  }

  @override
  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) async {
    logs.remove(_key(habitId, dateKey));
  }
}

class _FakeHabitReminderBackend implements HabitReminderBackend {
  List<ScheduledHabitReminder> lastScheduled = [];
  int cancelAllCalls = 0;
  List<String> pendingDoneIds = [];

  @override
  Future<int> reconcileReminders(List<ScheduledHabitReminder> reminders) async {
    lastScheduled = List.of(reminders);
    return reminders.length;
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls += 1;
    lastScheduled = [];
  }

  @override
  Future<List<String>> drainPendingDoneHabitIds() async {
    final copy = List<String>.of(pendingDoneIds);
    pendingDoneIds = [];
    return copy;
  }
}

void main() {
  test('creates, filters by weekday, and toggles single-target habit',
      () async {
    final now = DateTime(2026, 12, 29, 9, 0); // Tuesday (weekday 2)
    final store = _InMemoryHabitsStore();
    final reminders = _FakeHabitReminderBackend();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(backend: reminders),
      clock: () => now,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final daily = await controller.createHabit(title: 'Meditate');
    final monWed = await controller.createHabit(
      title: 'Run',
      frequency: HabitFrequency.specificDays,
      targetDays: const [1, 3],
    );

    expect(daily, isNotNull);
    expect(monWed, isNotNull);
    expect(controller.habitsForDate(now).map((h) => h.id), [daily!.id]);
    expect(
      controller.unscheduledHabitsForDate(now).map((h) => h.id),
      [monWed!.id],
    );
    expect(
      controller.habitsForDate(DateTime(2026, 12, 30)).map((h) => h.id),
      [daily.id, monWed.id],
    );

    await controller.toggleOrIncrementHabit(daily.id, now);
    expect(controller.isCompletedOn(daily.id, now), isTrue);
    expect(controller.completedCountForDate(now), 1);

    await controller.toggleOrIncrementHabit(daily.id, now);
    expect(controller.isCompletedOn(daily.id, now), isFalse);
    expect(controller.completedCountForDate(now), 0);
  });

  test('increments multi-target habit, decrements, and resets after completion',
      () async {
    final now = DateTime(2026, 12, 29, 9, 0);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => now,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final water = await controller.createHabit(
      title: 'Drink water',
      targetCount: 3,
    );
    expect(water, isNotNull);

    await controller.toggleOrIncrementHabit(water!.id, now);
    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 2);
    expect(controller.isCompletedOn(water.id, now), isFalse);

    await controller.decrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 1);

    await controller.toggleOrIncrementHabit(water.id, now);
    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 3);
    expect(controller.isCompletedOn(water.id, now), isTrue);

    // Tapping again resets to 0.
    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 0);
    expect(controller.isCompletedOn(water.id, now), isFalse);
  });

  test('computes currentStreak and bestStreak correctly for daily habits',
      () async {
    final today = DateTime(2026, 12, 29);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => today,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final habit = (await controller.createHabit(
      title: 'Read',
      startDate: DateTime(2026, 12, 26),
    ))!;
    await controller.toggleOrIncrementHabit(habit.id, DateTime(2026, 12, 26));
    await controller.toggleOrIncrementHabit(habit.id, DateTime(2026, 12, 27));
    await controller.toggleOrIncrementHabit(habit.id, DateTime(2026, 12, 28));

    // Today isn't completed yet, so streak still counts up to yesterday (3).
    expect(controller.currentStreak(habit.id, referenceDate: today), 3);
    expect(controller.bestStreak(habit.id), 3);

    await controller.toggleOrIncrementHabit(habit.id, today);
    expect(controller.currentStreak(habit.id, referenceDate: today), 4);
    expect(controller.bestStreak(habit.id), 4);

    await controller.toggleArchive(habit.id);
    expect(controller.activeHabits, isEmpty);
    expect(controller.archivedHabits, hasLength(1));

    await controller.deleteHabit(habit.id);
    expect(controller.allHabits, isEmpty);
  });

  test('computes weeklyTarget streaks by consecutive ISO weeks meeting target',
      () async {
    // 2026-12-29 is Tuesday of ISO week starting Mon 2026-12-28.
    final today = DateTime(2026, 12, 29);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => today,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final gym = (await controller.createHabit(
      title: 'Gym',
      frequency: HabitFrequency.weeklyTarget,
      weeklyTarget: 3,
    ))!;

    // Week -2 (Mon Dec 14 .. Sun Dec 20): 3 days -> met!
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 14));
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 16));
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 19));

    // Week -1 (Mon Dec 21 .. Sun Dec 27): 3 days -> met!
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 21));
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 23));
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 26));

    // Current week (Mon Dec 28..): only 1 day so far -> grace preserves 2-week streak.
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 28));
    expect(controller.currentStreak(gym.id, referenceDate: today), 2);
    expect(controller.bestStreak(gym.id), 2);

    // Complete 2 more days in current week -> 3-week streak!
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 29));
    await controller.toggleOrIncrementHabit(gym.id, DateTime(2026, 12, 30));
    expect(
      controller.currentStreak(gym.id, referenceDate: DateTime(2026, 12, 30)),
      3,
    );
    expect(controller.bestStreak(gym.id), 3);
  });

  test('reorders active habits and persists sortOrder', () async {
    final now = DateTime(2026, 12, 29, 9, 0);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => now,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final a = (await controller.createHabit(
      title: 'A',
      timeOfDay: HabitTimeOfDay.morning,
    ))!;
    final b = (await controller.createHabit(
      title: 'B',
      timeOfDay: HabitTimeOfDay.evening,
    ))!;
    final c = (await controller.createHabit(title: 'C'))!;

    expect(a.timeOfDay, HabitTimeOfDay.morning);
    expect(HabitModel.fromMap(a.toMap()).timeOfDay, HabitTimeOfDay.morning);

    // Move C (index 2) to top (index 0).
    await controller.reorderActiveHabits(2, 0);
    expect(
      controller.activeHabits.map((h) => h.id).toList(),
      [c.id, a.id, b.id],
    );
    expect(controller.activeHabits.map((h) => h.sortOrder).toList(), [0, 1, 2]);

    // Move C (index 0) to bottom (index 2).
    await controller.reorderActiveHabits(0, 2);
    expect(
      controller.activeHabits.map((h) => h.id).toList(),
      [a.id, b.id, c.id],
    );
    expect(controller.activeHabits.map((h) => h.sortOrder).toList(), [0, 1, 2]);
  });

  test('schedules habit reminders and drains pending notification done actions',
      () async {
    final now = DateTime(2026, 12, 29, 8, 30); // Tuesday 08:30
    final store = _InMemoryHabitsStore();
    final backend = _FakeHabitReminderBackend();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(backend: backend),
      clock: () => now,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final morning = (await controller.createHabit(
      title: 'Stretch',
      reminderTime: '08:00', // Already passed today -> schedules tomorrow 08:00
    ))!;
    final night = (await controller.createHabit(
      title: 'Journal',
      reminderTime: '21:15', // Later today -> schedules today 21:15
    ))!;

    await controller.syncHabitReminders();
    expect(backend.lastScheduled, hasLength(2));
    expect(backend.lastScheduled.first.habitId, night.id);
    expect(backend.lastScheduled.first.triggerAt, DateTime(2026, 12, 29, 21, 15));
    expect(backend.lastScheduled.last.habitId, morning.id);
    expect(backend.lastScheduled.last.triggerAt, DateTime(2026, 12, 30, 8, 0));

    // Simulate tapping "Done" from notification shade.
    backend.pendingDoneIds = [morning.id];
    await controller.drainPendingDoneReminders();
    expect(controller.isCompletedOn(morning.id, now), isTrue);
  });

  test('computes completionRate, totalDays/Units, weekdayRates, and log notes',
      () async {
    // 2026-12-29 is Tuesday (weekday 2).
    final today = DateTime(2026, 12, 29);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => today,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    final habit = (await controller.createHabit(
      title: 'Water',
      targetCount: 2,
      startDate: DateTime(2026, 12, 26),
    ))!;

    // 4-day window: Dec 26 (Sat), Dec 27 (Sun - skipped), Dec 28 (Mon), Dec 29 (Tue)
    await controller.setHabitCount(habit.id, DateTime(2026, 12, 26), 2); // Done
    await controller.toggleSkipDay(habit.id, DateTime(2026, 12, 27)); // Skipped
    await controller.setHabitCount(habit.id, DateTime(2026, 12, 28), 1); // Partial
    await controller.setHabitCount(habit.id, DateTime(2026, 12, 29), 2); // Done

    // Out of 3 non-skipped scheduled days (Sat, Mon, Tue), 2 are fully done.
    expect(
      controller.completionRate(habit.id, days: 4, referenceDate: today),
      closeTo(2 / 3, 0.001),
    );
    expect(controller.totalCompletedDays(habit.id), 2);
    expect(controller.totalCompletedUnits(habit.id), 5); // 2 + 1 + 2

    final weekdayRates = controller.weekdayCompletionRates(
      habit.id,
      lookbackDays: 7,
      referenceDate: today,
    );
    expect(weekdayRates[DateTime.tuesday], 1.0);
    expect(weekdayRates[DateTime.saturday], 1.0);
    expect(weekdayRates[DateTime.monday], 0.0);

    // Log reflection note CRUD.
    await controller.updateLogNote(habit.id, today, 'Felt hydrated all day!');
    expect(controller.notesForHabit(habit.id), hasLength(1));
    expect(
      controller.notesForHabit(habit.id).first.note,
      'Felt hydrated all day!',
    );

    // Clearing note on a date with count==0 removes the log row.
    final pastEmpty = DateTime(2026, 12, 20);
    await controller.updateLogNote(habit.id, pastEmpty, 'Temp note');
    expect(controller.notesForHabit(habit.id), hasLength(2));
    await controller.updateLogNote(habit.id, pastEmpty, '   ');
    expect(controller.notesForHabit(habit.id), hasLength(1));
    expect(controller.logFor(habit.id, pastEmpty), isNull);

    // Global completion rate matches single active habit.
    expect(
      controller.globalCompletionRate(days: 4, referenceDate: today),
      closeTo(2 / 3, 0.001),
    );
  });

  test('supports Fase 3 quantitative units, categories, quit relapse, milestones, and focus link',
      () async {
    final today = DateTime(2026, 12, 29);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(
      store: store,
      reminderService: HabitReminderService(
        backend: _FakeHabitReminderBackend(),
      ),
      clock: () => today,
    );
    await controller.initializeIfNeeded(userId: 'u1');

    // Quantitative habit with unit + stepSize
    final water = (await controller.createHabit(
      title: 'Drink Water',
      targetCount: 1000,
      unit: 'ml',
      stepSize: 250,
      category: 'Health',
      focusDurationMinutes: 25,
    ))!;

    expect(water.formatValue(500), '500 ml');
    await controller.toggleOrIncrementHabit(water.id, today);
    expect(controller.completedCountFor(water.id, today), 250);
    await controller.recordFocusSessionForHabit(water.id);
    expect(controller.completedCountFor(water.id, today), 500);
    await controller.decrementHabit(water.id, today);
    expect(controller.completedCountFor(water.id, today), 250);

    // Quit habit + relapse note
    final noSugar = (await controller.createHabit(
      title: 'No Sugar',
      habitType: HabitType.quit,
      category: 'Health',
      startDate: today.subtract(const Duration(days: 6)),
    ))!;
    expect(noSugar.isQuitHabit, isTrue);
    await controller.toggleOrIncrementHabit(noSugar.id, today);
    expect(controller.isCompletedOn(noSugar.id, today), isTrue);
    await controller.logRelapse(noSugar.id, today, note: 'Party cake');
    expect(controller.isCompletedOn(noSugar.id, today), isFalse);
    expect(controller.logFor(noSugar.id, today)?.note, 'Party cake');

    // Categories & search
    await controller.createHabit(title: 'Read', category: 'Study');
    expect(controller.categories, ['Health', 'Study']);
    expect(controller.searchHabits('study').map((h) => h.title), ['Read']);
    expect(controller.searchHabits('water').map((h) => h.id), [water.id]);

    // 7-day milestone detection
    for (var i = 0; i < 7; i++) {
      await controller.setHabitCount(
        noSugar.id,
        today.subtract(Duration(days: i)),
        1,
      );
    }
    expect(controller.milestoneFor(noSugar.id, referenceDate: today), 7);

    // Model round-trip serialization
    final map = water.toMap();
    final restored = HabitModel.fromMap(map);
    expect(restored.unit, 'ml');
    expect(restored.stepSize, 250);
    expect(restored.category, 'Health');
    expect(restored.focusDurationMinutes, 25);
    expect(restored.habitType, HabitType.build);
  });
}
