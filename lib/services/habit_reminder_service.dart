import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/habit_model.dart';

class ScheduledHabitReminder {
  const ScheduledHabitReminder({
    required this.habitId,
    required this.title,
    required this.body,
    required this.hour,
    required this.minute,
    required this.daysOfWeek,
    required this.triggerAt,
    required this.colorHex,
  });

  final String habitId;
  final String title;
  final String body;
  final int hour;
  final int minute;

  /// ISO weekdays: 1 = Monday .. 7 = Sunday.
  final List<int> daysOfWeek;
  final DateTime triggerAt;
  final String colorHex;

  Map<String, Object?> toMap() => {
        'habitId': habitId,
        'title': title,
        'body': body,
        'hour': hour,
        'minute': minute,
        'daysOfWeek': daysOfWeek,
        'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
        'colorHex': colorHex,
      };
}

/// Platform abstraction for scheduling OS habit reminders.
abstract class HabitReminderBackend {
  Future<int> reconcileReminders(List<ScheduledHabitReminder> reminders);
  Future<void> cancelAll();
  Future<List<String>> drainPendingDoneHabitIds();
}

/// Android `MethodChannel` implementation backed by `HabitReminderScheduler.kt`.
class MethodChannelHabitReminderBackend implements HabitReminderBackend {
  MethodChannelHabitReminderBackend({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel(_channelName);

  static const String _channelName = 'com.perdidev.hihuu/habit_reminders';
  final MethodChannel _channel;

  bool get _isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<int> reconcileReminders(List<ScheduledHabitReminder> reminders) async {
    if (!_isSupported) return reminders.length;
    try {
      final count = await _channel.invokeMethod<int>(
        'reconcileReminders',
        {'reminders': reminders.map((r) => r.toMap()).toList()},
      );
      return count ?? reminders.length;
    } on PlatformException {
      return 0;
    } on MissingPluginException {
      return 0;
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_isSupported) return;
    try {
      await _channel.invokeMethod<void>('cancelAll');
    } on PlatformException {
      // Ignore transient platform failures.
    } on MissingPluginException {
      // Ignore in tests/non-Android hosts.
    }
  }

  @override
  Future<List<String>> drainPendingDoneHabitIds() async {
    if (!_isSupported) return const [];
    try {
      final raw = await _channel
          .invokeListMethod<dynamic>('drainPendingDoneHabitIds');
      if (raw == null || raw.isEmpty) return const [];
      return raw.whereType<String>().where((id) => id.isNotEmpty).toList();
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }
}

/// Computes and reconciles recurring daily/weekday OS notifications for habits.
class HabitReminderService {
  HabitReminderService({HabitReminderBackend? backend})
      : _backend = backend ?? MethodChannelHabitReminderBackend();

  final HabitReminderBackend _backend;

  /// Parses an `HH:mm` reminder string into `(hour, minute)`, or `null` if invalid.
  static ({int hour, int minute})? parseTime(String? raw) {
    if (raw == null) return null;
    final trimmed = raw.trim();
    final parts = trimmed.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (hour: h, minute: m);
  }

  /// Computes the next strictly-future trigger [DateTime] matching [daysOfWeek]
  /// (ISO 1..7) and [hour]:[minute] relative to [now].
  static DateTime? computeNextTrigger({
    required int hour,
    required int minute,
    required List<int> daysOfWeek,
    required DateTime now,
  }) {
    final validDays =
        daysOfWeek.where((d) => d >= 1 && d <= 7).toSet();
    if (validDays.isEmpty) return null;

    for (var offset = 0; offset <= 7; offset++) {
      final candidate = DateTime(
        now.year,
        now.month,
        now.day + offset,
        hour,
        minute,
      );
      if (validDays.contains(candidate.weekday) && candidate.isAfter(now)) {
        return candidate;
      }
    }
    return null;
  }

  /// Builds the sorted list of active [ScheduledHabitReminder] entries.
  static List<ScheduledHabitReminder> buildSchedule({
    required List<HabitModel> habits,
    DateTime? now,
  }) {
    final ref = now ?? DateTime.now();
    final reminders = <ScheduledHabitReminder>[];

    for (final habit in habits) {
      if (habit.isArchived) continue;
      final parsed = parseTime(habit.reminderTime);
      if (parsed == null) continue;

      final days = habit.frequency == HabitFrequency.specificDays
          ? (habit.targetDays.isEmpty
              ? const [1, 2, 3, 4, 5, 6, 7]
              : habit.targetDays)
          : const [1, 2, 3, 4, 5, 6, 7];

      final nextTrigger = computeNextTrigger(
        hour: parsed.hour,
        minute: parsed.minute,
        daysOfWeek: days,
        now: ref,
      );
      if (nextTrigger == null) continue;

      final body = habit.description.trim().isNotEmpty
          ? habit.description.trim()
          : (habit.safeTargetCount > 1
              ? 'Target: ${habit.safeTargetCount}x'
              : 'Time for your habit');

      reminders.add(
        ScheduledHabitReminder(
          habitId: habit.id,
          title: habit.title.trim().isEmpty ? 'Habit reminder' : habit.title,
          body: body,
          hour: parsed.hour,
          minute: parsed.minute,
          daysOfWeek: days,
          triggerAt: nextTrigger,
          colorHex: habit.colorHex,
        ),
      );
    }

    reminders.sort((a, b) => a.triggerAt.compareTo(b.triggerAt));
    return reminders;
  }

  Future<List<ScheduledHabitReminder>> syncRemindersForHabits({
    required List<HabitModel> habits,
    DateTime? now,
  }) async {
    final schedule = buildSchedule(habits: habits, now: now);
    if (schedule.isEmpty) {
      await _backend.cancelAll();
      return const [];
    }
    await _backend.reconcileReminders(schedule);
    return schedule;
  }

  Future<void> cancelAll() => _backend.cancelAll();

  Future<List<String>> drainPendingDoneHabitIds() =>
      _backend.drainPendingDoneHabitIds();
}
