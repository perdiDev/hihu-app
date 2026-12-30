part of '../app_database.dart';

/// Persisted offline-write mutation for Google Tasks.
class PendingMutation {
  const PendingMutation({
    required this.id,
    required this.userId,
    required this.operation,
    required this.entityId,
    required this.taskListId,
    required this.payloadJson,
    this.retryCount = 0,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String userId;
  final String operation;
  final String entityId;
  final String taskListId;
  final String payloadJson;
  final int retryCount;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;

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
    return PendingMutation(
      id: (map['id'] as num).toInt(),
      userId: map['user_id'] as String? ?? '',
      operation: map['operation'] as String? ?? '',
      entityId: map['entity_id'] as String? ?? '',
      taskListId: map['task_list_id'] as String? ?? '',
      payloadJson: map['payload_json'] as String? ?? '{}',
      retryCount: (map['retry_count'] as num?)?.toInt() ?? 0,
      lastError: map['last_error'] as String?,
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

extension AppDatabasePendingMutationsDao on AppDatabase {
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    DateTime? now,
  }) async {
    final db = await database;
    final stamp = (now ?? DateTime.now()).toIso8601String();
    return db.insert('pending_mutations', <String, Object?>{
      'user_id': userId,
      'operation': operation,
      'entity_id': entityId,
      'task_list_id': taskListId,
      'payload_json': jsonEncode(payload),
      'retry_count': 0,
      'last_error': null,
      'created_at': stamp,
      'updated_at': stamp,
    });
  }

  Future<List<PendingMutation>> getPendingMutations(String userId) async {
    final db = await database;
    final rows = await db.query(
      'pending_mutations',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'id ASC',
    );
    return rows.map(PendingMutation.fromMap).toList(growable: false);
  }

  Future<int> getPendingMutationCount(String userId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM pending_mutations WHERE user_id = ?',
      [userId],
    );
    if (result.isEmpty) return 0;
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? now,
  }) async {
    final db = await database;
    final stamp = (now ?? DateTime.now()).toIso8601String();
    await db.rawUpdate(
      '''
      UPDATE pending_mutations
      SET retry_count = retry_count + 1, last_error = ?, updated_at = ?
      WHERE id = ?
      ''',
      [error, stamp, id],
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
