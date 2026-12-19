import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/task_item_model.dart';
import 'package:gtask_widget/models/task_priority.dart';
import 'package:gtask_widget/models/widget_config.dart';
import 'package:gtask_widget/services/widget_bridge_service.dart';

void main() {
  group('WidgetConfig Quiet Focus serialization', () {
    test('defaults match Stoic minimalist spec', () {
      const cfg = WidgetConfig();
      expect(cfg.quietFocusCategoryId, isNull);
      expect(cfg.quietCountdownTrigger, QuietCountdownTrigger.within1h);
      expect(cfg.quietCustomTriggerMinutes, 45);
      expect(cfg.quietCountdownFormat, QuietCountdownFormat.calmText);
      expect(cfg.quietAlignment, QuietTextAlignment.left);
      expect(cfg.quietTypography, QuietTypography.sans);
      expect(cfg.quietShowCategoryLabel, isTrue);
    });

    test('round-trips through JSON and supports clearing category', () {
      const original = WidgetConfig(
        quietFocusCategoryId: 'work_list',
        quietCountdownTrigger: QuietCountdownTrigger.custom,
        quietCustomTriggerMinutes: 90,
        quietCountdownFormat: QuietCountdownFormat.liveTimer,
        quietAlignment: QuietTextAlignment.center,
        quietTypography: QuietTypography.serif,
        quietShowCategoryLabel: false,
      );

      final decoded = WidgetConfig.fromJson(original.toJson());
      expect(decoded.quietFocusCategoryId, 'work_list');
      expect(decoded.quietCountdownTrigger, QuietCountdownTrigger.custom);
      expect(decoded.quietCustomTriggerMinutes, 90);
      expect(decoded.quietCountdownFormat, QuietCountdownFormat.liveTimer);
      expect(decoded.quietAlignment, QuietTextAlignment.center);
      expect(decoded.quietTypography, QuietTypography.serif);
      expect(decoded.quietShowCategoryLabel, isFalse);

      final cleared = decoded.copyWith(clearQuietFocusCategory: true);
      expect(cleared.quietFocusCategoryId, isNull);
    });
  });

  group('WidgetBridgeService.resolveQuietFocusQueue', () {
    final now = DateTime(2026, 12, 19, 12, 0);

    test('picks closest incomplete task across all categories', () {
      final source = [
        (
          task: TaskItemModel(
            id: 'done_soon',
            taskListId: 'work',
            title: 'Already done',
            isCompleted: true,
            due: DateTime(2026, 12, 19),
            dueTime: '12:05',
          ),
          categoryTitle: 'Work',
        ),
        (
          task: TaskItemModel(
            id: 'old_overdue',
            taskListId: 'work',
            title: 'Overdue yesterday',
            due: DateTime(2026, 12, 18),
            dueTime: '10:00',
          ),
          categoryTitle: 'Work',
        ),
        (
          task: TaskItemModel(
            id: 'upcoming_20m',
            taskListId: 'personal',
            title: 'Walk outside',
            due: DateTime(2026, 12, 19),
            dueTime: '12:20',
          ),
          categoryTitle: 'Personal',
        ),
        (
          task: TaskItemModel(
            id: 'recent_overdue_5m',
            taskListId: 'work',
            title: 'Send status note',
            due: DateTime(2026, 12, 19),
            dueTime: '11:55',
          ),
          categoryTitle: 'Work',
        ),
        (
          task: const TaskItemModel(
            id: 'undated',
            taskListId: 'personal',
            title: 'Read book',
            priority: TaskPriority.high,
          ),
          categoryTitle: 'Personal',
        ),
      ];

      final queue = WidgetBridgeService.resolveQuietFocusQueue(
        source,
        now: now,
      );
      expect(
        queue.map((e) => e.task.id).toList(),
        ['recent_overdue_5m', 'upcoming_20m', 'old_overdue', 'undated'],
      );
    });

    test('filters by selected category id', () {
      final source = [
        (
          task: TaskItemModel(
            id: 'w1',
            taskListId: 'work',
            title: 'Work task',
            due: DateTime(2026, 12, 19),
            dueTime: '12:10',
          ),
          categoryTitle: 'Work',
        ),
        (
          task: TaskItemModel(
            id: 'p1',
            taskListId: 'personal',
            title: 'Personal task',
            due: DateTime(2026, 12, 19),
            dueTime: '12:05',
          ),
          categoryTitle: 'Personal',
        ),
      ];

      final queue = WidgetBridgeService.resolveQuietFocusQueue(
        source,
        categoryId: 'work',
        now: now,
      );
      expect(queue.map((e) => e.task.id).toList(), ['w1']);
    });
  });

  group('Quiet Focus countdown rules & formatting', () {
    final now = DateTime(2026, 12, 19, 12, 0, 0);

    test('evaluates trigger presets accurately', () {
      final in10m = now.add(const Duration(minutes: 10));
      final in90m = now.add(const Duration(minutes: 90));
      final tomorrow = now.add(const Duration(hours: 20));

      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in90m,
          trigger: QuietCountdownTrigger.always,
          customMinutes: 45,
          now: now,
        ),
        isTrue,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in10m,
          trigger: QuietCountdownTrigger.never,
          customMinutes: 45,
          now: now,
        ),
        isFalse,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in10m,
          trigger: QuietCountdownTrigger.within15m,
          customMinutes: 45,
          now: now,
        ),
        isTrue,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in90m,
          trigger: QuietCountdownTrigger.within1h,
          customMinutes: 45,
          now: now,
        ),
        isFalse,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in90m,
          trigger: QuietCountdownTrigger.sameDay,
          customMinutes: 45,
          now: now,
        ),
        isTrue,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: tomorrow,
          trigger: QuietCountdownTrigger.sameDay,
          customMinutes: 45,
          now: now,
        ),
        isFalse,
      );
      expect(
        WidgetBridgeService.shouldShowQuietCountdown(
          dueTarget: in90m,
          trigger: QuietCountdownTrigger.custom,
          customMinutes: 120,
          now: now,
        ),
        isTrue,
      );
    });

    test('formats calm text countdowns cleanly', () {
      expect(
        WidgetBridgeService.formatQuietCalmCountdown(
          now.add(const Duration(seconds: 30)),
          now: now,
        ),
        'Now',
      );
      expect(
        WidgetBridgeService.formatQuietCalmCountdown(
          now.add(const Duration(minutes: 42)),
          now: now,
        ),
        'in 42m',
      );
      expect(
        WidgetBridgeService.formatQuietCalmCountdown(
          now.add(const Duration(hours: 1, minutes: 15)),
          now: now,
        ),
        'in 1h 15m',
      );
      expect(
        WidgetBridgeService.formatQuietCalmCountdown(
          now.subtract(const Duration(minutes: 5)),
          now: now,
        ),
        '5m ago',
      );
    });

    test('formats live timer strings with zero padding', () {
      expect(
        WidgetBridgeService.formatQuietLiveTimer(
          now.add(const Duration(minutes: 42, seconds: 18)),
          now: now,
        ),
        '00:42:18',
      );
      expect(
        WidgetBridgeService.formatQuietLiveTimer(
          now.subtract(const Duration(minutes: 5, seconds: 10)),
          now: now,
        ),
        '+00:05:10',
      );
    });
  });
}
