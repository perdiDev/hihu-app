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
    await db.insert(
      'habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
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
