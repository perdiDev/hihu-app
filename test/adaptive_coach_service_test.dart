import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/coach_insight_model.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/services/adaptive_coach_service.dart';

FocusSessionModel _focusSession(
  DateTime completedAt, {
  int minutes = 25,
  FocusTimerMode mode = FocusTimerMode.focus,
  String id = 's',
}) {
  return FocusSessionModel(
    id: id,
    userId: 'u1',
    durationMinutes: minutes,
    mode: mode,
    completedAt: completedAt,
  );
}

HabitModel _habit({
  required String id,
  required String title,
  HabitFrequency frequency = HabitFrequency.daily,
  int weeklyTarget = 0,
  HabitTimeOfDay timeOfDay = HabitTimeOfDay.anytime,
  DateTime? createdAt,
}) {
  final ts = createdAt ?? DateTime(2026, 1, 1);
  return HabitModel(
    id: id,
    userId: 'u1',
    title: title,
    frequency: frequency,
    weeklyTarget: weeklyTarget,
    timeOfDay: timeOfDay,
    createdAt: ts,
    updatedAt: ts,
  );
}

HabitLogModel _log({
  required String habitId,
  required DateTime date,
  bool isCompleted = true,
  int completedCount = 1,
  bool isSkipped = false,
  DateTime? completedAt,
}) {
  final dateKey = HabitLogModel.formatDateKey(date);
  return HabitLogModel(
    id: '${habitId}_$dateKey',
    habitId: habitId,
    userId: 'u1',
    dateKey: dateKey,
    completedCount: completedCount,
    isCompleted: isCompleted,
    isSkipped: isSkipped,
    completedAt: completedAt,
  );
}

void main() {
  group('AdaptiveCoachService.analyzeFocus', () {
    test('returns cold-start report when fewer than 3 focus sessions exist', () {
      final now = DateTime(2026, 12, 30, 10, 0);
      final report = AdaptiveCoachService.analyzeFocus(
        sessions: [
          _focusSession(DateTime(2026, 12, 29, 9, 0), id: '1'),
          _focusSession(
            DateTime(2026, 12, 29, 10, 0),
            mode: FocusTimerMode.shortBreak,
            minutes: 5,
            id: '2',
          ),
        ],
        currentFocusMinutes: 25,
        now: now,
      );

      expect(report.hasEnoughData, isFalse);
      expect(report.totalSessionsAnalyzed, 1);
      expect(report.peakSlot, isNull);
      expect(report.hasDurationSuggestion, isFalse);
    });

    test('identifies peak focus time slot accurately', () {
      final now = DateTime(2026, 12, 30, 20, 0);
      final report = AdaptiveCoachService.analyzeFocus(
        sessions: [
          _focusSession(DateTime(2026, 12, 29, 9, 0), minutes: 25, id: '1'),
          _focusSession(DateTime(2026, 12, 28, 10, 30), minutes: 30, id: '2'),
          _focusSession(DateTime(2026, 12, 27, 22, 0), minutes: 25, id: '3'),
        ],
        currentFocusMinutes: 25,
        now: now,
      );

      expect(report.hasEnoughData, isTrue);
      expect(report.peakSlot?.slot, CoachTimeSlot.morning);
      expect(report.peakSlot?.totalMinutes, 55);
      expect(report.peakSlot?.sessionCount, 2);
    });

    test('suggests shorter ramp-up duration when momentum drops hard', () {
      final now = DateTime(2026, 12, 30, 18, 0);
      final report = AdaptiveCoachService.analyzeFocus(
        sessions: [
          // Previous 7 days: 4 sessions (100 min)
          _focusSession(DateTime(2026, 12, 18, 9, 0), minutes: 25, id: '1'),
          _focusSession(DateTime(2026, 12, 19, 9, 0), minutes: 25, id: '2'),
          _focusSession(DateTime(2026, 12, 20, 9, 0), minutes: 25, id: '3'),
          _focusSession(DateTime(2026, 12, 21, 9, 0), minutes: 25, id: '4'),
          // Last 7 days: 1 session (25 min)
          _focusSession(DateTime(2026, 12, 29, 9, 0), minutes: 25, id: '5'),
        ],
        currentFocusMinutes: 25,
        now: now,
      );

      expect(report.trendDirection, CoachTrendDirection.down);
      expect(report.durationAdviceKind, FocusDurationAdviceKind.rampUpShorter);
      expect(report.suggestedFocusMinutes, 20);
      expect(report.hasDurationSuggestion, isTrue);
    });

    test('suggests longer focus block when output is strong and consistent', () {
      final now = DateTime(2026, 12, 30, 18, 0);
      final sessions = List.generate(
        7,
        (i) => _focusSession(
          DateTime(2026, 12, 24 + i, 9, 0),
          minutes: 25,
          id: 's$i',
        ),
      );
      final report = AdaptiveCoachService.analyzeFocus(
        sessions: sessions,
        currentFocusMinutes: 25,
        now: now,
      );

      expect(report.durationAdviceKind, FocusDurationAdviceKind.extendLonger);
      expect(report.suggestedFocusMinutes, 30);
    });
  });

  group('AdaptiveCoachService.analyzeHabits', () {
    test('flags active streak >= 3 that has not been completed today', () {
      final now = DateTime(2026, 12, 30, 19, 0);
      final habit = _habit(id: 'h1', title: 'Read 20 pages');
      final logs = [
        _log(habitId: 'h1', date: DateTime(2026, 12, 29)),
        _log(habitId: 'h1', date: DateTime(2026, 12, 28)),
        _log(habitId: 'h1', date: DateTime(2026, 12, 27)),
      ];

      final report = AdaptiveCoachService.analyzeHabits(
        habits: [habit],
        logs: logs,
        now: now,
      );

      expect(report.insights, hasLength(1));
      expect(report.insights.first.kind, HabitInsightKind.streakAtRisk);
      expect(report.insights.first.currentStreak, 3);
    });

    test('flags weekly-target habit when remaining target >= days left', () {
      // 2026-12-30 is Wednesday; wait, use Saturday 2026-12-26 (days left = 2: Sat & Sun).
      final now = DateTime(2026, 12, 26, 14, 0);
      final habit = _habit(
        id: 'h2',
        title: 'Workout',
        frequency: HabitFrequency.weeklyTarget,
        weeklyTarget: 3,
      );
      final logs = [
        _log(habitId: 'h2', date: DateTime(2026, 12, 21)), // Mon (1/3 done)
      ];

      final report = AdaptiveCoachService.analyzeHabits(
        habits: [habit],
        logs: logs,
        now: now,
      );

      expect(report.insights, hasLength(1));
      expect(report.insights.first.kind, HabitInsightKind.weeklyTargetAtRisk);
      expect(report.insights.first.weeklyCompleted, 1);
      expect(report.insights.first.weeklyTarget, 3);
      expect(report.insights.first.daysLeftInWeek, 2);
    });

    test('suggests time-slot shift when actual check-ins consistently differ', () {
      final now = DateTime(2026, 12, 30, 10, 0);
      final habit = _habit(
        id: 'h3',
        title: 'Journal',
        timeOfDay: HabitTimeOfDay.morning,
      );
      final logs = [
        // Include today so streakAtRisk doesn't supersede slot shift.
        for (var i = 0; i < 6; i++)
          _log(
            habitId: 'h3',
            date: now.subtract(Duration(days: i)),
            completedAt: DateTime(2026, 12, 30 - i, 21, 30),
          ),
      ];

      final report = AdaptiveCoachService.analyzeHabits(
        habits: [habit],
        logs: logs,
        now: now,
      );

      expect(report.insights, hasLength(1));
      expect(report.insights.first.kind, HabitInsightKind.slotShiftSuggestion);
      expect(report.insights.first.suggestedSlot, HabitTimeOfDay.night);
      expect(report.insights.first.sampleCount, 6);
    });

    test('detects consistency drop over 14-day comparison window', () {
      final now = DateTime(2026, 12, 30, 10, 0);
      final habit = _habit(id: 'h4', title: 'Stretch');
      final logs = [
        // Done today so streakAtRisk isn't triggered (streak = 1).
        _log(habitId: 'h4', date: now),
        // Prior 14 days (14..27 days ago): 10 days completed (~71%).
        for (var i = 14; i < 24; i++)
          _log(habitId: 'h4', date: now.subtract(Duration(days: i))),
      ];

      final report = AdaptiveCoachService.analyzeHabits(
        habits: [habit],
        logs: logs,
        now: now,
      );

      expect(report.insights, hasLength(1));
      expect(report.insights.first.kind, HabitInsightKind.consistencyDrop);
      expect(
        report.insights.first.previousRatePercent >
            report.insights.first.recentRatePercent,
        isTrue,
      );
    });
  });
}
