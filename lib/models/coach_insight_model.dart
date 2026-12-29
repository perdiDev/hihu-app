import 'package:flutter/foundation.dart';
import 'habit_model.dart';

/// Four local-time buckets used for focus and habit rhythm analysis.
enum CoachTimeSlot {
  morning, // 05:00 - 11:59
  afternoon, // 12:00 - 16:59
  evening, // 17:00 - 20:59
  night; // 21:00 - 04:59

  static CoachTimeSlot fromHour(int hour) {
    final h = hour % 24;
    if (h >= 5 && h < 12) return CoachTimeSlot.morning;
    if (h >= 12 && h < 17) return CoachTimeSlot.afternoon;
    if (h >= 17 && h < 21) return CoachTimeSlot.evening;
    return CoachTimeSlot.night;
  }

  /// Maps this analysis slot to the corresponding [HabitTimeOfDay].
  HabitTimeOfDay toHabitTimeOfDay() => switch (this) {
        CoachTimeSlot.morning => HabitTimeOfDay.morning,
        CoachTimeSlot.afternoon => HabitTimeOfDay.afternoon,
        CoachTimeSlot.evening => HabitTimeOfDay.evening,
        CoachTimeSlot.night => HabitTimeOfDay.night,
      };
}

/// Direction of weekly momentum compared to the previous 7-day window.
enum CoachTrendDirection {
  up,
  steady,
  down,
}

/// Reason why the coach is suggesting a specific focus duration.
enum FocusDurationAdviceKind {
  keepSteady,
  rampUpShorter,
  extendLonger,
}

/// Aggregated focus minutes and session count for a single [CoachTimeSlot].
@immutable
class FocusSlotStats {
  const FocusSlotStats({
    required this.slot,
    required this.totalMinutes,
    required this.sessionCount,
  });

  final CoachTimeSlot slot;
  final int totalMinutes;
  final int sessionCount;
}

/// On-device adaptive coaching report for the Focus Timer screen.
@immutable
class FocusCoachReport {
  const FocusCoachReport({
    required this.hasEnoughData,
    required this.totalSessionsAnalyzed,
    required this.peakSlot,
    required this.slotBreakdown,
    required this.currentFocusMinutes,
    required this.suggestedFocusMinutes,
    required this.durationAdviceKind,
    required this.last7DaysMinutes,
    required this.previous7DaysMinutes,
    required this.trendDirection,
    required this.averageSessionMinutes,
  });

  final bool hasEnoughData;
  final int totalSessionsAnalyzed;
  final FocusSlotStats? peakSlot;
  final List<FocusSlotStats> slotBreakdown;
  final int currentFocusMinutes;
  final int suggestedFocusMinutes;
  final FocusDurationAdviceKind durationAdviceKind;
  final int last7DaysMinutes;
  final int previous7DaysMinutes;
  final CoachTrendDirection trendDirection;
  final int averageSessionMinutes;

  /// True when the coach suggests changing the user's current focus duration.
  bool get hasDurationSuggestion =>
      hasEnoughData && suggestedFocusMinutes != currentFocusMinutes;

  /// Percentage delta of last 7 days vs previous 7 days (null if baseline is 0).
  int? get weekOverWeekPercent {
    if (previous7DaysMinutes <= 0) return null;
    final diff = last7DaysMinutes - previous7DaysMinutes;
    return ((diff / previous7DaysMinutes) * 100).round();
  }
}

/// Types of actionable insights produced for Habits.
enum HabitInsightKind {
  /// Scheduled today, not yet completed/skipped, with an active streak >= 3.
  streakAtRisk,

  /// Weekly-target habit still missing check-ins with <= 2 days left in week.
  weeklyTargetAtRisk,

  /// Completion rate in the last 14 days dropped significantly vs prior 14 days.
  consistencyDrop,

  /// Actual check-in time consistently differs from the configured time slot.
  slotShiftSuggestion,
}

/// A single actionable insight for a specific habit.
@immutable
class HabitCoachInsight {
  const HabitCoachInsight({
    required this.kind,
    required this.habit,
    required this.priority,
    this.currentStreak = 0,
    this.weeklyCompleted = 0,
    this.weeklyTarget = 0,
    this.daysLeftInWeek = 0,
    this.recentRatePercent = 0,
    this.previousRatePercent = 0,
    this.suggestedSlot,
    this.sampleCount = 0,
  });

  final HabitInsightKind kind;
  final HabitModel habit;

  /// Higher values surface first (0..100).
  final int priority;

  final int currentStreak;
  final int weeklyCompleted;
  final int weeklyTarget;
  final int daysLeftInWeek;
  final int recentRatePercent;
  final int previousRatePercent;
  final HabitTimeOfDay? suggestedSlot;
  final int sampleCount;
}

/// On-device adaptive coaching report for the Habits screen.
@immutable
class HabitCoachReport {
  const HabitCoachReport({
    required this.hasEnoughData,
    required this.totalLogsAnalyzed,
    required this.insights,
    required this.last7DaysCompletionPercent,
    required this.previous7DaysCompletionPercent,
    required this.trendDirection,
  });

  final bool hasEnoughData;
  final int totalLogsAnalyzed;
  final List<HabitCoachInsight> insights;
  final int last7DaysCompletionPercent;
  final int previous7DaysCompletionPercent;
  final CoachTrendDirection trendDirection;

  bool get hasInsights => insights.isNotEmpty;
  HabitCoachInsight? get topInsight =>
      insights.isEmpty ? null : insights.first;
}
