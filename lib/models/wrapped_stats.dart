import 'package:flutter/foundation.dart';
import 'habit_model.dart';
import 'journal_entry_model.dart';

/// Time period for Hihuu Wrapped recaps.
enum WrappedPeriod {
  weekly,
  monthly;

  String get id => name;
}

/// Archetype awarded based on the user's dominant activity in a period.
enum WrappedArchetype {
  focusMaster,
  habitBuilder,
  taskCrusher,
  reflectiveSoul,
  allRounder,
  starter,
}

/// Daily productivity breakdown inside a wrapped period.
@immutable
class WrappedDailyPoint {
  const WrappedDailyPoint({
    required this.date,
    this.tasksCompleted = 0,
    this.focusMinutes = 0,
    this.habitsCompleted = 0,
    this.journalsWritten = 0,
  });

  final DateTime date;
  final int tasksCompleted;
  final int focusMinutes;
  final int habitsCompleted;
  final int journalsWritten;

  bool get hasActivity =>
      tasksCompleted > 0 ||
      focusMinutes > 0 ||
      habitsCompleted > 0 ||
      journalsWritten > 0;

  /// Weighted activity score used for heatmap intensity & best day detection.
  int get activityScore =>
      (tasksCompleted * 2) +
      (habitsCompleted * 2) +
      (focusMinutes ~/ 15) +
      (journalsWritten * 3);
}

/// Performance summary for a single habit during a wrapped period.
@immutable
class WrappedHabitHighlight {
  const WrappedHabitHighlight({
    required this.habit,
    required this.completedCount,
    required this.scheduledCount,
    required this.currentStreak,
  });

  final HabitModel habit;
  final int completedCount;
  final int scheduledCount;
  final int currentStreak;

  double get completionRate {
    if (scheduledCount <= 0) return completedCount > 0 ? 1.0 : 0.0;
    return (completedCount / scheduledCount).clamp(0.0, 1.0);
  }
}

/// Complete aggregated statistics for a weekly or monthly Hihuu Wrapped recap.
@immutable
class WrappedStats {
  const WrappedStats({
    required this.period,
    required this.startDate,
    required this.endDate,
    required this.prevStartDate,
    required this.prevEndDate,
    required this.completedTasks,
    required this.prevCompletedTasks,
    required this.focusMinutes,
    required this.prevFocusMinutes,
    required this.focusSessions,
    required this.longestSessionMinutes,
    required this.habitCompletions,
    required this.habitScheduled,
    required this.prevHabitCompletionRate,
    required this.habitBreakdown,
    required this.bestStreak,
    required this.journalEntries,
    required this.moodCounts,
    required this.dominantMood,
    required this.topTags,
    required this.notesTouched,
    required this.calendarEvents,
    required this.dailyActivity,
    required this.archetype,
  });

  final WrappedPeriod period;

  /// Inclusive local start date (Monday for weekly, 1st for monthly).
  final DateTime startDate;

  /// Inclusive local end date (Sunday for weekly, last day of month for monthly).
  final DateTime endDate;
  final DateTime prevStartDate;
  final DateTime prevEndDate;

  // Tasks
  final int completedTasks;
  final int prevCompletedTasks;

  // Focus
  final int focusMinutes;
  final int prevFocusMinutes;
  final int focusSessions;
  final int longestSessionMinutes;

  // Habits
  final int habitCompletions;
  final int habitScheduled;
  final double prevHabitCompletionRate;
  final List<WrappedHabitHighlight> habitBreakdown;
  final int bestStreak;

  // Journals
  final int journalEntries;
  final Map<JournalMood, int> moodCounts;
  final JournalMood dominantMood;
  final List<({String tag, int count})> topTags;

  // Notes & Calendar
  final int notesTouched;
  final int calendarEvents;

  // Activity rhythm
  final List<WrappedDailyPoint> dailyActivity;
  final WrappedArchetype archetype;

  int get taskDelta => completedTasks - prevCompletedTasks;
  int get focusDeltaMinutes => focusMinutes - prevFocusMinutes;

  double get habitCompletionRate {
    if (habitScheduled <= 0) return habitCompletions > 0 ? 1.0 : 0.0;
    return (habitCompletions / habitScheduled).clamp(0.0, 1.0);
  }

  /// Percentage-point delta vs previous period (-100 to +100).
  int get habitRateDeltaPercent =>
      ((habitCompletionRate - prevHabitCompletionRate) * 100).round();

  WrappedHabitHighlight? get topHabit =>
      habitBreakdown.isNotEmpty ? habitBreakdown.first : null;

  int get totalDays => dailyActivity.length;

  int get activeDays => dailyActivity.where((d) => d.hasActivity).length;

  double get consistencyRate {
    if (totalDays <= 0) return 0.0;
    return (activeDays / totalDays).clamp(0.0, 1.0);
  }

  WrappedDailyPoint? get mostProductiveDay {
    WrappedDailyPoint? best;
    for (final day in dailyActivity) {
      if (!day.hasActivity) continue;
      if (best == null || day.activityScore > best.activityScore) {
        best = day;
      }
    }
    return best;
  }

  int get maxDailyScore {
    var maxScore = 0;
    for (final day in dailyActivity) {
      if (day.activityScore > maxScore) maxScore = day.activityScore;
    }
    return maxScore;
  }

  bool get hasAnyActivity =>
      completedTasks > 0 ||
      focusMinutes > 0 ||
      habitCompletions > 0 ||
      journalEntries > 0 ||
      notesTouched > 0 ||
      calendarEvents > 0;

  /// Generates a clean plain-text recap suitable for copying or sharing.
  String toShareableText({
    required String periodTitle,
    required String dateRangeLabel,
    required String archetypeLabel,
    required bool isIndonesian,
  }) {
    final hours = focusMinutes ~/ 60;
    final mins = focusMinutes % 60;
    final focusText = hours > 0
        ? (mins > 0 ? '${hours}j ${mins}m' : '${hours}j')
        : '${mins}m';
    final focusTextEn = hours > 0
        ? (mins > 0 ? '${hours}h ${mins}m' : '${hours}h')
        : '${mins}m';
    final habitPct = (habitCompletionRate * 100).round();

    final buffer = StringBuffer();
    buffer.writeln('Hihuu Wrapped — $periodTitle');
    buffer.writeln(dateRangeLabel);
    buffer.writeln('─────────────────');
    buffer.writeln(
      isIndonesian ? 'Gaya: $archetypeLabel' : 'Vibe: $archetypeLabel',
    );
    buffer.writeln(
      isIndonesian
          ? '• Tugas selesai: $completedTasks'
          : '• Tasks completed: $completedTasks',
    );
    buffer.writeln(
      isIndonesian
          ? '• Fokus: $focusText ($focusSessions sesi)'
          : '• Focus: $focusTextEn ($focusSessions sessions)',
    );
    buffer.writeln(
      isIndonesian
          ? '• Habit: $habitPct% ($habitCompletions/$habitScheduled)'
          : '• Habits: $habitPct% ($habitCompletions/$habitScheduled)',
    );
    if (topHabit != null) {
      buffer.writeln(
        isIndonesian
            ? '• Habit terbaik: ${topHabit!.habit.title}'
            : '• Top habit: ${topHabit!.habit.title}',
      );
    }
    buffer.writeln(
      isIndonesian
          ? '• Journal: $journalEntries entri${dominantMood != JournalMood.none ? ' ${dominantMood.emoji}' : ''}'
          : '• Journal: $journalEntries entries${dominantMood != JournalMood.none ? ' ${dominantMood.emoji}' : ''}',
    );
    buffer.writeln(
      isIndonesian
          ? '• Hari aktif: $activeDays/$totalDays hari'
          : '• Active days: $activeDays/$totalDays days',
    );
    buffer.writeln();
    buffer.write('#HihuuWrapped');
    return buffer.toString();
  }
}
