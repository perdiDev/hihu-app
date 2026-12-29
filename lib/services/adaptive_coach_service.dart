import '../models/coach_insight_model.dart';
import '../models/focus_session_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';

/// Pure, deterministic, 100% offline analytics engine that powers the
/// Adaptive Habit & Focus Coach using existing local SQLite history.
class AdaptiveCoachService {
  AdaptiveCoachService._();

  /// Minimum completed focus sessions required before surfacing personalized
  /// peak-window and duration suggestions.
  static const int minFocusSessions = 3;

  /// Minimum completed habit logs required before surfacing slot-shift
  /// suggestions for a single habit.
  static const int minLogsForSlotShift = 5;

  /// Minimum active streak required before flagging a habit as "at risk".
  static const int minStreakForRiskAlert = 3;

  /// Minimum percentage-point drop over 14 days to trigger a consistency alert.
  static const int minConsistencyDropPoints = 25;

  /// Analyzes local focus session history and produces a [FocusCoachReport].
  static FocusCoachReport analyzeFocus({
    required List<FocusSessionModel> sessions,
    required int currentFocusMinutes,
    required DateTime now,
  }) {
    final focusOnly =
        sessions.where((s) => s.mode == FocusTimerMode.focus).toList();
    final today = _dateOnly(now);
    final last7Start = today.subtract(const Duration(days: 6));
    final prev7Start = today.subtract(const Duration(days: 13));

    final minutesBySlot = <CoachTimeSlot, int>{
      for (final slot in CoachTimeSlot.values) slot: 0,
    };
    final countBySlot = <CoachTimeSlot, int>{
      for (final slot in CoachTimeSlot.values) slot: 0,
    };

    var last7Minutes = 0;
    var last7Count = 0;
    var prev7Minutes = 0;
    var totalMinutes = 0;

    for (final s in focusOnly) {
      final slot = CoachTimeSlot.fromHour(s.completedAt.hour);
      minutesBySlot[slot] = (minutesBySlot[slot] ?? 0) + s.durationMinutes;
      countBySlot[slot] = (countBySlot[slot] ?? 0) + 1;
      totalMinutes += s.durationMinutes;

      final day = _dateOnly(s.completedAt);
      if (!day.isBefore(last7Start) && !day.isAfter(today)) {
        last7Minutes += s.durationMinutes;
        last7Count += 1;
      } else if (!day.isBefore(prev7Start) && day.isBefore(last7Start)) {
        prev7Minutes += s.durationMinutes;
      }
    }

    final slotBreakdown = CoachTimeSlot.values
        .map(
          (slot) => FocusSlotStats(
            slot: slot,
            totalMinutes: minutesBySlot[slot] ?? 0,
            sessionCount: countBySlot[slot] ?? 0,
          ),
        )
        .toList();

    final hasEnoughData = focusOnly.length >= minFocusSessions;
    FocusSlotStats? peakSlot;
    if (hasEnoughData) {
      final sorted = List<FocusSlotStats>.of(slotBreakdown)
        ..sort((a, b) {
          final byMin = b.totalMinutes.compareTo(a.totalMinutes);
          if (byMin != 0) return byMin;
          final byCount = b.sessionCount.compareTo(a.sessionCount);
          if (byCount != 0) return byCount;
          return a.slot.index.compareTo(b.slot.index);
        });
      if (sorted.first.totalMinutes > 0) {
        peakSlot = sorted.first;
      }
    }

    final avgMinutes = focusOnly.isEmpty
        ? currentFocusMinutes
        : (totalMinutes / focusOnly.length).round();

    final trend = _computeTrend(
      recent: last7Minutes,
      previous: prev7Minutes,
      thresholdRatio: 0.15,
    );

    var suggested = currentFocusMinutes;
    var adviceKind = FocusDurationAdviceKind.keepSteady;

    if (hasEnoughData) {
      // If momentum dropped significantly or barely focused this week,
      // gently suggest a shorter ramp-up duration to rebuild flow.
      final droppedHard = prev7Minutes >= 45 &&
          last7Minutes < (prev7Minutes * 0.65).round();
      final lowRecentOutput = last7Count <= 1 && currentFocusMinutes >= 25;

      if ((droppedHard || lowRecentOutput) && currentFocusMinutes > 15) {
        suggested = _stepDownDuration(currentFocusMinutes);
        adviceKind = FocusDurationAdviceKind.rampUpShorter;
      } else if (last7Count >= 6 &&
          last7Minutes >= 150 &&
          trend != CoachTrendDirection.down &&
          currentFocusMinutes < 40) {
        // Strong consistent output -> suggest a slightly deeper block.
        suggested = _stepUpDuration(currentFocusMinutes);
        adviceKind = FocusDurationAdviceKind.extendLonger;
      } else if (currentFocusMinutes != 25 &&
          last7Count >= 3 &&
          trend == CoachTrendDirection.steady) {
        suggested = currentFocusMinutes;
        adviceKind = FocusDurationAdviceKind.keepSteady;
      }
    }

    return FocusCoachReport(
      hasEnoughData: hasEnoughData,
      totalSessionsAnalyzed: focusOnly.length,
      peakSlot: peakSlot,
      slotBreakdown: slotBreakdown,
      currentFocusMinutes: currentFocusMinutes,
      suggestedFocusMinutes: suggested,
      durationAdviceKind: adviceKind,
      last7DaysMinutes: last7Minutes,
      previous7DaysMinutes: prev7Minutes,
      trendDirection: trend,
      averageSessionMinutes: avgMinutes,
    );
  }

  /// Analyzes active habits and their logs to produce a [HabitCoachReport].
  static HabitCoachReport analyzeHabits({
    required List<HabitModel> habits,
    required List<HabitLogModel> logs,
    required DateTime now,
  }) {
    final active =
        habits.where((h) => !h.isArchived && !h.isTrashed).toList();
    final today = _dateOnly(now);

    final logsByHabit = <String, Map<String, HabitLogModel>>{};
    var totalCompletedLogs = 0;

    for (final log in logs) {
      final map = logsByHabit.putIfAbsent(log.habitId, () => {});
      map[log.dateKey] = log;
      if (log.isCompleted || log.completedCount > 0) {
        totalCompletedLogs += 1;
      }
    }

    // 7-day completion rates for overall habit momentum.
    final last7Rate = _overallCompletionPercent(
      habits: active,
      logsByHabit: logsByHabit,
      endDate: today,
      days: 7,
    );
    final prev7Rate = _overallCompletionPercent(
      habits: active,
      logsByHabit: logsByHabit,
      endDate: today.subtract(const Duration(days: 7)),
      days: 7,
    );

    final trend = _computePercentTrend(last7Rate, prev7Rate, minDelta: 10);
    final insights = <HabitCoachInsight>[];

    for (final habit in active) {
      final habitLogs = logsByHabit[habit.id] ?? const {};
      final streak = _currentStreak(habit, habitLogs, today);

      // 1. At-risk streak alert for daily / specificDays habits due today.
      if (habit.frequency != HabitFrequency.weeklyTarget &&
          habit.isScheduledOn(today)) {
        final todayLog = habitLogs[HabitLogModel.formatDateKey(today)];
        final doneToday = _isCompleted(habit, todayLog);
        final skippedToday = todayLog?.isSkipped ?? false;
        if (!doneToday && !skippedToday && streak >= minStreakForRiskAlert) {
          final hourBoost = now.hour >= 17 ? 20 : 0;
          insights.add(
            HabitCoachInsight(
              kind: HabitInsightKind.streakAtRisk,
              habit: habit,
              priority: (60 + streak.clamp(0, 20) + hourBoost).clamp(0, 100),
              currentStreak: streak,
            ),
          );
          continue;
        }
      }

      // 2. Weekly-target habit falling behind with <= 2 days left in ISO week.
      if (habit.frequency == HabitFrequency.weeklyTarget) {
        final target = habit.safeWeeklyTarget;
        final completed = _weeklyCompletedCount(habit, habitLogs, today);
        final daysLeftIncludingToday = 7 - today.weekday + 1;
        final remaining = target - completed;
        if (remaining > 0 && remaining >= daysLeftIncludingToday) {
          insights.add(
            HabitCoachInsight(
              kind: HabitInsightKind.weeklyTargetAtRisk,
              habit: habit,
              priority: 85,
              currentStreak: streak,
              weeklyCompleted: completed,
              weeklyTarget: target,
              daysLeftInWeek: daysLeftIncludingToday,
            ),
          );
          continue;
        }
      }

      // 3. Consistency drop (last 14 days vs prior 14 days).
      final recent14 = _habitCompletionPercent(
        habit: habit,
        habitLogs: habitLogs,
        endDate: today,
        days: 14,
      );
      final prev14 = _habitCompletionPercent(
        habit: habit,
        habitLogs: habitLogs,
        endDate: today.subtract(const Duration(days: 14)),
        days: 14,
      );
      if (recent14.scheduled >= 4 &&
          prev14.scheduled >= 4 &&
          (prev14.percent - recent14.percent) >= minConsistencyDropPoints) {
        insights.add(
          HabitCoachInsight(
            kind: HabitInsightKind.consistencyDrop,
            habit: habit,
            priority: 55 + (prev14.percent - recent14.percent).clamp(0, 20),
            currentStreak: streak,
            recentRatePercent: recent14.percent,
            previousRatePercent: prev14.percent,
          ),
        );
        continue;
      }

      // 4. Smart time-slot shift suggestion based on actual completion hours.
      final shift = _detectSlotShift(habit, habitLogs);
      if (shift != null) {
        insights.add(
          HabitCoachInsight(
            kind: HabitInsightKind.slotShiftSuggestion,
            habit: habit,
            priority: 40,
            suggestedSlot: shift.slot,
            sampleCount: shift.sampleCount,
          ),
        );
      }
    }

    insights.sort((a, b) => b.priority.compareTo(a.priority));

    return HabitCoachReport(
      hasEnoughData: totalCompletedLogs >= 3 || insights.isNotEmpty,
      totalLogsAnalyzed: totalCompletedLogs,
      insights: insights,
      last7DaysCompletionPercent: last7Rate,
      previous7DaysCompletionPercent: prev7Rate,
      trendDirection: trend,
    );
  }

  static ({HabitTimeOfDay slot, int sampleCount})? _detectSlotShift(
    HabitModel habit,
    Map<String, HabitLogModel> habitLogs,
  ) {
    final slotCounts = <CoachTimeSlot, int>{};
    var total = 0;

    for (final log in habitLogs.values) {
      if (!_isCompleted(habit, log)) continue;
      final completedAt = log.completedAt;
      if (completedAt == null) continue;
      final slot = CoachTimeSlot.fromHour(completedAt.hour);
      slotCounts[slot] = (slotCounts[slot] ?? 0) + 1;
      total += 1;
    }

    if (total < minLogsForSlotShift) return null;

    final sorted = slotCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.isEmpty) return null;

    final dominant = sorted.first;
    final ratio = dominant.value / total;
    if (ratio < 0.6) return null;

    final suggested = dominant.key.toHabitTimeOfDay();
    if (suggested == habit.timeOfDay) return null;

    return (slot: suggested, sampleCount: total);
  }

  static int _stepDownDuration(int current) {
    if (current >= 40) return 25;
    if (current >= 25) return 20;
    return 15;
  }

  static int _stepUpDuration(int current) {
    if (current < 20) return 25;
    if (current < 30) return 30;
    if (current < 35) return 35;
    return 40;
  }

  static CoachTrendDirection _computeTrend({
    required int recent,
    required int previous,
    required double thresholdRatio,
  }) {
    if (previous <= 0) {
      return recent > 0 ? CoachTrendDirection.up : CoachTrendDirection.steady;
    }
    final delta = (recent - previous) / previous;
    if (delta >= thresholdRatio) return CoachTrendDirection.up;
    if (delta <= -thresholdRatio) return CoachTrendDirection.down;
    return CoachTrendDirection.steady;
  }

  static CoachTrendDirection _computePercentTrend(
    int recent,
    int previous, {
    required int minDelta,
  }) {
    final diff = recent - previous;
    if (diff >= minDelta) return CoachTrendDirection.up;
    if (diff <= -minDelta) return CoachTrendDirection.down;
    return CoachTrendDirection.steady;
  }

  static bool _isCompleted(HabitModel habit, HabitLogModel? log) {
    if (log == null) return false;
    return log.completedCount >= habit.safeTargetCount || log.isCompleted;
  }

  static int _weeklyCompletedCount(
    HabitModel habit,
    Map<String, HabitLogModel> habitLogs,
    DateTime referenceDate,
  ) {
    final monday =
        referenceDate.subtract(Duration(days: referenceDate.weekday - 1));
    var count = 0;
    for (var i = 0; i < 7; i++) {
      final key = HabitLogModel.formatDateKey(monday.add(Duration(days: i)));
      if (_isCompleted(habit, habitLogs[key])) count += 1;
    }
    return count;
  }

  static int _currentStreak(
    HabitModel habit,
    Map<String, HabitLogModel> habitLogs,
    DateTime today,
  ) {
    if (habit.frequency == HabitFrequency.weeklyTarget) {
      final target = habit.safeWeeklyTarget;
      var weekMonday = today.subtract(Duration(days: today.weekday - 1));
      if (_weeklyCompletedCount(habit, habitLogs, weekMonday) < target) {
        weekMonday = weekMonday.subtract(const Duration(days: 7));
      }
      var streak = 0;
      for (var i = 0; i < 52; i++) {
        if (_weeklyCompletedCount(habit, habitLogs, weekMonday) >= target) {
          streak += 1;
          weekMonday = weekMonday.subtract(const Duration(days: 7));
        } else {
          break;
        }
      }
      return streak;
    }

    var cursor = today;
    final todayLog = habitLogs[HabitLogModel.formatDateKey(cursor)];
    if (habit.isScheduledOn(cursor) &&
        !_isCompleted(habit, todayLog) &&
        !(todayLog?.isSkipped ?? false)) {
      cursor = cursor.subtract(const Duration(days: 1));
    }

    var streak = 0;
    for (var i = 0; i < 366; i++) {
      final log = habitLogs[HabitLogModel.formatDateKey(cursor)];
      if (!habit.isScheduledOn(cursor) || (log?.isSkipped ?? false)) {
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (_isCompleted(habit, log)) {
        streak += 1;
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  static ({int completed, int scheduled, int percent}) _habitCompletionPercent({
    required HabitModel habit,
    required Map<String, HabitLogModel> habitLogs,
    required DateTime endDate,
    required int days,
  }) {
    var scheduled = 0;
    var completed = 0;
    final createdDay = _dateOnly(habit.createdAt);

    for (var i = 0; i < days; i++) {
      final day = endDate.subtract(Duration(days: i));
      if (day.isBefore(createdDay)) continue;
      if (!habit.isScheduledOn(day)) continue;
      final log = habitLogs[HabitLogModel.formatDateKey(day)];
      if (log?.isSkipped ?? false) continue;
      scheduled += 1;
      if (_isCompleted(habit, log)) completed += 1;
    }

    final percent =
        scheduled == 0 ? 0 : ((completed / scheduled) * 100).round();
    return (completed: completed, scheduled: scheduled, percent: percent);
  }

  static int _overallCompletionPercent({
    required List<HabitModel> habits,
    required Map<String, Map<String, HabitLogModel>> logsByHabit,
    required DateTime endDate,
    required int days,
  }) {
    var totalScheduled = 0;
    var totalCompleted = 0;
    for (final habit in habits) {
      final stats = _habitCompletionPercent(
        habit: habit,
        habitLogs: logsByHabit[habit.id] ?? const {},
        endDate: endDate,
        days: days,
      );
      totalScheduled += stats.scheduled;
      totalCompleted += stats.completed;
    }
    if (totalScheduled == 0) return 0;
    return ((totalCompleted / totalScheduled) * 100).round();
  }

  static DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}
