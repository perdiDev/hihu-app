import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/calendar_event_model.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/models/journal_entry_model.dart';
import 'package:hihuu/models/note_model.dart';
import 'package:hihuu/models/wrapped_stats.dart';
import 'package:hihuu/services/wrapped_service.dart';

void main() {
  group('WrappedService.periodBounds', () {
    test('computes Monday-Sunday bounds for weekly period', () {
      // Wednesday, 2026-12-23
      final bounds = WrappedService.periodBounds(
        period: WrappedPeriod.weekly,
        anchor: DateTime(2026, 12, 23),
      );
      expect(bounds.start, DateTime(2026, 12, 21));
      expect(bounds.end, DateTime(2026, 12, 27));
    });

    test('computes first-to-last day bounds for monthly period', () {
      final bounds = WrappedService.periodBounds(
        period: WrappedPeriod.monthly,
        anchor: DateTime(2026, 2, 14),
      );
      expect(bounds.start, DateTime(2026, 2, 1));
      expect(bounds.end, DateTime(2026, 2, 28));
    });

    test('detects future periods accurately', () {
      final now = DateTime(2026, 12, 29);
      expect(
        WrappedService.isFuturePeriod(
          period: WrappedPeriod.weekly,
          anchor: DateTime(2027, 1, 5),
          now: now,
        ),
        isTrue,
      );
      expect(
        WrappedService.isFuturePeriod(
          period: WrappedPeriod.weekly,
          anchor: DateTime(2026, 12, 29),
          now: now,
        ),
        isFalse,
      );
    });
  });

  group('WrappedService.computeStats', () {
    test('returns starter archetype and no activity when empty', () {
      final stats = WrappedService.computeStats(
        raw: const WrappedRawData(),
        period: WrappedPeriod.weekly,
        startDate: DateTime(2026, 12, 21),
        endDate: DateTime(2026, 12, 27),
        prevStartDate: DateTime(2026, 12, 14),
        prevEndDate: DateTime(2026, 12, 20),
      );

      expect(stats.hasAnyActivity, isFalse);
      expect(stats.archetype, WrappedArchetype.starter);
      expect(stats.activeDays, 0);
      expect(stats.totalDays, 7);
      expect(stats.dominantMood, JournalMood.none);
      expect(stats.mostProductiveDay, isNull);
    });

    test('aggregates tasks, focus, habits, journals, notes, and deltas', () {
      final habit = HabitModel(
        id: 'h1',
        userId: 'u1',
        title: 'Minum air',
        createdAt: DateTime(2026, 12, 1),
        updatedAt: DateTime(2026, 12, 1),
      );

      final raw = WrappedRawData(
        completedTaskTimestamps: [
          DateTime(2026, 12, 21, 9),
          DateTime(2026, 12, 21, 14),
          DateTime(2026, 12, 22, 11),
          // Previous week
          DateTime(2026, 12, 15, 10),
        ],
        focusSessions: [
          FocusSessionModel(
            id: 'f1',
            userId: 'u1',
            durationMinutes: 50,
            mode: FocusTimerMode.focus,
            completedAt: DateTime(2026, 12, 21, 10),
          ),
          FocusSessionModel(
            id: 'f2',
            userId: 'u1',
            durationMinutes: 25,
            mode: FocusTimerMode.focus,
            completedAt: DateTime(2026, 12, 23, 15),
          ),
          // Short break should not count
          FocusSessionModel(
            id: 'b1',
            userId: 'u1',
            durationMinutes: 5,
            mode: FocusTimerMode.shortBreak,
            completedAt: DateTime(2026, 12, 23, 16),
          ),
          // Previous week
          FocusSessionModel(
            id: 'fp',
            userId: 'u1',
            durationMinutes: 25,
            mode: FocusTimerMode.focus,
            completedAt: DateTime(2026, 12, 16, 10),
          ),
        ],
        habits: [habit],
        habitLogs: const [
          HabitLogModel(
            id: 'l1',
            habitId: 'h1',
            userId: 'u1',
            dateKey: '2026-12-21',
            completedCount: 1,
            isCompleted: true,
          ),
          HabitLogModel(
            id: 'l2',
            habitId: 'h1',
            userId: 'u1',
            dateKey: '2026-12-22',
            completedCount: 1,
            isCompleted: true,
          ),
          HabitLogModel(
            id: 'l3',
            habitId: 'h1',
            userId: 'u1',
            dateKey: '2026-12-23',
            completedCount: 1,
            isCompleted: true,
          ),
        ],
        journals: [
          JournalEntryModel(
            id: 'j1',
            dateKey: '2026-12-21',
            mood: JournalMood.great,
            tags: const ['Syukur', 'Kerja'],
            createdAt: DateTime(2026, 12, 21, 20),
            updatedAt: DateTime(2026, 12, 21, 20),
          ),
          JournalEntryModel(
            id: 'j2',
            dateKey: '2026-12-24',
            mood: JournalMood.great,
            tags: const ['syukur'],
            createdAt: DateTime(2026, 12, 24, 21),
            updatedAt: DateTime(2026, 12, 24, 21),
          ),
          JournalEntryModel(
            id: 'j3',
            dateKey: '2026-12-25',
            mood: JournalMood.good,
            isTrashed: true, // Ignored
            createdAt: DateTime(2026, 12, 25, 21),
            updatedAt: DateTime(2026, 12, 25, 21),
          ),
        ],
        notes: [
          NoteModel(
            id: 'n1',
            title: 'Ideas',
            content: 'Wrapped feature',
            createdAt: DateTime(2026, 12, 22),
            updatedAt: DateTime(2026, 12, 22),
          ),
        ],
        calendarEvents: [
          CalendarEventModel(
            id: 'e1',
            calendarId: 'primary',
            title: 'Weekly sync',
            start: DateTime(2026, 12, 22, 10),
            end: DateTime(2026, 12, 22, 11),
            isAllDay: false,
          ),
        ],
      );

      final stats = WrappedService.computeStats(
        raw: raw,
        period: WrappedPeriod.weekly,
        startDate: DateTime(2026, 12, 21),
        endDate: DateTime(2026, 12, 27),
        prevStartDate: DateTime(2026, 12, 14),
        prevEndDate: DateTime(2026, 12, 20),
      );

      expect(stats.hasAnyActivity, isTrue);
      expect(stats.completedTasks, 3);
      expect(stats.taskDelta, 2);
      expect(stats.focusMinutes, 75);
      expect(stats.focusDeltaMinutes, 50);
      expect(stats.focusSessions, 2);
      expect(stats.longestSessionMinutes, 50);
      expect(stats.habitCompletions, 3);
      expect(stats.habitScheduled, 7);
      expect(stats.topHabit?.habit.title, 'Minum air');
      expect(stats.journalEntries, 2);
      expect(stats.dominantMood, JournalMood.great);
      expect(stats.topTags.first.tag, 'syukur');
      expect(stats.topTags.first.count, 2);
      expect(stats.notesTouched, 1);
      expect(stats.calendarEvents, 1);
      expect(stats.activeDays, 4);
      expect(stats.mostProductiveDay?.date, DateTime(2026, 12, 21));
    });
  });
}
