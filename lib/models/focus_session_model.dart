import 'package:flutter/foundation.dart';

enum FocusTimerMode {
  focus,
  shortBreak,
  longBreak;

  String get label => switch (this) {
        FocusTimerMode.focus => 'Focus',
        FocusTimerMode.shortBreak => 'Short Break',
        FocusTimerMode.longBreak => 'Long Break',
      };

  int get defaultMinutes => switch (this) {
        FocusTimerMode.focus => 25,
        FocusTimerMode.shortBreak => 5,
        FocusTimerMode.longBreak => 15,
      };
}

@immutable
class FocusSessionModel {
  const FocusSessionModel({
    required this.id,
    required this.userId,
    required this.durationMinutes,
    required this.mode,
    required this.completedAt,
    this.taskId,
    this.taskTitle,
  });

  final String id;
  final String userId;
  final String? taskId;
  final String? taskTitle;
  final int durationMinutes;
  final FocusTimerMode mode;
  final DateTime completedAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'user_id': userId,
        'task_id': taskId,
        'task_title': taskTitle,
        'duration_minutes': durationMinutes,
        'mode': mode.name,
        'completed_at': completedAt.toIso8601String(),
      };

  factory FocusSessionModel.fromMap(Map<String, Object?> map) {
    final modeName = map['mode'] as String? ?? 'focus';
    final mode = FocusTimerMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => FocusTimerMode.focus,
    );
    return FocusSessionModel(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      taskId: map['task_id'] as String?,
      taskTitle: map['task_title'] as String?,
      durationMinutes: (map['duration_minutes'] as int?) ?? 25,
      mode: mode,
      completedAt: DateTime.tryParse(map['completed_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

@immutable
class DailyProductivityPoint {
  const DailyProductivityPoint({
    required this.date,
    required this.completedTasks,
    required this.focusMinutes,
  });

  final DateTime date;
  final int completedTasks;
  final int focusMinutes;

  bool get hasActivity => completedTasks > 0 || focusMinutes > 0;
}

@immutable
class ProductivityStats {
  const ProductivityStats({
    required this.currentStreakDays,
    required this.bestStreakDays,
    required this.todayCompletedTasks,
    required this.todayFocusMinutes,
    required this.weekCompletedTasks,
    required this.weekFocusMinutes,
    required this.last7Days,
    required this.recentSessions,
  });

  static const empty = ProductivityStats(
    currentStreakDays: 0,
    bestStreakDays: 0,
    todayCompletedTasks: 0,
    todayFocusMinutes: 0,
    weekCompletedTasks: 0,
    weekFocusMinutes: 0,
    last7Days: [],
    recentSessions: [],
  );

  final int currentStreakDays;
  final int bestStreakDays;
  final int todayCompletedTasks;
  final int todayFocusMinutes;
  final int weekCompletedTasks;
  final int weekFocusMinutes;
  final List<DailyProductivityPoint> last7Days;
  final List<FocusSessionModel> recentSessions;
}
