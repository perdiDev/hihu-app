import 'package:shared_preferences/shared_preferences.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import 'app_database.dart';
import 'backend_habits_client.dart';
import 'offline_sync_queue.dart';

class HabitsPullResult {
  const HabitsPullResult({
    this.changed = false,
    this.habitsUpserted = 0,
    this.habitsDeleted = 0,
    this.logsUpserted = 0,
    this.logsDeleted = 0,
    this.replayedCount = 0,
    this.remainingPendingCount = 0,
  });

  final bool changed;
  final int habitsUpserted;
  final int habitsDeleted;
  final int logsUpserted;
  final int logsDeleted;
  final int replayedCount;
  final int remainingPendingCount;
}

/// Minimal storage contract for [HabitsSyncService], enabling pure-Dart
/// unit tests without SQLite FFI (since [AppDatabase] DAOs are extension methods).
abstract interface class HabitsSyncStore {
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
  Future<void> upsertHabit(HabitModel habit);
  Future<void> deleteHabit(String userId, String habitId);
  Future<List<HabitLogModel>> getHabitLogs(String userId, {String? sinceDateKey});
  Future<void> upsertHabitLog(HabitLogModel log);
  Future<void> deleteHabitLog(String userId, String habitId, String dateKey);
}

class _AppDatabaseHabitsStore implements HabitsSyncStore {
  _AppDatabaseHabitsStore(this._db);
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
  Future<void> upsertHabit(HabitModel habit) => _db.upsertHabit(habit);

  @override
  Future<void> deleteHabit(String userId, String habitId) =>
      _db.deleteHabit(userId, habitId);

  @override
  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) =>
      _db.getHabitLogs(userId, sinceDateKey: sinceDateKey);

  @override
  Future<void> upsertHabitLog(HabitLogModel log) => _db.upsertHabitLog(log);

  @override
  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) =>
      _db.deleteHabitLog(userId, habitId, dateKey);
}

/// Offline-first sync helper for native Habits (`/v1/habits`) and Habit Logs
/// (`/v1/habit-logs`) on `hihuu-backend`.
///
/// Reuses SQLite `pending_mutations` with dedicated `task_list_id` buckets
/// (`__habits__`, `__habit_logs__`).
class HabitsSyncService {
  HabitsSyncService({
    AppDatabase? db,
    HabitsSyncStore? store,
    BackendHabitsClient? client,
  })  : _db = store ?? _AppDatabaseHabitsStore(db ?? AppDatabase.instance),
        _client = client ?? BackendHabitsClient();

  static const String habitsBucket = '__habits__';
  static const String habitLogsBucket = '__habit_logs__';

  static const String opHabitUpsert = 'habit_upsert';
  static const String opHabitDelete = 'habit_delete';
  static const String opHabitLogUpsert = 'habit_log_upsert';
  static const String opHabitLogDelete = 'habit_log_delete';

  static const String _habitsCursorPrefix = 'habits_sync_cursor_';
  static const String _habitLogsCursorPrefix = 'habit_logs_sync_cursor_';

  final HabitsSyncStore _db;
  final BackendHabitsClient _client;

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

  Future<void> _queueMutation({
    required String userId,
    required String bucket,
    required String entityId,
    required String operation,
    required Map<String, Object?> payload,
  }) async {
    await _db.clearPendingMutationsForEntity(userId, entityId);
    await _db.enqueuePendingMutation(
      userId: userId,
      entityId: entityId,
      taskListId: bucket,
      operation: operation,
      payload: payload,
    );
  }

  Future<void> pushHabitUpsert(HabitModel habit) async {
    if (!isConfigured || habit.userId.isEmpty) return;
    try {
      try {
        await _client.updateHabit(habit);
      } catch (e) {
        if (_isNotFoundError(e)) {
          await _client.createHabit(habit);
        } else {
          rethrow;
        }
      }
      await _db.clearPendingMutationsForEntity(habit.userId, habit.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _queueMutation(
          userId: habit.userId,
          bucket: habitsBucket,
          entityId: habit.id,
          operation: opHabitUpsert,
          payload: habit.toMap(),
        );
      }
    }
  }

  Future<void> pushHabitDelete(String userId, String habitId) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _client.deleteHabit(habitId);
      await _db.clearPendingMutationsForEntity(userId, habitId);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _db.clearPendingMutationsForEntity(userId, habitId);
        return;
      }
      if (_shouldQueueError(e)) {
        await _queueMutation(
          userId: userId,
          bucket: habitsBucket,
          entityId: habitId,
          operation: opHabitDelete,
          payload: {'id': habitId},
        );
      }
    }
  }

  Future<void> pushHabitLogUpsert(HabitLogModel log) async {
    if (!isConfigured || log.userId.isEmpty) return;
    try {
      await _client.upsertHabitLog(log);
      await _db.clearPendingMutationsForEntity(log.userId, log.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _queueMutation(
          userId: log.userId,
          bucket: habitLogsBucket,
          entityId: log.id,
          operation: opHabitLogUpsert,
          payload: log.toMap(),
        );
      }
    }
  }

  Future<void> pushHabitLogDelete(
    String userId,
    String logId, {
    String? habitId,
    String? dateKey,
  }) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _client.deleteHabitLog(logId);
      await _db.clearPendingMutationsForEntity(userId, logId);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _db.clearPendingMutationsForEntity(userId, logId);
        return;
      }
      if (_shouldQueueError(e)) {
        await _queueMutation(
          userId: userId,
          bucket: habitLogsBucket,
          entityId: logId,
          operation: opHabitLogDelete,
          payload: {
            'id': logId,
            if (habitId != null) 'habit_id': habitId,
            if (dateKey != null) 'date_key': dateKey,
          },
        );
      }
    }
  }

  Future<({int replayed, int remaining, Set<String> pendingIds})>
      _replayBucket(String userId, String bucket) async {
    final allQueued = await _db.getPendingMutations(userId);
    final queued = allQueued
        .where((m) => m.taskListId == bucket)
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
          case opHabitUpsert:
            final habit = HabitModel.fromMap(m.decodePayload());
            try {
              await _client.updateHabit(habit);
            } catch (e) {
              if (_isNotFoundError(e)) {
                await _client.createHabit(habit);
              } else {
                rethrow;
              }
            }
          case opHabitDelete:
            try {
              await _client.deleteHabit(m.entityId);
            } catch (e) {
              if (!_isNotFoundError(e)) rethrow;
            }
          case opHabitLogUpsert:
            final log = HabitLogModel.fromMap(m.decodePayload());
            await _client.upsertHabitLog(log);
          case opHabitLogDelete:
            try {
              await _client.deleteHabitLog(m.entityId);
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

  Future<HabitsPullResult> pullAll(String userId) async {
    if (!isConfigured || userId.isEmpty) return const HabitsPullResult();

    final habitsReplay = await _replayBucket(userId, habitsBucket);
    final logsReplay = await _replayBucket(userId, habitLogsBucket);

    final prefs = await SharedPreferences.getInstance();
    final habitsCursorKey = '$_habitsCursorPrefix$userId';
    final logsCursorKey = '$_habitLogsCursorPrefix$userId';
    final habitsCursor = prefs.getInt(habitsCursorKey);
    final logsCursor = prefs.getInt(logsCursorKey);

    var changed = false;
    var habitsUpserted = 0;
    var habitsDeleted = 0;
    var logsUpserted = 0;
    var logsDeleted = 0;

    final habitsRes = await _client.fetchHabits(
      updatedSince: habitsCursor,
      includeDeleted: true,
      userId: userId,
    );
    for (final habit in habitsRes.habits) {
      if (habitsReplay.pendingIds.contains(habit.id)) continue;
      await _db.upsertHabit(habit);
      habitsUpserted++;
      changed = true;
    }
    for (final deletedId in habitsRes.deletedIds) {
      if (habitsReplay.pendingIds.contains(deletedId)) continue;
      await _db.deleteHabit(userId, deletedId);
      habitsDeleted++;
      changed = true;
    }
    if (habitsRes.serverTime > 0) {
      await prefs.setInt(habitsCursorKey, habitsRes.serverTime);
    }

    final logsRes = await _client.fetchHabitLogs(
      updatedSince: logsCursor,
      includeDeleted: true,
      userId: userId,
    );
    final localLogs = await _db.getHabitLogs(userId);
    final logById = {for (final l in localLogs) l.id: l};
    for (final log in logsRes.logs) {
      if (logsReplay.pendingIds.contains(log.id)) continue;
      await _db.upsertHabitLog(log);
      logsUpserted++;
      changed = true;
    }
    for (final deletedId in logsRes.deletedIds) {
      if (logsReplay.pendingIds.contains(deletedId)) continue;
      final existing = logById[deletedId];
      if (existing != null) {
        await _db.deleteHabitLog(userId, existing.habitId, existing.dateKey);
        logsDeleted++;
        changed = true;
      }
    }
    if (logsRes.serverTime > 0) {
      await prefs.setInt(logsCursorKey, logsRes.serverTime);
    }

    return HabitsPullResult(
      changed: changed,
      habitsUpserted: habitsUpserted,
      habitsDeleted: habitsDeleted,
      logsUpserted: logsUpserted,
      logsDeleted: logsDeleted,
      replayedCount: habitsReplay.replayed + logsReplay.replayed,
      remainingPendingCount: habitsReplay.remaining + logsReplay.remaining,
    );
  }
}
