part of '../app_database.dart';

extension AppDatabaseHabitsDao on AppDatabase {
  Future<List<HabitModel>> getHabits(String userId) async {
    final db = await database;
    final rows = await db.query(
      'habits',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(HabitModel.fromMap).toList();
  }

  Future<void> upsertHabit(HabitModel habit) async {
    final db = await database;
    final map = habit.toMap();
    final columns = map.keys.toList(growable: false);
    final placeholders = List.filled(columns.length, '?').join(', ');
    final updateAssignments = columns
        .where((c) => c != 'id')
        .map((c) => '$c = excluded.$c')
        .join(', ');
    // Use INSERT ... ON CONFLICT DO UPDATE instead of ConflictAlgorithm.replace
    // so SQLite updates in place and does NOT fire ON DELETE CASCADE on `habit_logs`.
    await db.rawInsert(
      '''
      INSERT INTO habits (${columns.join(', ')})
      VALUES ($placeholders)
      ON CONFLICT(id) DO UPDATE SET $updateAssignments
      ''',
      columns.map((c) => map[c]).toList(growable: false),
    );
  }

  Future<void> updateHabitsSortOrder(
    String userId,
    List<({String id, int sortOrder})> updates,
  ) async {
    if (updates.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final item in updates) {
        batch.update(
          'habits',
          {'sort_order': item.sortOrder},
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, item.id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deleteHabit(String userId, String habitId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(
        'habit_logs',
        where: 'user_id = ? AND habit_id = ?',
        whereArgs: [userId, habitId],
      );
      await txn.delete(
        'habits',
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, habitId],
      );
    });
  }

  Future<void> emptyHabitTrash(String userId) async {
    final db = await database;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'habits',
        columns: ['id'],
        where: 'user_id = ? AND is_trashed = 1',
        whereArgs: [userId],
      );
      for (final row in rows) {
        final id = row['id'] as String;
        await txn.delete(
          'habit_logs',
          where: 'user_id = ? AND habit_id = ?',
          whereArgs: [userId, id],
        );
      }
      await txn.delete(
        'habits',
        where: 'user_id = ? AND is_trashed = 1',
        whereArgs: [userId],
      );
    });
  }

  Future<int> purgeExpiredTrashedHabits(
    String userId,
    DateTime cutoff,
  ) async {
    final db = await database;
    final cutoffIso = cutoff.toIso8601String();
    var removed = 0;
    await db.transaction((txn) async {
      final rows = await txn.query(
        'habits',
        columns: ['id'],
        where:
            'user_id = ? AND is_trashed = 1 AND COALESCE(trashed_at, updated_at) < ?',
        whereArgs: [userId, cutoffIso],
      );
      for (final row in rows) {
        final id = row['id'] as String;
        await txn.delete(
          'habit_logs',
          where: 'user_id = ? AND habit_id = ?',
          whereArgs: [userId, id],
        );
      }
      removed = await txn.delete(
        'habits',
        where:
            'user_id = ? AND is_trashed = 1 AND COALESCE(trashed_at, updated_at) < ?',
        whereArgs: [userId, cutoffIso],
      );
    });
    return removed;
  }

  Future<List<HabitLogModel>> getHabitLogs(
    String userId, {
    String? sinceDateKey,
  }) async {
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      where: sinceDateKey != null
          ? 'user_id = ? AND date_key >= ?'
          : 'user_id = ?',
      whereArgs: sinceDateKey != null ? [userId, sinceDateKey] : [userId],
      orderBy: 'date_key DESC',
    );
    return rows.map(HabitLogModel.fromMap).toList();
  }

  Future<void> upsertHabitLog(HabitLogModel log) async {
    final db = await database;
    await db.insert(
      'habit_logs',
      log.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteHabitLog(
    String userId,
    String habitId,
    String dateKey,
  ) async {
    final db = await database;
    await db.delete(
      'habit_logs',
      where: 'user_id = ? AND habit_id = ? AND date_key = ?',
      whereArgs: [userId, habitId, dateKey],
    );
  }
}
