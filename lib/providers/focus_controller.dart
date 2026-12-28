import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/focus_session_model.dart';
import '../services/app_database.dart';

class FocusController extends ChangeNotifier {
  FocusController({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  String? _userId;
  bool _isInitialized = false;

  Timer? _timer;
  FocusTimerMode _mode = FocusTimerMode.focus;
  int _remainingSeconds = FocusTimerMode.focus.defaultMinutes * 60;
  bool _isRunning = false;
  int _completedPomodorosInCycle = 0;

  String? _activeTaskId;
  String? _activeTaskTitle;

  final Map<FocusTimerMode, int> _durationsMinutes = {
    FocusTimerMode.focus: FocusTimerMode.focus.defaultMinutes,
    FocusTimerMode.shortBreak: FocusTimerMode.shortBreak.defaultMinutes,
    FocusTimerMode.longBreak: FocusTimerMode.longBreak.defaultMinutes,
  };

  ProductivityStats _stats = ProductivityStats.empty;
  String? _lastCompletedMessage;

  String? get userId => _userId;
  bool get isInitialized => _isInitialized;
  FocusTimerMode get mode => _mode;
  int get remainingSeconds => _remainingSeconds;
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
  ProductivityStats get stats => _stats;
  String? get lastCompletedMessage => _lastCompletedMessage;

  int durationFor(FocusTimerMode m) => _durationsMinutes[m] ?? m.defaultMinutes;

  Future<void> initializeIfNeeded({required String? userId}) async {
    if (userId == null) return;
    if (_isInitialized && _userId == userId) {
      await refreshStats();
      return;
    }
    _userId = userId;
    _isInitialized = true;
    await refreshStats();
  }

  void clear() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _userId = null;
    _isInitialized = false;
    _activeTaskId = null;
    _activeTaskTitle = null;
    _stats = ProductivityStats.empty;
    notifyListeners();
  }

  void attachTask({required String id, required String title}) {
    _activeTaskId = id;
    _activeTaskTitle = title;
    notifyListeners();
  }

  void detachTask() {
    _activeTaskId = null;
    _activeTaskTitle = null;
    notifyListeners();
  }

  void consumeCompletedMessage() {
    _lastCompletedMessage = null;
  }

  void setMode(FocusTimerMode newMode) {
    if (_mode == newMode) return;
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _mode = newMode;
    _remainingSeconds = durationFor(newMode) * 60;
    notifyListeners();
  }

  void setDurationMinutes(FocusTimerMode targetMode, int minutes) {
    final clamped = minutes.clamp(1, 120);
    _durationsMinutes[targetMode] = clamped;
    if (_mode == targetMode && !_isRunning) {
      _remainingSeconds = clamped * 60;
    }
    notifyListeners();
  }

  void startOrPause() {
    if (_isRunning) {
      _timer?.cancel();
      _timer = null;
      _isRunning = false;
      notifyListeners();
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = totalSeconds;
    }

    _isRunning = true;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _remainingSeconds = totalSeconds;
    notifyListeners();
  }

  Future<void> skip() async {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _advanceModeAfterComplete();
    notifyListeners();
  }

  void _onTick() {
    if (_remainingSeconds > 1) {
      _remainingSeconds--;
      notifyListeners();
      return;
    }
    _remainingSeconds = 0;
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    unawaited(_handleSessionCompleted());
  }

  Future<void> _handleSessionCompleted() async {
    final completedMode = _mode;
    final uid = _userId;
    final duration = durationFor(completedMode);

    if (uid != null && completedMode == FocusTimerMode.focus) {
      final session = FocusSessionModel(
        id: 'focus_${DateTime.now().microsecondsSinceEpoch}',
        userId: uid,
        taskId: _activeTaskId,
        taskTitle: _activeTaskTitle,
        durationMinutes: duration,
        mode: completedMode,
        completedAt: DateTime.now(),
      );
      await _db.insertFocusSession(session);
      _lastCompletedMessage =
          'Sesi fokus $duration menit selesai! Waktunya istirahat.';
    } else if (completedMode != FocusTimerMode.focus) {
      _lastCompletedMessage = 'Istirahat selesai! Siap fokus lagi?';
    }

    _advanceModeAfterComplete();
    await refreshStats();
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

  Future<void> refreshStats() async {
    final uid = _userId;
    if (uid == null) return;

    final now = DateTime.now();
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

    _stats = ProductivityStats(
      currentStreakDays: currentStreak,
      bestStreakDays: bestStreak,
      todayCompletedTasks: todayTasks,
      todayFocusMinutes: todayFocus,
      weekCompletedTasks: weekTasks,
      weekFocusMinutes: weekFocus,
      last7Days: last7Days,
      recentSessions: sessions.where((s) => s.mode == FocusTimerMode.focus).take(10).toList(),
    );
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
    _timer?.cancel();
    super.dispose();
  }
}
