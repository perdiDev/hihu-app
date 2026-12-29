import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/models/habit_model.dart';
import 'package:hihuu/models/widget_config.dart';
import 'package:hihuu/services/widget_bridge_service.dart';
import 'package:hihuu/theme/app_theme.dart';
import 'package:hihuu/widgets/widget_preview_card.dart';

void main() {
  group('New home-screen widget payloads', () {
    test('buildHabitsPayload serializes habits, counts, streak, and 7-day dots', () {
      final now = DateTime(2026, 12, 29);
      final habit = HabitModel(
        id: 'hab_1',
        userId: 'u1',
        title: 'Drink water',
        colorHex: '#06B6D4',
        targetCount: 8,
        createdAt: now,
        updatedAt: now,
      );

      final payload = WidgetBridgeService.buildHabitsPayload(
        items: [
          (habit: habit, completedCount: 5, isCompleted: false, streak: 7),
        ],
        completedToday: 0,
        totalToday: 1,
        topStreak: 7,
        last7DaysAllDone: const [true, true, false, true, true, true, false],
        dateKey: '2026-12-29',
      );

      expect(payload['isSignedIn'], true);
      expect(payload['completedToday'], 0);
      expect(payload['totalToday'], 1);
      expect(payload['topStreak'], 7);
      expect(payload['last7Days'], hasLength(7));
      final list = payload['habits'] as List;
      expect(list, hasLength(1));
      expect((list.first as Map)['title'], 'Drink water');
      expect((list.first as Map)['targetCount'], 8);
      expect((list.first as Map)['streak'], 7);
    });

    test('buildFocusTimerPayload serializes timer state and today stats', () {
      final payload = WidgetBridgeService.buildFocusTimerPayload(
        mode: FocusTimerMode.focus,
        remainingSeconds: 1200,
        totalSeconds: 1500,
        isRunning: true,
        targetEndAtMillis: 1800000000000,
        activeTaskTitle: 'Write tests',
        todayFocusMinutes: 50,
        todaySessions: 2,
        streakDays: 4,
      );

      expect(payload['mode'], 'focus');
      expect(payload['remainingSeconds'], 1200);
      expect(payload['totalSeconds'], 1500);
      expect(payload['isRunning'], true);
      expect(payload['activeTaskTitle'], 'Write tests');
      expect(payload['todayFocusMinutes'], 50);
      expect(payload['todaySessions'], 2);
      expect(payload['streakDays'], 4);
    });
  });

  group('New widget live previews', () {
    for (final kind in const [
      WidgetKind.habits,
      WidgetKind.habitStreak,
      WidgetKind.focusTimer,
      WidgetKind.dailyBrief,
      WidgetKind.quickActions,
    ]) {
      testWidgets('renders ${kind.title} preview cleanly', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light(const Color(0xFF4F8CFF)),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 340,
                  child: WidgetPreviewCard(
                    kind: kind,
                    listTitle: 'Tasks',
                    tasks: const [],
                    config: const WidgetConfig(),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
