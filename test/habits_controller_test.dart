import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/providers/habits_controller.dart';

class _InMemoryHabitsStore implements HabitsStore {
  final List<HabitModel> habits = [];
  final Map<String, HabitLogModel> logs = {};

  static String _key(String habitId, String dateKey) => '$habitId|$dateKey';

  @override
  Future<List<HabitModel>> getHabits(String userId) async =>
      habits.where((h) => h.userId == userId).toList();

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

void main() {
  test('creates, filters by weekday, and toggles single-target habit',
      () async {
    final now = DateTime(2026, 12, 29, 9, 0); // Tuesday (weekday 2)
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(store: store, clock: () => now);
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
      controller.habitsForDate(DateTime(2026, 12, 30)).map((h) => h.id),
      [daily.id, monWed!.id],
    );

    await controller.toggleOrIncrementHabit(daily.id, now);
    expect(controller.isCompletedOn(daily.id, now), isTrue);
    expect(controller.completedCountForDate(now), 1);

    await controller.toggleOrIncrementHabit(daily.id, now);
    expect(controller.isCompletedOn(daily.id, now), isFalse);
    expect(controller.completedCountForDate(now), 0);
  });

  test('increments multi-target habit and resets after completion', () async {
    final now = DateTime(2026, 12, 29, 9, 0);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(store: store, clock: () => now);
    await controller.initializeIfNeeded(userId: 'u1');

    final water = await controller.createHabit(
      title: 'Drink water',
      targetCount: 3,
    );
    expect(water, isNotNull);

    await controller.toggleOrIncrementHabit(water!.id, now);
    expect(controller.completedCountFor(water.id, now), 1);
    expect(controller.isCompletedOn(water.id, now), isFalse);

    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 2);
    expect(controller.isCompletedOn(water.id, now), isFalse);

    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 3);
    expect(controller.isCompletedOn(water.id, now), isTrue);

    // Tapping again resets to 0.
    await controller.toggleOrIncrementHabit(water.id, now);
    expect(controller.completedCountFor(water.id, now), 0);
    expect(controller.isCompletedOn(water.id, now), isFalse);
  });

  test('computes currentStreak and bestStreak correctly', () async {
    final today = DateTime(2026, 12, 29);
    final store = _InMemoryHabitsStore();
    final controller = HabitsController(store: store, clock: () => today);
    await controller.initializeIfNeeded(userId: 'u1');

    final habit = (await controller.createHabit(title: 'Read'))!;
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
}
