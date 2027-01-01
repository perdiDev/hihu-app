import 'package:shared_preferences/shared_preferences.dart';
import '../models/focus_session_model.dart';
import 'app_database.dart';
import 'backend_focus_client.dart';
import 'offline_sync_queue.dart';

class FocusPullResult {
  const FocusPullResult({
    this.changed = false,
    this.upsertedCount = 0,
    this.deletedCount = 0,
    this.replayedCount = 0,
    this.remainingPendingCount = 0,
  });

  final bool changed;
  final int upsertedCount;
  final int deletedCount;
  final int replayedCount;
  final int remainingPendingCount;
}

/// Minimal storage contract for [FocusSyncService], enabling pure-Dart
/// unit tests without SQLite FFI (since [AppDatabase] DAOs are extension methods).
abstract interface class FocusSyncStore {
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    DateTime? now,
  });
  Future<List<PendingMutation>> getPendingMutations(String userId);
  Future<void> clearPendingMutationsForEntity(String userId, String entityId);
  Future<void> deletePendingMutation(int id);
  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? nextRetryAt,
    bool deadLetter = false,
    DateTime? now,
  });
  Future<void> insertFocusSession(FocusSessionModel session);
  Future<int> deleteFocusSession(String userId, String sessionId);
}

class _AppDatabaseFocusStore implements FocusSyncStore {
  _AppDatabaseFocusStore(this._db);
  final AppDatabase _db;

  @override
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    DateTime? now,
  }) =>
      _db.enqueuePendingMutation(
        userId: userId,
        operation: operation,
        entityId: entityId,
        taskListId: taskListId,
        payload: payload,
        now: now,
      );

  @override
  Future<List<PendingMutation>> getPendingMutations(String userId) =>
      _db.getPendingMutations(userId);

  @override
  Future<void> clearPendingMutationsForEntity(String userId, String entityId) =>
      _db.clearPendingMutationsForEntity(userId, entityId);

  @override
  Future<void> deletePendingMutation(int id) => _db.deletePendingMutation(id);

  @override
  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? nextRetryAt,
    bool deadLetter = false,
    DateTime? now,
  }) =>
      _db.markPendingMutationFailed(
        id,
        error,
        nextRetryAt: nextRetryAt,
        deadLetter: deadLetter,
        now: now,
      );

  @override
  Future<void> insertFocusSession(FocusSessionModel session) =>
      _db.insertFocusSession(session);

  @override
  Future<int> deleteFocusSession(String userId, String sessionId) async {
    final db = await _db.database;
    return db.delete(
      'focus_sessions',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, sessionId],
    );
  }
}

/// Offline-first sync helper for native Focus Sessions (`/v1/focus-sessions`).
/// Reuses SQLite `pending_mutations` with bucket `__focus_sessions__`.
class FocusSyncService {
  FocusSyncService({
    AppDatabase? db,
    FocusSyncStore? store,
    BackendFocusClient? client,
  })  : _db = store ?? _AppDatabaseFocusStore(db ?? AppDatabase.instance),
        _client = client ?? BackendFocusClient();

  static const String focusBucket = '__focus_sessions__';
  static const String opFocusUpsert = 'focus_upsert';
  static const String opFocusDelete = 'focus_delete';
  static const String _cursorPrefix = 'focus_sync_cursor_';

  final FocusSyncStore _db;
  final BackendFocusClient _client;

  bool get isConfigured => _client.isConfigured;

  static bool _isNotFoundError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('not found') || msg.contains('404');
  }

  static bool _isUnauthenticatedError(Object error) {
    return error is StateError && error.message.contains('Belum login');
  }

  static bool _shouldQueueError(Object error) {
    return OfflineSyncQueue.isRetryableNetworkError(error) ||
        _isUnauthenticatedError(error);
  }

  Future<void> pushSessionUpsert(FocusSessionModel session) async {
    if (!isConfigured || session.userId.isEmpty) return;
    try {
      await _client.upsertFocusSession(session);
      await _db.clearPendingMutationsForEntity(session.userId, session.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(session.userId, session.id);
        await _db.enqueuePendingMutation(
          userId: session.userId,
          operation: opFocusUpsert,
          entityId: session.id,
          taskListId: focusBucket,
          payload: session.toMap(),
        );
      }
    }
  }

  Future<void> pushSessionDelete(String userId, String sessionId) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _client.deleteFocusSession(sessionId);
      await _db.clearPendingMutationsForEntity(userId, sessionId);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _db.clearPendingMutationsForEntity(userId, sessionId);
        return;
      }
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, sessionId);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opFocusDelete,
          entityId: sessionId,
          taskListId: focusBucket,
          payload: {'id': sessionId},
        );
      }
    }
  }

  Future<({int replayed, int remaining, Set<String> pendingIds})> _replay(
    String userId,
  ) async {
    final allQueued = await _db.getPendingMutations(userId);
    final queued = allQueued
        .where((m) => m.taskListId == focusBucket)
        .toList(growable: false);
    var replayed = 0;
    final pendingIds = <String>{};
    final now = DateTime.now();
    const maxRetries = 5;

    for (final m in queued) {
      if (m.nextRetryAt != null && m.nextRetryAt!.isAfter(now)) {
        pendingIds.add(m.entityId);
        continue;
      }
      try {
        switch (m.operation) {
          case opFocusUpsert:
            final session = FocusSessionModel.fromMap(m.decodePayload());
            await _client.upsertFocusSession(session);
          case opFocusDelete:
            try {
              await _client.deleteFocusSession(m.entityId);
            } catch (e) {
              if (!_isNotFoundError(e)) rethrow;
            }
          default:
            continue;
        }
        await _db.deletePendingMutation(m.id);
        replayed++;
      } catch (e) {
        if (_shouldQueueError(e)) {
          await _db.markPendingMutationFailed(
            m.id,
            e.toString(),
            nextRetryAt:
                DateTime.now().add(OfflineSyncQueue.backoffDelay(m.retryCount)),
          );
          pendingIds.add(m.entityId);
        } else {
          final shouldDeadLetter = OfflineSyncQueue.isPermanentError(e) ||
              m.retryCount + 1 >= maxRetries;
          await _db.markPendingMutationFailed(
            m.id,
            e.toString(),
            nextRetryAt: shouldDeadLetter
                ? null
                : DateTime.now()
                    .add(OfflineSyncQueue.backoffDelay(m.retryCount)),
            deadLetter: shouldDeadLetter,
          );
          if (!shouldDeadLetter) {
            pendingIds.add(m.entityId);
          }
        }
      }
    }

    return (
      replayed: replayed,
      remaining: pendingIds.length,
      pendingIds: pendingIds,
    );
  }

  Future<FocusPullResult> pullAll(String userId) async {
    if (!isConfigured || userId.isEmpty) return const FocusPullResult();

    final replay = await _replay(userId);
    final prefs = await SharedPreferences.getInstance();
    final cursorKey = '$_cursorPrefix$userId';
    final cursor = prefs.getInt(cursorKey);

    final res = await _client.fetchFocusSessions(
      updatedSince: cursor,
      includeDeleted: true,
      userId: userId,
    );

    var changed = false;
    var upserted = 0;
    for (final session in res.sessions) {
      if (replay.pendingIds.contains(session.id)) continue;
      await _db.insertFocusSession(session);
      upserted++;
      changed = true;
    }

    var deleted = 0;
    if (res.deletedIds.isNotEmpty) {
      for (final deletedId in res.deletedIds) {
        if (replay.pendingIds.contains(deletedId)) continue;
        final count = await _db.deleteFocusSession(userId, deletedId);
        if (count > 0) {
          deleted++;
          changed = true;
        }
      }
    }

    if (res.serverTime > 0) {
      await prefs.setInt(cursorKey, res.serverTime);
    }

    return FocusPullResult(
      changed: changed,
      upsertedCount: upserted,
      deletedCount: deleted,
      replayedCount: replay.replayed,
      remainingPendingCount: replay.remaining,
    );
  }
}
