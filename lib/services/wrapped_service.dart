import '../models/calendar_event_model.dart';
import '../models/focus_session_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/journal_entry_model.dart';
import '../models/note_model.dart';
import '../models/wrapped_stats.dart';
import '../utils/week_utils.dart';
import 'app_database.dart';

/// Raw local data snapshot passed into [WrappedService.computeStats].
class WrappedRawData {
  const WrappedRawData({
    this.completedTaskTimestamps = const [],
    this.focusSessions = const [],
    this.habits = const [],
    this.habitLogs = const [],
    this.journals = const [],
    this.notes = const [],
    this.calendarEvents = const [],
  });

  final List<DateTime> completedTaskTimestamps;
  final List<FocusSessionModel> focusSessions;
  final List<HabitModel> habits;
  final List<HabitLogModel> habitLogs;
  final List<JournalEntryModel> journals;
  final List<NoteModel> notes;
  final List<CalendarEventModel> calendarEvents;
}

/// Storage abstraction so unit tests can run without SQLite FFI.
abstract class WrappedDataSource {
  Future<WrappedRawData> loadRange({
    required String userId,
    required DateTime since,
    required DateTime untilExclusive,
  });
}

class _AppDatabaseWrappedDataSource implements WrappedDataSource {
  _AppDatabaseWrappedDataSource(this._db);
  final AppDatabase _db;

  @override
  Future<WrappedRawData> loadRange({
    required String userId,
    required DateTime since,
    required DateTime untilExclusive,
  }) async {
    final sinceDateKey = HabitLogModel.formatDateKey(since);
    final results = await Future.wait([
      _db.getCompletedTaskTimestampsSince(userId, since),
      _db.getFocusSessionsSince(userId, since),
      _db.getHabits(userId),
      _db.getHabitLogs(userId, sinceDateKey: sinceDateKey),
      _db.getJournals(userId),
      _db.getNotes(userId),
      _db.getEventsInRange(userId, timeMin: since, timeMax: untilExclusive),
    ]);

    return WrappedRawData(
      completedTaskTimestamps: results[0] as List<DateTime>,
      focusSessions: results[1] as List<FocusSessionModel>,
      habits: results[2] as List<HabitModel>,
      habitLogs: results[3] as List<HabitLogModel>,
      journals: results[4] as List<JournalEntryModel>,
      notes: results[5] as List<NoteModel>,
      calendarEvents: results[6] as List<CalendarEventModel>,
    );
  }
}

/// Aggregates local productivity data into weekly or monthly [WrappedStats].
class WrappedService {
  WrappedService({
    AppDatabase? database,
    WrappedDataSource? dataSource,
  }) : _dataSource = dataSource ??
            _AppDatabaseWrappedDataSource(database ?? AppDatabase.instance);

  final WrappedDataSource _dataSource;

  /// Returns inclusive local `(start, end)` bounds for the requested period.
  static ({DateTime start, DateTime end}) periodBounds({
    required WrappedPeriod period,
    required DateTime anchor,
  }) {
    final d = dateOnly(anchor);
    if (period == WrappedPeriod.weekly) {
      final start = d.subtract(Duration(days: d.weekday - DateTime.monday));
      final end = start.add(const Duration(days: 6));
      return (start: start, end: end);
    }
    final start = DateTime(d.year, d.month, 1);
    final end = DateTime(d.year, d.month + 1, 0);
    return (start: start, end: end);
  }

  /// Steps the period anchor forward or backward by [delta] weeks/months.
  static DateTime shiftAnchor({
    required WrappedPeriod period,
    required DateTime anchor,
    required int delta,
  }) {
    final d = dateOnly(anchor);
    if (period == WrappedPeriod.weekly) {
      return d.add(Duration(days: delta * 7));
    }
    return DateTime(d.year, d.month + delta, 1);
  }

  /// Returns true if [anchor]'s period is strictly after [now]'s current period.
  static bool isFuturePeriod({
    required WrappedPeriod period,
    required DateTime anchor,
    DateTime? now,
  }) {
    final currentBounds = periodBounds(
      period: period,
      anchor: now ?? DateTime.now(),
    );
    final targetBounds = periodBounds(period: period, anchor: anchor);
    return targetBounds.start.isAfter(currentBounds.start);
  }

  Future<WrappedStats> buildStats({
    required String userId,
    required WrappedPeriod period,
    required DateTime anchor,
  }) async {
    final current = periodBounds(period: period, anchor: anchor);
    final prevAnchor = shiftAnchor(period: period, anchor: anchor, delta: -1);
    final prev = periodBounds(period: period, anchor: prevAnchor);

    final untilExclusive = DateTime(
      current.end.year,
      current.end.month,
      current.end.day + 1,
    );

    final raw = await _dataSource.loadRange(
      userId: userId,
      since: prev.start,
      untilExclusive: untilExclusive,
    );

    return computeStats(
      raw: raw,
      period: period,
      startDate: current.start,
      endDate: current.end,
      prevStartDate: prev.start,
      prevEndDate: prev.end,
    );
  }

  /// Pure computation helper (easy to unit test with synthetic data).
  static WrappedStats computeStats({
    required WrappedRawData raw,
    required WrappedPeriod period,
    required DateTime startDate,
    required DateTime endDate,
    required DateTime prevStartDate,
    required DateTime prevEndDate,
  }) {
    final start = dateOnly(startDate);
    final end = dateOnly(endDate);
    final prevStart = dateOnly(prevStartDate);
    final prevEnd = dateOnly(prevEndDate);

    bool inRange(DateTime dt, DateTime rStart, DateTime rEnd) {
      final d = dateOnly(dt);
      return !d.isBefore(rStart) && !d.isAfter(rEnd);
    }

    final totalDays =
        DateTime.utc(end.year, end.month, end.day)
            .difference(DateTime.utc(start.year, start.month, start.day))
            .inDays +
        1;
    final days = List<DateTime>.generate(
      totalDays,
      (i) => DateTime(start.year, start.month, start.day + i),
    );

    final tasksByKey = <String, int>{};
    var completedTasks = 0;
    var prevCompletedTasks = 0;
    for (final ts in raw.completedTaskTimestamps) {
      final d = dateOnly(ts);
      if (inRange(d, start, end)) {
        completedTasks += 1;
        final key = HabitLogModel.formatDateKey(d);
        tasksByKey[key] = (tasksByKey[key] ?? 0) + 1;
      } else if (inRange(d, prevStart, prevEnd)) {
        prevCompletedTasks += 1;
      }
    }

    final focusMinutesByKey = <String, int>{};
    var focusMinutes = 0;
    var prevFocusMinutes = 0;
    var focusSessions = 0;
    var longestSessionMinutes = 0;
    for (final s in raw.focusSessions) {
      if (s.mode != FocusTimerMode.focus) continue;
      final d = dateOnly(s.completedAt);
      if (inRange(d, start, end)) {
        focusMinutes += s.durationMinutes;
        focusSessions += 1;
        if (s.durationMinutes > longestSessionMinutes) {
          longestSessionMinutes = s.durationMinutes;
        }
        final key = HabitLogModel.formatDateKey(d);
        focusMinutesByKey[key] =
            (focusMinutesByKey[key] ?? 0) + s.durationMinutes;
      } else if (inRange(d, prevStart, prevEnd)) {
        prevFocusMinutes += s.durationMinutes;
      }
    }

    // Index habit logs by "$habitId|$dateKey"
    final logsByKey = <String, HabitLogModel>{};
    for (final log in raw.habitLogs) {
      logsByKey['${log.habitId}|${log.dateKey}'] = log;
    }

    final activeHabits = raw.habits.where((h) => !h.isArchived).toList();
    final habitsByKey = <String, int>{};
    final habitBreakdown = <WrappedHabitHighlight>[];
    var totalHabitCompletions = 0;
    var totalHabitScheduled = 0;
    var bestStreak = 0;

    bool isHabitDone(HabitModel habit, String dateKey) {
      final log = logsByKey['${habit.id}|$dateKey'];
      if (log == null) return false;
      return log.isCompleted || log.completedCount >= habit.safeTargetCount;
    }

    int computeStreakUpTo(HabitModel habit, DateTime refEnd) {
      final today = dateOnly(DateTime.now());
      final effectiveEnd = refEnd.isAfter(today) ? today : refEnd;
      var streak = 0;
      var cursor = effectiveEnd;
      for (var i = 0; i < 60; i++) {
        final key = HabitLogModel.formatDateKey(cursor);
        final log = logsByKey['${habit.id}|$key'];
        if (log?.isSkipped == true || !habit.isScheduledOn(cursor)) {
          cursor = cursor.subtract(const Duration(days: 1));
          continue;
        }
        if (isHabitDone(habit, key)) {
          streak += 1;
          cursor = cursor.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }
      return streak;
    }

    for (final habit in activeHabits) {
      var completed = 0;
      var scheduled = 0;
      for (final day in days) {
        final key = HabitLogModel.formatDateKey(day);
        final log = logsByKey['${habit.id}|$key'];
        final isScheduled = habit.frequency == HabitFrequency.weeklyTarget
            ? true
            : habit.isScheduledOn(day);
        if (habit.frequency != HabitFrequency.weeklyTarget &&
            isScheduled &&
            log?.isSkipped != true) {
          scheduled += 1;
        }
        if (isHabitDone(habit, key)) {
          completed += 1;
          habitsByKey[key] = (habitsByKey[key] ?? 0) + 1;
        }
      }
      if (habit.frequency == HabitFrequency.weeklyTarget) {
        final weeks = (totalDays / 7).ceil().clamp(1, 6);
        scheduled = (habit.safeWeeklyTarget * weeks).clamp(1, totalDays);
      }

      totalHabitCompletions += completed;
      totalHabitScheduled += scheduled;
      final streak = computeStreakUpTo(habit, end);
      if (streak > bestStreak) bestStreak = streak;

      habitBreakdown.add(
        WrappedHabitHighlight(
          habit: habit,
          completedCount: completed,
          scheduledCount: scheduled,
          currentStreak: streak,
        ),
      );
    }

    habitBreakdown.sort((a, b) {
      final rateCmp = b.completionRate.compareTo(a.completionRate);
      if (rateCmp != 0) return rateCmp;
      return b.completedCount.compareTo(a.completedCount);
    });

    // Previous period habit completion rate
    final prevTotalDays =
        DateTime.utc(prevEnd.year, prevEnd.month, prevEnd.day)
            .difference(DateTime.utc(prevStart.year, prevStart.month, prevStart.day))
            .inDays +
        1;
    var prevCompleted = 0;
    var prevScheduled = 0;
    for (final habit in activeHabits) {
      for (var i = 0; i < prevTotalDays; i++) {
        final day = DateTime(prevStart.year, prevStart.month, prevStart.day + i);
        final key = HabitLogModel.formatDateKey(day);
        final log = logsByKey['${habit.id}|$key'];
        if (habit.frequency != HabitFrequency.weeklyTarget &&
            habit.isScheduledOn(day) &&
            log?.isSkipped != true) {
          prevScheduled += 1;
        }
        if (isHabitDone(habit, key)) {
          prevCompleted += 1;
        }
      }
      if (habit.frequency == HabitFrequency.weeklyTarget) {
        final weeks = (prevTotalDays / 7).ceil().clamp(1, 6);
        prevScheduled += (habit.safeWeeklyTarget * weeks).clamp(1, prevTotalDays);
      }
    }
    final prevHabitCompletionRate = prevScheduled <= 0
        ? (prevCompleted > 0 ? 1.0 : 0.0)
        : (prevCompleted / prevScheduled).clamp(0.0, 1.0);

    // Journals, moods & tags
    final journalsByKey = <String, int>{};
    final moodCounts = <JournalMood, int>{};
    final tagCounts = <String, int>{};
    var journalEntries = 0;
    for (final entry in raw.journals) {
      if (entry.isTrashed) continue;
      final d = entry.date;
      if (!inRange(d, start, end)) continue;
      journalEntries += 1;
      final key = HabitLogModel.formatDateKey(d);
      journalsByKey[key] = (journalsByKey[key] ?? 0) + 1;
      if (entry.mood != JournalMood.none) {
        moodCounts[entry.mood] = (moodCounts[entry.mood] ?? 0) + 1;
      }
      for (final tag in entry.tags) {
        final normalized = tag.trim().toLowerCase();
        if (normalized.isEmpty) continue;
        tagCounts[normalized] = (tagCounts[normalized] ?? 0) + 1;
      }
    }

    var dominantMood = JournalMood.none;
    var dominantMoodCount = 0;
    moodCounts.forEach((mood, count) {
      if (count > dominantMoodCount) {
        dominantMood = mood;
        dominantMoodCount = count;
      }
    });

    final topTags = tagCounts.entries
        .map((e) => (tag: e.key, count: e.value))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    // Notes created or updated inside the period (unlocked & not trashed)
    var notesTouched = 0;
    for (final note in raw.notes) {
      if (note.isTrashed) continue;
      if (inRange(note.createdAt, start, end) ||
          inRange(note.updatedAt, start, end)) {
        notesTouched += 1;
      }
    }

    // Calendar events overlapping the period
    var calendarEvents = 0;
    for (final ev in raw.calendarEvents) {
      final evStart = dateOnly(ev.start);
      final evEnd = dateOnly(ev.end);
      final overlaps = !evEnd.isBefore(start) && !evStart.isAfter(end);
      if (overlaps) calendarEvents += 1;
    }

    final dailyActivity = days.map((day) {
      final key = HabitLogModel.formatDateKey(day);
      return WrappedDailyPoint(
        date: day,
        tasksCompleted: tasksByKey[key] ?? 0,
        focusMinutes: focusMinutesByKey[key] ?? 0,
        habitsCompleted: habitsByKey[key] ?? 0,
        journalsWritten: journalsByKey[key] ?? 0,
      );
    }).toList();

    final archetype = _resolveArchetype(
      period: period,
      completedTasks: completedTasks,
      focusMinutes: focusMinutes,
      habitCompletions: totalHabitCompletions,
      habitRate: totalHabitScheduled <= 0
          ? 0.0
          : totalHabitCompletions / totalHabitScheduled,
      journalEntries: journalEntries,
    );

    return WrappedStats(
      period: period,
      startDate: start,
      endDate: end,
      prevStartDate: prevStart,
      prevEndDate: prevEnd,
      completedTasks: completedTasks,
      prevCompletedTasks: prevCompletedTasks,
      focusMinutes: focusMinutes,
      prevFocusMinutes: prevFocusMinutes,
      focusSessions: focusSessions,
      longestSessionMinutes: longestSessionMinutes,
      habitCompletions: totalHabitCompletions,
      habitScheduled: totalHabitScheduled,
      prevHabitCompletionRate: prevHabitCompletionRate,
      habitBreakdown: habitBreakdown,
      bestStreak: bestStreak,
      journalEntries: journalEntries,
      moodCounts: moodCounts,
      dominantMood: dominantMood,
      topTags: topTags.take(5).toList(),
      notesTouched: notesTouched,
      calendarEvents: calendarEvents,
      dailyActivity: dailyActivity,
      archetype: archetype,
    );
  }

  static WrappedArchetype _resolveArchetype({
    required WrappedPeriod period,
    required int completedTasks,
    required int focusMinutes,
    required int habitCompletions,
    required double habitRate,
    required int journalEntries,
  }) {
    final totalSignal =
        completedTasks + (focusMinutes ~/ 25) + habitCompletions + journalEntries;
    if (totalSignal == 0) return WrappedArchetype.starter;

    final multiplier = period == WrappedPeriod.monthly ? 3 : 1;
    final focusScore = focusMinutes / (60 * multiplier);
    final habitScore = (habitCompletions / (5 * multiplier)) + habitRate;
    final taskScore = completedTasks / (5 * multiplier);
    final journalScore = journalEntries / (2 * multiplier);

    final scores = [
      (WrappedArchetype.focusMaster, focusScore),
      (WrappedArchetype.habitBuilder, habitScore),
      (WrappedArchetype.taskCrusher, taskScore),
      (WrappedArchetype.reflectiveSoul, journalScore),
    ]..sort((a, b) => b.$2.compareTo(a.$2));

    // If user is balanced across multiple pillars, celebrate them as All-Rounder.
    if (scores[0].$2 > 0.6 &&
        scores[1].$2 >= scores[0].$2 * 0.72 &&
        scores[2].$2 >= scores[0].$2 * 0.45) {
      return WrappedArchetype.allRounder;
    }

    return scores.first.$1;
  }
}
