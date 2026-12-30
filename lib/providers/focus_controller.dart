import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/coach_insight_model.dart';
import '../models/focus_session_model.dart';
import '../services/adaptive_coach_service.dart';
import '../services/app_database.dart';
import '../services/focus_shield_service.dart';
import '../services/focus_sync_service.dart';
import '../services/focus_timer_notification_service.dart';
import '../services/widget_bridge_service.dart';

/// Storage abstraction for focus session history and completed task counts.
abstract class FocusSessionStore {
  Future<void> insertFocusSession(FocusSessionModel session);
  Future<List<FocusSessionModel>> getFocusSessionsSince(
    String userId,
    DateTime since,
  );
  Future<List<DateTime>> getCompletedTaskTimestampsSince(
    String userId,
    DateTime since,
  );
}

class _AppDatabaseFocusSessionStore implements FocusSessionStore {
  _AppDatabaseFocusSessionStore(this._db);
  final AppDatabase _db;

  @override
  Future<void> insertFocusSession(FocusSessionModel session) =>
      _db.insertFocusSession(session);

  @override
  Future<List<FocusSessionModel>> getFocusSessionsSince(
    String userId,
    DateTime since,
  ) =>
      _db.getFocusSessionsSince(userId, since);

  @override
  Future<List<DateTime>> getCompletedTaskTimestampsSince(
    String userId,
    DateTime since,
  ) =>
      _db.getCompletedTaskTimestampsSince(userId, since);
}

class FocusController extends ChangeNotifier {
  FocusController({
    AppDatabase? database,
    FocusSessionStore? sessionStore,
    FocusTimerNotificationService? notificationService,
    FocusShieldService? shieldService,
    FocusSyncService? syncService,
    WidgetBridgeService? widgetBridge,
    DateTime Function()? clock,
    this.onHabitSessionCompleted,
  })  : _db = sessionStore ??
            _AppDatabaseFocusSessionStore(database ?? AppDatabase.instance),
        _notifications = notificationService ?? FocusTimerNotificationService(),
        _shield = shieldService ?? FocusShieldService(),
        _syncService =
            syncService ?? (sessionStore == null ? FocusSyncService(db: database) : null),
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _clock = clock ?? DateTime.now;

  /// Optional callback invoked when a focus session linked to a habit ends.
  Future<void> Function(String habitId, int durationMinutes)?
      onHabitSessionCompleted;

  static const String _prefsKeyState = 'focus_timer_state_v1';

  final FocusSessionStore _db;
  final FocusTimerNotificationService _notifications;
  final FocusShieldService _shield;
  final FocusSyncService? _syncService;
  final WidgetBridgeService _widgetBridge;
  final DateTime Function() _clock;

  bool get _canSyncRemotely =>
      _syncService != null &&
      _syncService.isConfigured &&
      _userId != null &&
      _userId!.isNotEmpty &&
      _userId != 'local_guest';

  /// Pulls incremental updates & tombstones for focus sessions from backend,
  /// then refreshes productivity stats if anything changed.
  Future<void> syncFromBackend() async {
    if (!_canSyncRemotely) return;
    final uid = _userId!;
    try {
      final result = await _syncService!.pullAll(uid);
      if (result.changed && _userId == uid) {
        await refreshStats();
      }
    } catch (e) {
      debugPrint('FocusController.syncFromBackend failed: $e');
    }
  }

  FocusShieldConfig _shieldConfig = const FocusShieldConfig();
  FocusShieldPermissionStatus _shieldPermissions =
      FocusShieldPermissionStatus.none;

  String? _userId;
  bool _isInitialized = false;
  bool _isCompleting = false;

  Timer? _timer;
  FocusTimerMode _mode = FocusTimerMode.focus;
  int _remainingSeconds = FocusTimerMode.focus.defaultMinutes * 60;
  DateTime? _targetEndTime;
  bool _isRunning = false;
  int _completedPomodorosInCycle = 0;

  String? _activeTaskId;
  String? _activeTaskTitle;
  String? _activeHabitId;
  bool _autoStartBreak = false;

  final Map<FocusTimerMode, int> _durationsMinutes = {
    FocusTimerMode.focus: FocusTimerMode.focus.defaultMinutes,
    FocusTimerMode.shortBreak: FocusTimerMode.shortBreak.defaultMinutes,
    FocusTimerMode.longBreak: FocusTimerMode.longBreak.defaultMinutes,
  };

  ProductivityStats _stats = ProductivityStats.empty;
  List<FocusSessionModel> _allFocusSessions = const [];
  String? _lastCompletedMessage;

  String? get userId => _userId;
  bool get isInitialized => _isInitialized;
  FocusTimerMode get mode => _mode;
  int get remainingSeconds => _remainingSeconds;
  DateTime? get targetEndTime => _targetEndTime;
  int get totalSeconds => (_durationsMinutes[_mode] ?? 25) * 60;
  double get progress {
    final total = totalSeconds;
    if (total <= 0) return 0;
    return (1.0 - (_remainingSeconds / total)).clamp(0.0, 1.0);
  }

  bool get isRunning => _isRunning;
  int get completedPomodorosInCycle => _completedPomodorosInCycle;
  String? get activeTaskId => _activeTaskId;
  String? get activeTaskTitle => _activeTaskTitle;
  String? get activeHabitId => _activeHabitId;
  bool get autoStartBreak => _autoStartBreak;

  Future<void> setAutoStartBreak(bool value) async {
    if (_autoStartBreak == value) return;
    _autoStartBreak = value;
    await _persistState();
    notifyListeners();
  }
  ProductivityStats get stats => _stats;
  List<FocusSessionModel> get focusSessionsHistory =>
      List.unmodifiable(_allFocusSessions);
  FocusCoachReport get coachReport => AdaptiveCoachService.analyzeFocus(
        sessions: _allFocusSessions,
        currentFocusMinutes: durationFor(FocusTimerMode.focus),
        now: _clock(),
      );
  String? get lastCompletedMessage => _lastCompletedMessage;
  FocusShieldConfig get shieldConfig => _shieldConfig;
  FocusShieldPermissionStatus get shieldPermissions => _shieldPermissions;
  bool get isShieldEnforcedNow =>
      _isRunning && _mode == FocusTimerMode.focus && _shieldConfig.enabled;

  int durationFor(FocusTimerMode m) => _durationsMinutes[m] ?? m.defaultMinutes;

  Future<void> initializeIfNeeded({required String? userId}) async {
    if (userId == null) return;
    if (_isInitialized && _userId == userId) {
      await refreshShieldState();
      await syncWithClock();
      await refreshStats();
      return;
    }
    _userId = userId;
    _isInitialized = true;
    await _restorePersistedState(userId);
    await refreshShieldState();
    await syncWithClock();
    await refreshStats();
  }

  Future<void> refreshShieldState() async {
    _shieldConfig = await _shield.getConfig();
    _shieldPermissions = await _shield.getPermissionStatus();
    await checkEmergencyExit();
    notifyListeners();
  }

  Future<void> updateShieldConfig(FocusShieldConfig next) async {
    _shieldConfig = next;
    await _shield.syncConfig(next);
    _shieldPermissions = await _shield.getPermissionStatus();
    await _syncShieldWithTimer();
    notifyListeners();
  }

  Future<List<InstalledAppInfo>> loadInstalledApps() =>
      _shield.getInstalledApps();

  Future<bool> openUsageStatsSettings() => _shield.openUsageStatsSettings();

  Future<bool> openOverlaySettings() => _shield.openOverlaySettings();

  Future<void> checkEmergencyExit() async {
    final exited = await _shield.consumeEmergencyExit();
    if (!exited) return;
    if (_isRunning && _mode == FocusTimerMode.focus) {
      if (_targetEndTime != null) {
        final remainingMs = _targetEndTime!.difference(_clock()).inMilliseconds;
        _remainingSeconds = remainingMs <= 0
            ? 0
            : (remainingMs / 1000).ceil().clamp(1, totalSeconds);
      }
      _stopTicker();
      _isRunning = false;
      _targetEndTime = null;
      await _notifications.cancel();
      await _persistState();
      notifyListeners();
    }
  }

  Future<void> _syncShieldWithTimer() async {
    final shouldEnforce = _isRunning &&
        _mode == FocusTimerMode.focus &&
        _targetEndTime != null &&
        _shieldConfig.enabled;
    if (shouldEnforce) {
      await _shield.startShield(
        endAt: _targetEndTime!,
        taskTitle: _activeTaskTitle,
      );
    } else {
      await _shield.stopShield();
    }
  }

  Future<void> syncWithClock() async {
    if (!_isRunning || _targetEndTime == null) return;

    final remainingMs = _targetEndTime!.difference(_clock()).inMilliseconds;
    if (remainingMs <= 0) {
      final completedAt = _targetEndTime!;
      _remainingSeconds = 0;
      _stopTicker();
      _isRunning = false;
      _targetEndTime = null;
      await _handleSessionCompleted(completedAt: completedAt);
      return;
    }

    final nextRemaining = (remainingMs / 1000).ceil().clamp(1, totalSeconds);
    final changed = nextRemaining != _remainingSeconds;
    _remainingSeconds = nextRemaining;
    _ensureTickerRunning();
    if (changed) {
      notifyListeners();
    }
  }

  void clear() {
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    _userId = null;
    _isInitialized = false;
    _activeTaskId = null;
    _activeTaskTitle = null;
    _activeHabitId = null;
    _stats = ProductivityStats.empty;
    _allFocusSessions = const [];
    unawaited(_notifications.cancel());
    unawaited(_shield.stopShield());
    unawaited(_clearPersistedState());
    unawaited(syncFocusWidget(signedIn: false));
    notifyListeners();
  }

  /// Syncs the Pomodoro timer state and today's focus stats to native Android
  /// Focus Timer and Daily Brief widgets.
  Future<void> syncFocusWidget({bool signedIn = true}) async {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final todaySessions = _stats.recentSessions.where((s) {
      final d = s.completedAt;
      return d.year == today.year &&
          d.month == today.month &&
          d.day == today.day;
    }).length;
    await _widgetBridge.pushFocusTimerSnapshot(
      mode: _mode,
      remainingSeconds: _remainingSeconds,
      totalSeconds: totalSeconds,
      isRunning: _isRunning,
      targetEndAtMillis: _targetEndTime?.millisecondsSinceEpoch,
      activeTaskTitle: _activeTaskTitle,
      todayFocusMinutes: _stats.todayFocusMinutes,
      todaySessions: todaySessions,
      streakDays: _stats.currentStreakDays,
      isSignedIn: signedIn,
    );
  }

  void attachTask({required String id, required String title}) {
    _activeTaskId = id;
    _activeTaskTitle = title;
    _activeHabitId = null;
    unawaited(_persistState());
    if (_isRunning && _targetEndTime != null) {
      unawaited(
        _notifications.schedule(
          endAt: _targetEndTime!,
          mode: _mode,
          durationMinutes: durationFor(_mode),
          taskTitle: _activeTaskTitle,
        ),
      );
      unawaited(_syncShieldWithTimer());
    }
    notifyListeners();
  }

  /// Attaches a Habit to the Focus Timer, optionally setting the focus
  /// session duration in minutes.
  void attachHabit({
    required String id,
    required String title,
    int? durationMinutes,
  }) {
    _activeHabitId = id;
    _activeTaskId = null;
    _activeTaskTitle = title;
    if (durationMinutes != null && durationMinutes > 0) {
      _durationsMinutes[FocusTimerMode.focus] = durationMinutes.clamp(1, 120);
      if (!_isRunning && _mode == FocusTimerMode.focus) {
        _remainingSeconds = _durationsMinutes[FocusTimerMode.focus]! * 60;
      }
    }
    unawaited(_persistState());
    if (_isRunning && _targetEndTime != null) {
      unawaited(
        _notifications.schedule(
          endAt: _targetEndTime!,
          mode: _mode,
          durationMinutes: durationFor(_mode),
          taskTitle: _activeTaskTitle,
        ),
      );
      unawaited(_syncShieldWithTimer());
    }
    notifyListeners();
  }

  void detachTask() {
    _activeTaskId = null;
    _activeTaskTitle = null;
    _activeHabitId = null;
    unawaited(_persistState());
    if (_isRunning && _targetEndTime != null) {
      unawaited(
        _notifications.schedule(
          endAt: _targetEndTime!,
          mode: _mode,
          durationMinutes: durationFor(_mode),
          taskTitle: null,
        ),
      );
      unawaited(_syncShieldWithTimer());
    }
    notifyListeners();
  }

  void consumeCompletedMessage() {
    _lastCompletedMessage = null;
  }

  void setMode(FocusTimerMode newMode) {
    if (_mode == newMode) return;
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    _mode = newMode;
    _remainingSeconds = durationFor(newMode) * 60;
    unawaited(_notifications.cancel());
    unawaited(_shield.stopShield());
    unawaited(_persistState());
    notifyListeners();
  }

  void setDurationMinutes(FocusTimerMode targetMode, int minutes) {
    final clamped = minutes.clamp(1, 120);
    _durationsMinutes[targetMode] = clamped;
    if (_mode == targetMode && !_isRunning) {
      _remainingSeconds = clamped * 60;
    }
    unawaited(_persistState());
    notifyListeners();
  }

  void startOrPause() {
    if (_isRunning) {
      if (_targetEndTime != null) {
        final remainingMs = _targetEndTime!.difference(_clock()).inMilliseconds;
        _remainingSeconds = remainingMs <= 0
            ? 0
            : (remainingMs / 1000).ceil().clamp(1, totalSeconds);
      }
      _stopTicker();
      _isRunning = false;
      _targetEndTime = null;
      unawaited(_notifications.cancel());
      unawaited(_shield.stopShield());
      unawaited(_persistState());
      notifyListeners();
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = totalSeconds;
    }

    final endAt = _clock().add(Duration(seconds: _remainingSeconds));
    _targetEndTime = endAt;
    _isRunning = true;
    _ensureTickerRunning();
    unawaited(
      _notifications.schedule(
        endAt: endAt,
        mode: _mode,
        durationMinutes: durationFor(_mode),
        taskTitle: _activeTaskTitle,
      ),
    );
    unawaited(_syncShieldWithTimer());
    unawaited(_persistState());
    notifyListeners();
  }

  void reset() {
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    _remainingSeconds = totalSeconds;
    unawaited(_notifications.cancel());
    unawaited(_shield.stopShield());
    unawaited(_persistState());
    notifyListeners();
  }

  Future<void> skip() async {
    _stopTicker();
    _isRunning = false;
    _targetEndTime = null;
    await _notifications.cancel();
    await _shield.stopShield();
    _advanceModeAfterComplete();
    await _persistState();
    notifyListeners();
  }

  void _ensureTickerRunning() {
    if (_timer != null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      unawaited(syncWithClock());
    });
  }

  void _stopTicker() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _handleSessionCompleted({DateTime? completedAt}) async {
    if (_isCompleting) return;
    _isCompleting = true;
    try {
      final completedMode = _mode;
      final uid = _userId;
      final duration = durationFor(completedMode);
      final finishedAt = completedAt ?? _clock();

      await _notifications.cancel();
      await _shield.stopShield();

      if (uid != null && completedMode == FocusTimerMode.focus) {
        final session = FocusSessionModel(
          id: 'focus_${finishedAt.microsecondsSinceEpoch}',
          userId: uid,
          taskId: _activeTaskId,
          taskTitle: _activeTaskTitle,
          durationMinutes: duration,
          mode: completedMode,
          completedAt: finishedAt,
        );
        await _db.insertFocusSession(session);
        if (_canSyncRemotely) {
          unawaited(_syncService!.pushSessionUpsert(session));
        }
        final linkedHabitId = _activeHabitId;
        if (linkedHabitId != null && onHabitSessionCompleted != null) {
          await onHabitSessionCompleted!(linkedHabitId, duration);
        }
        _lastCompletedMessage =
            'Sesi fokus $duration menit selesai! Waktunya istirahat.';
      } else if (completedMode != FocusTimerMode.focus) {
        _lastCompletedMessage = 'Istirahat selesai! Siap fokus lagi?';
      }

      final wasFocus = completedMode == FocusTimerMode.focus;
      _advanceModeAfterComplete();
      if (wasFocus && _autoStartBreak) {
        _targetEndTime = finishedAt.add(Duration(seconds: _remainingSeconds));
        _isRunning = true;
        _ensureTickerRunning();
        await _notifications.schedule(
          endAt: _targetEndTime!,
          mode: _mode,
          durationMinutes: durationFor(_mode),
          taskTitle: _activeTaskTitle,
        );
      }
      await _persistState();
      await refreshStats();
    } finally {
      _isCompleting = false;
    }
  }

  void _advanceModeAfterComplete() {
    if (_mode == FocusTimerMode.focus) {
      _completedPomodorosInCycle = (_completedPomodorosInCycle + 1) % 4;
      _mode = _completedPomodorosInCycle == 0
          ? FocusTimerMode.longBreak
          : FocusTimerMode.shortBreak;
    } else {
      _mode = FocusTimerMode.focus;
    }
    _remainingSeconds = durationFor(_mode) * 60;
  }

  Future<void> _persistState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = <String, Object?>{
        'userId': _userId,
        'mode': _mode.name,
        'remainingSeconds': _remainingSeconds,
        'isRunning': _isRunning,
        'targetEndAtMillis': _targetEndTime?.millisecondsSinceEpoch,
        'completedPomodorosInCycle': _completedPomodorosInCycle,
        'activeTaskId': _activeTaskId,
        'activeTaskTitle': _activeTaskTitle,
        'activeHabitId': _activeHabitId,
        'autoStartBreak': _autoStartBreak,
        'durations': {
          for (final entry in _durationsMinutes.entries)
            entry.key.name: entry.value,
        },
      };
      await prefs.setString(_prefsKeyState, jsonEncode(payload));
      unawaited(syncFocusWidget(signedIn: _userId != null));
    } catch (_) {
      // Keep in-memory timer working even if persistence fails.
    }
  }

  Future<void> _restorePersistedState(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKeyState);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final savedUserId = decoded['userId'] as String?;
      if (savedUserId != null && savedUserId != userId) return;

      final durationsRaw = decoded['durations'];
      if (durationsRaw is Map) {
        for (final mode in FocusTimerMode.values) {
          final v = durationsRaw[mode.name];
          if (v is int && v >= 1 && v <= 120) {
            _durationsMinutes[mode] = v;
          }
        }
      }

      final modeName = decoded['mode'] as String?;
      _mode = FocusTimerMode.values.firstWhere(
        (m) => m.name == modeName,
        orElse: () => FocusTimerMode.focus,
      );

      _completedPomodorosInCycle =
          ((decoded['completedPomodorosInCycle'] as int?) ?? 0).clamp(0, 3);
      _activeTaskId = decoded['activeTaskId'] as String?;
      _activeTaskTitle = decoded['activeTaskTitle'] as String?;
      _activeHabitId = decoded['activeHabitId'] as String?;
      _autoStartBreak = decoded['autoStartBreak'] as bool? ?? false;

      final savedRemaining = decoded['remainingSeconds'] as int?;
      _remainingSeconds = (savedRemaining != null && savedRemaining >= 0)
          ? savedRemaining
          : durationFor(_mode) * 60;

      final isRunning = decoded['isRunning'] as bool? ?? false;
      final endAtMillis = decoded['targetEndAtMillis'] as int?;
      if (isRunning && endAtMillis != null && endAtMillis > 0) {
        _targetEndTime = DateTime.fromMillisecondsSinceEpoch(endAtMillis);
        _isRunning = true;
      } else {
        _targetEndTime = null;
        _isRunning = false;
      }
    } catch (_) {
      // Ignore corrupt persisted state and fall back to defaults.
    }
  }

  Future<void> _clearPersistedState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKeyState);
    } catch (_) {
      // Ignore transient storage errors.
    }
  }

  Future<void> refreshStats() async {
    final uid = _userId;
    if (uid == null) return;

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final since = today.subtract(const Duration(days: 89));

    final sessions = await _db.getFocusSessionsSince(uid, since);
    final completedTasks = await _db.getCompletedTaskTimestampsSince(uid, since);

    final focusMinutesByDay = <DateTime, int>{};
    final completedByDay = <DateTime, int>{};

    for (final s in sessions) {
      if (s.mode != FocusTimerMode.focus) continue;
      final d = DateTime(s.completedAt.year, s.completedAt.month, s.completedAt.day);
      focusMinutesByDay[d] = (focusMinutesByDay[d] ?? 0) + s.durationMinutes;
    }

    for (final dt in completedTasks) {
      final d = DateTime(dt.year, dt.month, dt.day);
      completedByDay[d] = (completedByDay[d] ?? 0) + 1;
    }

    final last7Days = List<DailyProductivityPoint>.generate(7, (i) {
      final d = today.subtract(Duration(days: 6 - i));
      return DailyProductivityPoint(
        date: d,
        completedTasks: completedByDay[d] ?? 0,
        focusMinutes: focusMinutesByDay[d] ?? 0,
      );
    });

    final activeDays = <DateTime>{
      ...focusMinutesByDay.keys,
      ...completedByDay.keys,
    };

    final todayFocus = focusMinutesByDay[today] ?? 0;
    final todayTasks = completedByDay[today] ?? 0;
    final weekFocus = last7Days.fold<int>(0, (sum, p) => sum + p.focusMinutes);
    final weekTasks = last7Days.fold<int>(0, (sum, p) => sum + p.completedTasks);

    final currentStreak = _computeCurrentStreak(activeDays, today);
    final bestStreak = _computeBestStreak(activeDays);

    _allFocusSessions =
        sessions.where((s) => s.mode == FocusTimerMode.focus).toList();
    _stats = ProductivityStats(
      currentStreakDays: currentStreak,
      bestStreakDays: bestStreak,
      todayCompletedTasks: todayTasks,
      todayFocusMinutes: todayFocus,
      weekCompletedTasks: weekTasks,
      weekFocusMinutes: weekFocus,
      last7Days: last7Days,
      recentSessions: _allFocusSessions.take(10).toList(),
    );
    unawaited(syncFocusWidget(signedIn: true));
    notifyListeners();
  }

  int _computeCurrentStreak(Set<DateTime> activeDays, DateTime today) {
    var cursor = activeDays.contains(today)
        ? today
        : today.subtract(const Duration(days: 1));
    var streak = 0;
    while (activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int _computeBestStreak(Set<DateTime> activeDays) {
    if (activeDays.isEmpty) return 0;
    final sorted = activeDays.toList()..sort();
    var best = 1;
    var current = 1;
    for (var i = 1; i < sorted.length; i++) {
      final diff = sorted[i].difference(sorted[i - 1]).inDays;
      if (diff == 1) {
        current++;
        if (current > best) best = current;
      } else if (diff > 1) {
        current = 1;
      }
    }
    return best;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}
