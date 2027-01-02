import 'package:flutter/foundation.dart';
import '../services/app_database.dart';
import '../services/realtime_sync_service.dart';

enum AppSyncStatus {
  localOnly,
  syncing,
  pending,
  error,
  synced,
  offline,
}

/// Minimal pending-mutation store contract for [SyncStatusController], enabling
/// pure-Dart unit tests without SQLite FFI (since [AppDatabase] DAOs are
/// extension methods).
abstract interface class SyncStatusPendingStore {
  Future<List<PendingMutation>> getPendingMutations(
    String userId, {
    bool includeFailed = false,
  });
  Future<void> clearAllPendingMutations(String userId);
  Future<void> retryFailedMutation(int id);
  Future<void> deletePendingMutation(int id);
}

class _AppDatabaseSyncStatusStore implements SyncStatusPendingStore {
  _AppDatabaseSyncStatusStore(this._db);
  final AppDatabase _db;

  @override
  Future<List<PendingMutation>> getPendingMutations(
    String userId, {
    bool includeFailed = false,
  }) =>
      _db.getPendingMutations(userId, includeFailed: includeFailed);

  @override
  Future<void> clearAllPendingMutations(String userId) =>
      _db.clearAllPendingMutations(userId);

  @override
  Future<void> retryFailedMutation(int id) => _db.retryFailedMutation(id);

  @override
  Future<void> deletePendingMutation(int id) => _db.deletePendingMutation(id);
}

/// Tracks the overall native cloud sync state (WebSocket connectivity, active
/// sync runs, and pending offline mutations across tasks, notes, journals,
/// habits, and focus sessions) for the subtle header icon indicator.
class SyncStatusController extends ChangeNotifier {
  SyncStatusController({
    AppDatabase? database,
    SyncStatusPendingStore? pendingStore,
  }) : _db = pendingStore ??
            _AppDatabaseSyncStatusStore(database ?? AppDatabase.instance);

  final SyncStatusPendingStore _db;

  bool _isCloudEnabled = false;
  bool _isRealtimeConnected = false;
  bool _isDeviceOffline = false;
  bool _isSyncing = false;
  int _pendingCount = 0;
  List<PendingMutation> _pendingItems = const [];
  Map<String, int> _pendingByDomain = const {};
  DateTime? _lastSyncedAt;
  String? _lastError;

  bool get isCloudEnabled => _isCloudEnabled;
  bool get isRealtimeConnected => _isRealtimeConnected;
  bool get isDeviceOffline => _isDeviceOffline;
  bool get isSyncing => _isSyncing;
  int get pendingCount => _pendingCount;
  List<PendingMutation> get pendingItems => _pendingItems;
  List<PendingMutation> get deadLetterItems =>
      _pendingItems.where((m) => m.isFailed).toList(growable: false);
  int get deadLetterCount => _pendingItems.where((m) => m.isFailed).length;
  int get failedPendingCount =>
      _pendingItems.where((m) => m.lastError != null && m.lastError!.isNotEmpty).length;
  Map<String, int> get pendingByDomain => _pendingByDomain;
  DateTime? get lastSyncedAt => _lastSyncedAt;
  String? get lastError => _lastError;

  AppSyncStatus get status {
    if (!_isCloudEnabled) return AppSyncStatus.localOnly;
    if (_isDeviceOffline) return AppSyncStatus.offline;
    if (_isSyncing) return AppSyncStatus.syncing;
    if (deadLetterCount > 0) return AppSyncStatus.error;
    if (_pendingCount > 0) return AppSyncStatus.pending;
    if (_lastError != null && _lastError!.isNotEmpty) {
      return AppSyncStatus.error;
    }
    if (_isRealtimeConnected) return AppSyncStatus.synced;
    return AppSyncStatus.offline;
  }

  void setCloudEnabled(bool enabled) {
    if (_isCloudEnabled == enabled) return;
    _isCloudEnabled = enabled;
    if (!enabled) {
      _isRealtimeConnected = false;
      _isSyncing = false;
      _pendingCount = 0;
      _pendingItems = const [];
      _pendingByDomain = const {};
      _lastError = null;
    }
    notifyListeners();
  }

  void updateConnectionState(RealtimeConnectionState state) {
    final connected = state == RealtimeConnectionState.connected;
    if (_isRealtimeConnected == connected) return;
    _isRealtimeConnected = connected;
    notifyListeners();
  }

  void updateDeviceOffline(bool offline) {
    if (_isDeviceOffline == offline) return;
    _isDeviceOffline = offline;
    if (offline) {
      _isSyncing = false;
    }
    notifyListeners();
  }

  void beginSync() {
    if (_isSyncing) return;
    _isSyncing = true;
    notifyListeners();
  }

  void endSync({String? error}) {
    _isSyncing = false;
    _lastError = error;
    if (error == null) {
      _lastSyncedAt = DateTime.now();
    }
    notifyListeners();
  }

  static String domainLabelForBucket(String taskListId) {
    return switch (taskListId) {
      '__notes__' => 'Notes',
      '__journals__' => 'Journal',
      '__journal_templates__' => 'Journal Templates',
      '__habits__' => 'Habits',
      '__habit_logs__' => 'Habit Logs',
      '__focus_sessions__' => 'Focus',
      '__calendar_events__' => 'Calendar',
      _ => 'Tasks',
    };
  }

  Future<void> refreshPendingCount(String? userId) async {
    if (!_isCloudEnabled ||
        userId == null ||
        userId.isEmpty ||
        userId == 'local_guest') {
      if (_pendingCount != 0 ||
          _pendingByDomain.isNotEmpty ||
          _pendingItems.isNotEmpty) {
        _pendingCount = 0;
        _pendingItems = const [];
        _pendingByDomain = const {};
        notifyListeners();
      }
      return;
    }
    try {
      final all = await _db.getPendingMutations(userId, includeFailed: true);
      final breakdown = <String, int>{};
      var activePending = 0;
      for (final m in all) {
        final label = domainLabelForBucket(m.taskListId);
        breakdown[label] = (breakdown[label] ?? 0) + 1;
        if (!m.isFailed) {
          activePending += 1;
        }
      }
      if (activePending != _pendingCount ||
          !mapEquals(breakdown, _pendingByDomain) ||
          !_samePendingSnapshots(all, _pendingItems)) {
        _pendingCount = activePending;
        _pendingItems = List.unmodifiable(all);
        _pendingByDomain = Map.unmodifiable(breakdown);
        notifyListeners();
      }
    } catch (_) {
      // Non-critical UI telemetry; keep last known value.
    }
  }

  static bool _samePendingSnapshots(
    List<PendingMutation> a,
    List<PendingMutation> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id ||
          a[i].status != b[i].status ||
          a[i].retryCount != b[i].retryCount ||
          a[i].lastError != b[i].lastError) {
        return false;
      }
    }
    return true;
  }

  Future<void> retryFailedMutation(String? userId, int mutationId) async {
    await _db.retryFailedMutation(mutationId);
    await refreshPendingCount(userId);
  }

  Future<void> dismissFailedMutation(String? userId, int mutationId) async {
    await _db.deletePendingMutation(mutationId);
    await refreshPendingCount(userId);
  }

  Future<void> clearPendingQueue(String? userId) async {
    if (userId == null || userId.isEmpty || userId == 'local_guest') return;
    await _db.clearAllPendingMutations(userId);
    _pendingCount = 0;
    _pendingItems = const [];
    _pendingByDomain = const {};
    _lastError = null;
    notifyListeners();
  }
}
