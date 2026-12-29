import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/focus_session_model.dart';
import 'package:hihuu/providers/focus_controller.dart';
import 'package:hihuu/services/focus_shield_service.dart';
import 'package:hihuu/services/focus_timer_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFocusStore implements FocusSessionStore {
  final List<FocusSessionModel> insertedSessions = [];
  List<DateTime> completedTaskTimestamps = [];

  @override
  Future<void> insertFocusSession(FocusSessionModel session) async {
    insertedSessions.add(session);
  }

  @override
  Future<List<FocusSessionModel>> getFocusSessionsSince(
    String userId,
    DateTime since,
  ) async {
    return insertedSessions
        .where((s) => s.userId == userId && !s.completedAt.isBefore(since))
        .toList();
  }

  @override
  Future<List<DateTime>> getCompletedTaskTimestampsSince(
    String userId,
    DateTime since,
  ) async {
    return completedTaskTimestamps;
  }
}

class _FakeNotificationBackend implements FocusTimerNotificationBackend {
  int scheduleCalls = 0;
  int cancelCalls = 0;
  int dismissCalls = 0;
  DateTime? lastEndAt;
  FocusTimerMode? lastMode;
  int? lastDurationMinutes;
  String? lastTaskTitle;

  @override
  Future<void> schedule({
    required DateTime endAt,
    required FocusTimerMode mode,
    required int durationMinutes,
    String? taskTitle,
  }) async {
    scheduleCalls++;
    lastEndAt = endAt;
    lastMode = mode;
    lastDurationMinutes = durationMinutes;
    lastTaskTitle = taskTitle;
  }

  @override
  Future<void> cancel() async {
    cancelCalls++;
  }

  @override
  Future<void> dismissAllNotifications() async {
    dismissCalls++;
  }
}

class _FakeShieldBackend implements FocusShieldBackend {
  FocusShieldConfig config = const FocusShieldConfig();
  FocusShieldPermissionStatus permissions = const FocusShieldPermissionStatus(
    usageStatsGranted: true,
    overlayGranted: true,
  );
  int startCalls = 0;
  int stopCalls = 0;
  DateTime? lastEndAt;
  String? lastTaskTitle;
  bool emergencyExitPending = false;

  @override
  Future<bool> consumeEmergencyExit() async {
    final v = emergencyExitPending;
    emergencyExitPending = false;
    return v;
  }

  @override
  Future<FocusShieldConfig> getConfig() async => config;

  @override
  Future<List<InstalledAppInfo>> getInstalledApps() async => const [];

  @override
  Future<FocusShieldPermissionStatus> getPermissionStatus() async =>
      permissions;

  @override
  Future<bool> openOverlaySettings() async => true;

  @override
  Future<bool> openUsageStatsSettings() async => true;

  @override
  Future<void> startShield({
    required DateTime endAt,
    String? taskTitle,
  }) async {
    startCalls++;
    lastEndAt = endAt;
    lastTaskTitle = taskTitle;
  }

  @override
  Future<void> stopShield() async {
    stopCalls++;
  }

  @override
  Future<void> syncConfig(FocusShieldConfig next) async {
    config = next;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('start schedules native alarm and pause uses wall-clock remaining',
      () async {
    var now = DateTime(2026, 12, 29, 10, 0, 0);
    final store = _FakeFocusStore();
    final backend = _FakeNotificationBackend();
    final controller = FocusController(
      sessionStore: store,
      notificationService: FocusTimerNotificationService(backend: backend),
      clock: () => now,
    );

    await controller.initializeIfNeeded(userId: 'u1');
    controller.attachTask(id: 't1', title: 'Write tests');
    controller.startOrPause();

    expect(controller.isRunning, isTrue);
    expect(controller.targetEndTime, DateTime(2026, 12, 29, 10, 25, 0));
    expect(backend.scheduleCalls, 1);
    expect(backend.lastTaskTitle, 'Write tests');
    expect(backend.lastMode, FocusTimerMode.focus);
    expect(backend.lastDurationMinutes, 25);

    // Simulate 10 minutes passing while app is backgrounded.
    now = now.add(const Duration(minutes: 10));
    await controller.syncWithClock();
    expect(controller.remainingSeconds, 15 * 60);

    // Pause computes remaining from wall clock and cancels alarm.
    now = now.add(const Duration(seconds: 30));
    controller.startOrPause();
    expect(controller.isRunning, isFalse);
    expect(controller.targetEndTime, isNull);
    expect(controller.remainingSeconds, 14 * 60 + 30);
    expect(backend.cancelCalls, 1);

    controller.dispose();
  });

  test('restores active timer from SharedPreferences without losing progress',
      () async {
    final now = DateTime(2026, 12, 29, 10, 0, 0);
    final endAt = now.add(const Duration(minutes: 12));
    SharedPreferences.setMockInitialValues({
      'focus_timer_state_v1': jsonEncode({
        'userId': 'u1',
        'mode': 'focus',
        'remainingSeconds': 25 * 60,
        'isRunning': true,
        'targetEndAtMillis': endAt.millisecondsSinceEpoch,
        'completedPomodorosInCycle': 1,
        'activeTaskId': 'task-42',
        'activeTaskTitle': 'Refactor API',
        'durations': {
          'focus': 25,
          'shortBreak': 5,
          'longBreak': 15,
        },
      }),
    });

    final store = _FakeFocusStore();
    final backend = _FakeNotificationBackend();
    final controller = FocusController(
      sessionStore: store,
      notificationService: FocusTimerNotificationService(backend: backend),
      clock: () => now,
    );

    await controller.initializeIfNeeded(userId: 'u1');

    expect(controller.isRunning, isTrue);
    expect(controller.remainingSeconds, 12 * 60);
    expect(controller.completedPomodorosInCycle, 1);
    expect(controller.activeTaskId, 'task-42');
    expect(controller.activeTaskTitle, 'Refactor API');

    controller.dispose();
  });

  test('expired background timer auto-completes once and advances mode',
      () async {
    final targetEnd = DateTime(2026, 12, 29, 10, 25, 0);
    final nowAfter = DateTime(2026, 12, 29, 10, 30, 0);
    SharedPreferences.setMockInitialValues({
      'focus_timer_state_v1': jsonEncode({
        'userId': 'u1',
        'mode': 'focus',
        'remainingSeconds': 120,
        'isRunning': true,
        'targetEndAtMillis': targetEnd.millisecondsSinceEpoch,
        'completedPomodorosInCycle': 0,
        'activeTaskId': 'task-1',
        'activeTaskTitle': 'Deep work',
        'durations': {
          'focus': 25,
          'shortBreak': 5,
          'longBreak': 15,
        },
      }),
    });

    final store = _FakeFocusStore();
    final backend = _FakeNotificationBackend();
    final controller = FocusController(
      sessionStore: store,
      notificationService: FocusTimerNotificationService(backend: backend),
      clock: () => nowAfter,
    );

    await controller.initializeIfNeeded(userId: 'u1');
    await controller.syncWithClock(); // Extra call must not duplicate.

    expect(controller.isRunning, isFalse);
    expect(controller.targetEndTime, isNull);
    expect(controller.mode, FocusTimerMode.shortBreak);
    expect(controller.remainingSeconds, 5 * 60);
    expect(controller.completedPomodorosInCycle, 1);
    expect(controller.lastCompletedMessage, contains('25 menit selesai'));
    expect(store.insertedSessions.length, 1);
    expect(store.insertedSessions.single.completedAt, targetEnd);
    expect(store.insertedSessions.single.taskTitle, 'Deep work');
    expect(backend.cancelCalls, greaterThanOrEqualTo(1));

    controller.dispose();
  });

  test('reset, skip, and setMode cancel scheduled notification', () async {
    final now = DateTime(2026, 12, 29, 10, 0, 0);
    final store = _FakeFocusStore();
    final backend = _FakeNotificationBackend();
    final controller = FocusController(
      sessionStore: store,
      notificationService: FocusTimerNotificationService(backend: backend),
      clock: () => now,
    );

    await controller.initializeIfNeeded(userId: 'u1');
    controller.startOrPause();
    controller.reset();
    expect(controller.isRunning, isFalse);
    expect(controller.remainingSeconds, 25 * 60);
    expect(backend.cancelCalls, 1);

    controller.startOrPause();
    await controller.skip();
    expect(controller.isRunning, isFalse);
    expect(controller.mode, FocusTimerMode.shortBreak);
    expect(backend.cancelCalls, 2);

    controller.startOrPause();
    controller.setMode(FocusTimerMode.longBreak);
    expect(controller.isRunning, isFalse);
    expect(controller.remainingSeconds, 15 * 60);
    expect(backend.cancelCalls, 3);

    controller.dispose();
  });

  test('focus shield starts on focus, stops on pause/break, and respects emergency exit',
      () async {
    var now = DateTime(2026, 12, 29, 10, 0, 0);
    final store = _FakeFocusStore();
    final notifications = _FakeNotificationBackend();
    final shield = _FakeShieldBackend();
    final controller = FocusController(
      sessionStore: store,
      notificationService: FocusTimerNotificationService(backend: notifications),
      shieldService: FocusShieldService(backend: shield),
      clock: () => now,
    );

    await controller.initializeIfNeeded(userId: 'u1');
    await controller.updateShieldConfig(
      const FocusShieldConfig(
        enabled: true,
        mode: FocusShieldMode.blacklist,
        packages: {'com.instagram.android'},
      ),
    );
    controller.attachTask(id: 't1', title: 'Deep work');
    controller.startOrPause();
    await Future<void>.delayed(Duration.zero);

    expect(shield.startCalls, 1);
    expect(shield.lastTaskTitle, 'Deep work');
    expect(shield.lastEndAt, DateTime(2026, 12, 29, 10, 25, 0));

    // Pause stops shield.
    final stopsBeforePause = shield.stopCalls;
    controller.startOrPause();
    await Future<void>.delayed(Duration.zero);
    expect(shield.stopCalls, greaterThan(stopsBeforePause));

    // Resume, then simulate emergency exit from overlay.
    controller.startOrPause();
    await Future<void>.delayed(Duration.zero);
    now = now.add(const Duration(minutes: 5));
    shield.emergencyExitPending = true;
    await controller.checkEmergencyExit();
    expect(controller.isRunning, isFalse);
    expect(controller.remainingSeconds, 20 * 60);

    // Shield does NOT activate during break mode.
    controller.setMode(FocusTimerMode.shortBreak);
    final startsBeforeBreak = shield.startCalls;
    controller.startOrPause();
    await Future<void>.delayed(Duration.zero);
    expect(shield.startCalls, startsBeforeBreak);

    controller.dispose();
  });
}
