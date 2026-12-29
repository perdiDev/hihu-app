import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/models/journal_entry_model.dart';
import 'package:hihuu/models/note_model.dart';
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/models/task_status.dart';
import 'package:hihuu/models/trash_item_model.dart';
import 'package:hihuu/providers/habits_controller.dart';
import 'package:hihuu/services/habit_reminder_service.dart';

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
  Future<void> updateHabitsSortOrder(
    String userId,
    List<({String id, int sortOrder})> updates,
  ) async {}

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
  @override
  Future<int> reconcileReminders(List<ScheduledHabitReminder> reminders) async =>
      reminders.length;

  @override
  Future<void> cancelAll() async {}

  @override
  Future<List<String>> drainPendingDoneHabitIds() async => const [];
}

void main() {
  group('TrashRetention (30-day policy)', () {
    test('calculates remaining days and expiration boundaries accurately', () {
      final now = DateTime(2026, 12, 29, 12, 0);

      // Trashed just now -> 30 days left, not expired
      expect(TrashRetention.remainingDays(now, now: now), 30);
      expect(TrashRetention.isExpired(now, now: now), isFalse);

      // Trashed 10 days ago -> 20 days left
      final tenDaysAgo = now.subtract(const Duration(days: 10));
      expect(TrashRetention.remainingDays(tenDaysAgo, now: now), 20);
      expect(TrashRetention.isExpired(tenDaysAgo, now: now), isFalse);

      // Trashed 29 days 12 hours ago -> 1 day left, not expired
      final almostExpired = now.subtract(const Duration(days: 29, hours: 12));
      expect(TrashRetention.remainingDays(almostExpired, now: now), 1);
      expect(TrashRetention.isExpired(almostExpired, now: now), isFalse);

      // Trashed 30 days + 1 minute ago -> 0 days left, expired
      final expired = now.subtract(const Duration(days: 30, minutes: 1));
      expect(TrashRetention.remainingDays(expired, now: now), 0);
      expect(TrashRetention.isExpired(expired, now: now), isTrue);
    });
  });

  group('TrashedTaskModel serialization', () {
    test('preserves task metadata and subtasks across toMap/fromMap', () {
      final trashedAt = DateTime(2026, 12, 20, 10, 30);
      final task = TaskItemModel(
        id: 'task_1',
        taskListId: 'list_work',
        title: 'Finish quarterly report',
        notes: 'Include Q4 metrics',
        priority: TaskPriority.high,
        status: TaskStatus.inProgress,
        due: DateTime(2026, 12, 31),
        dueTime: '15:00',
        isStarred: true,
        subtasks: const [
          TaskItemModel(
            id: 'sub_1',
            taskListId: 'list_work',
            title: 'Gather numbers',
            isCompleted: true,
            parent: 'task_1',
          ),
        ],
      );

      final model = TrashedTaskModel(
        id: task.id,
        taskListId: task.taskListId,
        taskListTitle: 'Work',
        task: task,
        trashedAt: trashedAt,
      );

      final restored = TrashedTaskModel.fromMap(model.toMap('user_1'));
      expect(restored.id, 'task_1');
      expect(restored.taskListId, 'list_work');
      expect(restored.taskListTitle, 'Work');
      expect(restored.trashedAt, trashedAt);
      expect(restored.task.title, 'Finish quarterly report');
      expect(restored.task.notes, 'Include Q4 metrics');
      expect(restored.task.priority, TaskPriority.high);
      expect(restored.task.status, TaskStatus.inProgress);
      expect(restored.task.dueTime, '15:00');
      expect(restored.task.isStarred, isTrue);
      expect(restored.task.subtasks, hasLength(1));
      expect(restored.task.subtasks.first.title, 'Gather numbers');
      expect(restored.task.subtasks.first.isCompleted, isTrue);
    });
  });

  group('Model trashedAt roundtrip', () {
    test('NoteModel persists trashedAt and falls back to updatedAt', () {
      final created = DateTime(2026, 12, 1);
      final trashedAt = DateTime(2026, 12, 15, 8, 0);
      final note = NoteModel(
        id: 'n1',
        title: 'Draft',
        isTrashed: true,
        trashedAt: trashedAt,
        createdAt: created,
        updatedAt: trashedAt,
      );

      final parsed = NoteModel.fromMap(note.toMap('u1'));
      expect(parsed.isTrashed, isTrue);
      expect(parsed.trashedAt, trashedAt);
      expect(parsed.effectiveTrashedAt, trashedAt);
    });

    test('JournalEntryModel persists trashedAt', () {
      final trashedAt = DateTime(2026, 12, 22, 21, 0);
      final entry = JournalEntryModel(
        id: 'j1',
        dateKey: '2026-12-22',
        title: 'Evening reflection',
        isTrashed: true,
        trashedAt: trashedAt,
        createdAt: trashedAt,
        updatedAt: trashedAt,
      );

      final parsed = JournalEntryModel.fromMap(entry.toMap('u1'));
      expect(parsed.isTrashed, isTrue);
      expect(parsed.trashedAt, trashedAt);
      expect(parsed.effectiveTrashedAt, trashedAt);
    });
  });

  group('HabitsController 30-day trash', () {
    test('soft-deletes habit, preserves streak on restore, and auto-purges >30d',
        () async {
      var now = DateTime(2026, 12, 29, 9, 0);
      final store = _InMemoryHabitsStore();
      final controller = HabitsController(
        store: store,
        reminderService: HabitReminderService(
          backend: _FakeHabitReminderBackend(),
        ),
        clock: () => now,
      );

      await controller.initializeIfNeeded(userId: 'user_1');
      final habit = (await controller.createHabit(title: 'Drink Water'))!;
      await controller.toggleOrIncrementHabit(habit.id, now);
      expect(controller.currentStreak(habit.id, referenceDate: now), 1);

      // Move to trash (soft-delete)
      await controller.moveToTrash(habit.id);
      expect(controller.activeHabits, isEmpty);
      expect(controller.trashedHabits, hasLength(1));
      expect(controller.trashedCount, 1);

      // Restore within 30 days -> streak history is still intact!
      await controller.restoreFromTrash(habit.id);
      expect(controller.activeHabits, hasLength(1));
      expect(controller.trashedHabits, isEmpty);
      expect(controller.currentStreak(habit.id, referenceDate: now), 1);

      // Trash again and advance clock 31 days -> auto-purge removes it permanently
      await controller.moveToTrash(habit.id);
      now = now.add(const Duration(days: 31));
      await controller.purgeExpiredTrash(now: now);
      expect(controller.trashedHabits, isEmpty);
      expect(controller.allHabits, isEmpty);
      expect(store.logs, isEmpty);
    });
  });
}
