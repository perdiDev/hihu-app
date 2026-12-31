import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/l10n/app_localizations.dart';
import 'package:hihuu/models/app_theme_preset.dart';
import 'package:hihuu/models/habit_log_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/providers/habits_controller.dart';
import 'package:hihuu/screens/habit_detail_screen.dart';
import 'package:hihuu/services/habit_reminder_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class _MemStore implements HabitsStore {
  final List<HabitModel> habits = [];
  final Map<String, HabitLogModel> logs = {};

  @override
  Future<List<HabitModel>> getHabits(String userId) async =>
      habits.where((h) => h.userId == userId).toList();

  @override
  Future<void> upsertHabit(HabitModel habit) async {
    final i = habits.indexWhere((h) => h.id == habit.id);
    if (i >= 0) {
      habits[i] = habit;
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
    habits.removeWhere((h) => h.id == habitId);
  }

  @override
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) async =>
      logs.values.where((l) => l.userId == userId).toList();

  @override
  Future<void> upsertHabitLog(HabitLogModel log) async {
    logs['${log.habitId}|${log.dateKey}'] = log;
  }

  @override
  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) async {
    logs.remove('$habitId|$dateKey');
  }
}

class _NoopReminderBackend implements HabitReminderBackend {
  @override
  Future<void> cancelAll() async {}

  @override
  Future<List<String>> drainPendingDoneHabitIds() async => const [];

  @override
  Future<int> reconcileReminders(List<ScheduledHabitReminder> reminders) async =>
      reminders.length;
}

void main() {
  testWidgets('HabitDetailScreen renders metrics, heatmap, monthly log, and notes',
      (tester) async {
    final now = DateTime(2026, 12, 29, 10, 0);
    final controller = HabitsController(
      store: _MemStore(),
      reminderService: HabitReminderService(backend: _NoopReminderBackend()),
      clock: () => now,
    );
    await controller.initializeIfNeeded(userId: 'u1');
    final habit = (await controller.createHabit(
      title: 'Read Book',
      description: '20 pages before bed',
      timeOfDay: HabitTimeOfDay.night,
      reminderTime: '21:30',
    ))!;
    await controller.toggleOrIncrementHabit(habit.id, now);
    await controller.updateLogNote(habit.id, now, 'Finished chapter 4');

    await tester.pumpWidget(
      ChangeNotifierProvider<HabitsController>.value(
        value: controller,
        child: MaterialApp(
          theme: AppTheme.fromConfig(
            const AppThemeConfig(preset: AppThemePreset.minimal),
            brightness: Brightness.light,
          ),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: HabitDetailScreen(
            habitId: habit.id,
            initialDate: now,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Read Book'), findsOneWidget);
    expect(find.text('20 pages before bed'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(find.text('21:30'), findsOneWidget);
    expect(find.text('Current streak'), findsOneWidget);
    expect(find.text('Consistency'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Activity heatmap'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Activity heatmap'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Monthly log'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Monthly log'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Finished chapter 4'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Day-of-week pattern'), findsOneWidget);
    expect(find.text('Finished chapter 4'), findsOneWidget);
  });
}
