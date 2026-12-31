part of '../app_database.dart';

/// Persisted offline-write mutation for Hihuu Tasks.
class PendingMutation {
  const PendingMutation({
    required this.id,
    required this.userId,
    this.mutationId,
    required this.operation,
    required this.entityId,
    required this.taskListId,
    required this.payloadJson,
    this.status = 'pending',
    this.retryCount = 0,
    this.lastError,
    this.nextRetryAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String userId;

  /// Unique idempotency key sent via `X-Idempotency-Key` on replay.
  final String? mutationId;
  final String operation;
  final String entityId;
  final String taskListId;
  final String payloadJson;

  /// `'pending'` while eligible for replay, or `'failed'` (dead-letter) when
  /// rejected with a permanent error or max retries are exhausted.
  final String status;
  final int retryCount;
  final String? lastError;

  /// Earliest time this mutation may be retried (exponential backoff).
  final DateTime? nextRetryAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isFailed => status == 'failed';

  Map<String, Object?> decodePayload() {
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is Map<String, Object?>) return decoded;
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // Return empty payload if the persisted JSON row is corrupted.
    }
    return const <String, Object?>{};
  }

  /// Replaces exact occurrences of [oldEntityId] in structured task reference
  /// fields (`id`, `parent`, and nested `task.id` / `task.parent`) without
  /// touching user text fields like `title` or `notes`.
  static String remapPayloadEntityId(
    String payloadJson,
    String oldEntityId,
    String newEntityId,
  ) {
    if (oldEntityId == newEntityId || !payloadJson.contains(oldEntityId)) {
      return payloadJson;
    }
    try {
      final decoded = jsonDecode(payloadJson);
      if (decoded is! Map) return payloadJson;
      final map = decoded.map((k, v) => MapEntry(k.toString(), v));
      var changed = false;

      if (map['id'] == oldEntityId) {
        map['id'] = newEntityId;
        changed = true;
      }
      if (map['parent'] == oldEntityId) {
        map['parent'] = newEntityId;
        changed = true;
      }
      final nestedTask = map['task'];
      if (nestedTask is Map) {
        final taskMap = nestedTask.map((k, v) => MapEntry(k.toString(), v));
        var nestedChanged = false;
        if (taskMap['id'] == oldEntityId) {
          taskMap['id'] = newEntityId;
          nestedChanged = true;
        }
        if (taskMap['parent'] == oldEntityId) {
          taskMap['parent'] = newEntityId;
          nestedChanged = true;
        }
        if (nestedChanged) {
          map['task'] = taskMap;
          changed = true;
        }
      }

      return changed ? jsonEncode(map) : payloadJson;
    } catch (_) {
      return payloadJson;
    }
  }

  factory PendingMutation.fromMap(Map<String, Object?> map) {
    final nextRetryRaw = map['next_retry_at'] as String?;
    return PendingMutation(
      id: (map['id'] as num).toInt(),
      userId: map['user_id'] as String? ?? '',
      mutationId: map['mutation_id'] as String?,
      operation: map['operation'] as String? ?? '',
      entityId: map['entity_id'] as String? ?? '',
      taskListId: map['task_list_id'] as String? ?? '',
      payloadJson: map['payload_json'] as String? ?? '{}',
      status: map['status'] as String? ?? 'pending',
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      lastError: map['last_error'] as String?,
      nextRetryAt:
          nextRetryRaw != null ? DateTime.tryParse(nextRetryRaw) : null,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

int _mutationIdSeq = 0;

String _generateMutationId(DateTime now) {
  _mutationIdSeq += 1;
  return 'mut_${now.microsecondsSinceEpoch}_$_mutationIdSeq';
}

extension AppDatabasePendingMutationsDao on AppDatabase {
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    String? mutationId,
    DateTime? now,
  }) async {
    final db = await database;
    final ts = now ?? DateTime.now();
    final stamp = ts.toIso8601String();
    return db.insert('pending_mutations', <String, Object?>{
      'user_id': userId,
      'mutation_id': (mutationId != null && mutationId.isNotEmpty)
          ? mutationId
          : _generateMutationId(ts),
      'operation': operation,
      'entity_id': entityId,
      'task_list_id': taskListId,
      'payload_json': jsonEncode(payload),
      'status': 'pending',
      'retry_count': 0,
      'last_error': null,
      'next_retry_at': null,
      'created_at': stamp,
      'updated_at': stamp,
    });
  }

  Future<List<PendingMutation>> getPendingMutations(
    String userId, {
    bool includeFailed = false,
  }) async {
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      where: includeFailed
          ? 'user_id = ?'
          : "user_id = ? AND status = 'pending'",
      whereArgs: [userId],
      orderBy: 'id ASC',
    );
    return rows.map(PendingMutation.fromMap).toList(growable: false);
  }

  Future<List<PendingMutation>> getFailedMutations(String userId) async {
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      where: "user_id = ? AND status = 'failed'",
      whereArgs: [userId],
      orderBy: 'id ASC',
    );
    return rows.map(PendingMutation.fromMap).toList(growable: false);
  }

  Future<int> getPendingMutationCount(String userId) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM pending_mutations WHERE user_id = ? AND status = 'pending'",
      [userId],
    );
    if (result.isEmpty) return 0;
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<int> getFailedMutationCount(String userId) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM pending_mutations WHERE user_id = ? AND status = 'failed'",
      [userId],
    );
    if (result.isEmpty) return 0;
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? nextRetryAt,
    bool deadLetter = false,
    DateTime? now,
  }) async {
    final db = await database;
    final stamp = (now ?? DateTime.now()).toIso8601String();
    await db.rawUpdate(
      '''
      UPDATE pending_mutations
      SET retry_count = retry_count + 1,
          last_error = ?,
          status = ?,
          next_retry_at = ?,
          updated_at = ?
      WHERE id = ?
      ''',
      [
        error,
        deadLetter ? 'failed' : 'pending',
        deadLetter ? null : nextRetryAt?.toIso8601String(),
        stamp,
        id,
      ],
    );
  }

  /// Moves a dead-lettered mutation back to `'pending'` so the next sync
  /// replay tries it again.
  Future<void> retryFailedMutation(int id, {DateTime? now}) async {
    final db = await database;
    final stamp = (now ?? DateTime.now()).toIso8601String();
    await db.rawUpdate(
      '''
      UPDATE pending_mutations
      SET status = 'pending',
          retry_count = 0,
          next_retry_at = NULL,
          updated_at = ?
      WHERE id = ?
      ''',
      [stamp, id],
    );
  }

  Future<void> deletePendingMutation(int id) async {
    final db = await database;
    await db.delete(
      'pending_mutations',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearPendingMutationsForEntity(
    String userId,
    String entityId,
  ) async {
    final db = await database;
    await db.delete(
      'pending_mutations',
      where: 'user_id = ? AND entity_id = ?',
      whereArgs: [userId, entityId],
    );
  }

  /// Removes all queued mutations belonging to [taskListId] (including
  /// `create_list`/`rename_list`/`delete_list` and any child task mutations).
  Future<void> clearPendingMutationsForTaskList(
    String userId,
    String taskListId,
  ) async {
    final db = await database;
    await db.delete(
      'pending_mutations',
      where: 'user_id = ? AND (task_list_id = ? OR entity_id = ?)',
      whereArgs: [userId, taskListId, taskListId],
    );
  }

  /// Replaces a temporary local task list ID with the confirmed remote list ID
  /// across all remaining queued mutations (`task_list_id`, `entity_id`, and
  /// JSON `taskListId` / `id` reference fields).
  Future<void> remapPendingMutationTaskListId(
    String userId,
    String oldListId,
    String newListId,
  ) async {
    if (oldListId == newListId) return;
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    final batch = db.batch();
    for (final row in rows) {
      final id = (row['id'] as num).toInt();
      final entityId = row['entity_id'] as String? ?? '';
      final taskListId = row['task_list_id'] as String? ?? '';
      final payloadJson = row['payload_json'] as String? ?? '{}';

      final nextEntityId = entityId == oldListId ? newListId : entityId;
      final nextTaskListId = taskListId == oldListId ? newListId : taskListId;
      var nextPayloadJson = payloadJson;
      if (payloadJson.contains(oldListId)) {
        try {
          final decoded = jsonDecode(payloadJson);
          if (decoded is Map) {
            final map = decoded.map((k, v) => MapEntry(k.toString(), v));
            var changed = false;
            if (map['taskListId'] == oldListId) {
              map['taskListId'] = newListId;
              changed = true;
            }
            if (map['id'] == oldListId) {
              map['id'] = newListId;
              changed = true;
            }
            final nestedTask = map['task'];
            if (nestedTask is Map) {
              final taskMap =
                  nestedTask.map((k, v) => MapEntry(k.toString(), v));
              if (taskMap['taskListId'] == oldListId) {
                taskMap['taskListId'] = newListId;
                map['task'] = taskMap;
                changed = true;
              }
            }
            if (changed) {
              nextPayloadJson = jsonEncode(map);
            }
          }
        } catch (_) {
          // Keep original payload if malformed.
        }
      }

      if (nextEntityId != entityId ||
          nextTaskListId != taskListId ||
          nextPayloadJson != payloadJson) {
        batch.update(
          'pending_mutations',
          <String, Object?>{
            'entity_id': nextEntityId,
            'task_list_id': nextTaskListId,
            'payload_json': nextPayloadJson,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
    await batch.commit(noResult: true);
  }

  /// Returns `true` when [entityId] still has an unsynced `'create'` or
  /// `'create_list'` mutation queued in the outbox (so deleting it locally
  /// can drop the pending mutations instead of issuing a remote DELETE).
  Future<bool> hasPendingCreateMutation(String userId, String entityId) async {
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      columns: ['id'],
      where:
          "user_id = ? AND entity_id = ? AND status = 'pending' AND operation IN ('create', 'create_list')",
      whereArgs: [userId, entityId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> clearAllPendingMutations(String userId) async {
    final db = await database;
    await db.delete(
      'pending_mutations',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  /// Replaces a temporary local task ID with the confirmed remote task ID
  /// across all remaining queued mutations (both `entity_id` and JSON
  /// reference fields).
  Future<void> remapPendingMutationEntityId(
    String userId,
    String oldEntityId,
    String newEntityId,
  ) async {
    if (oldEntityId == newEntityId) return;
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    final batch = db.batch();
    for (final row in rows) {
      final id = (row['id'] as num).toInt();
      final entityId = row['entity_id'] as String? ?? '';
      final payloadJson = row['payload_json'] as String? ?? '{}';
      final nextEntityId = entityId == oldEntityId ? newEntityId : entityId;
      final nextPayloadJson = PendingMutation.remapPayloadEntityId(
        payloadJson,
        oldEntityId,
        newEntityId,
      );
      if (nextEntityId != entityId || nextPayloadJson != payloadJson) {
        batch.update(
          'pending_mutations',
          <String, Object?>{
            'entity_id': nextEntityId,
            'payload_json': nextPayloadJson,
          },
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    }
    await batch.commit(noResult: true);
  }
}
