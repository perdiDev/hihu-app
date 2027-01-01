part of '../app_database.dart';

extension AppDatabaseSessionDao on AppDatabase {
  // ---------------------------------------------------------------------------
  // Sessions
  // ---------------------------------------------------------------------------

  Future<UserSession?> getActiveSession() async {
    final db = await database;
    final rows = await db.query(
      'sessions',
      where: 'is_active = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserSession.fromMap(rows.first);
  }

  Future<void> saveSession(UserSession session) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('sessions', {'is_active': 0});
      await txn.insert(
        'sessions',
        session.copyWith(isActive: true).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> updateSessionLastActiveList(String userId, String listId) async {
    final db = await database;
    await db.update(
      'sessions',
      {'last_active_list_id': listId},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> updateSessionCalendarAccess(String userId, bool granted) async {
    final db = await database;
    await db.update(
      'sessions',
      {'has_calendar_access': granted ? 1 : 0},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> touchSessionVerified(String userId, DateTime verifiedAt) async {
    final db = await database;
    await db.update(
      'sessions',
      {'last_verified_at': verifiedAt.toIso8601String()},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> clearSessionAndUserData({String? userId}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (userId != null) {
        await txn.delete('tasks', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('task_lists', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'calendar_events',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete('calendars', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('notes', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'journals',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete(
          'journal_templates',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete(
          'habit_logs',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete('habits', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'trashed_tasks',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete(
          'focus_sessions',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete(
          'pending_mutations',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete('sessions', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'sync_meta',
          where: 'key LIKE ?',
          whereArgs: ['$userId:%'],
        );
      } else {
        await txn.delete('tasks');
        await txn.delete('task_lists');
        await txn.delete('calendar_events');
        await txn.delete('calendars');
        await txn.delete('notes');
        await txn.delete('journals');
        await txn.delete('journal_templates');
        await txn.delete('habit_logs');
        await txn.delete('habits');
        await txn.delete('trashed_tasks');
        await txn.delete('focus_sessions');
        await txn.delete('pending_mutations');
        await txn.delete('sessions');
        await txn.delete('sync_meta');
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Sync Metadata
  // ---------------------------------------------------------------------------

  Future<DateTime?> getLastSyncTime(String key) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['value'] as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<void> setLastSyncTime(String key, DateTime syncedAt) async {
    final db = await database;
    final iso = syncedAt.toIso8601String();
    await db.insert(
      'sync_meta',
      {'key': key, 'value': iso, 'updated_at': iso},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getIdOrder(String key) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return const [];
    final raw = rows.first['value'] as String?;
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
    } catch (_) {
      // Ignore malformed order cache.
    }
    return const [];
  }

  Future<void> setIdOrder(String key, List<String> ids) async {
    final db = await database;
    final iso = DateTime.now().toIso8601String();
    await db.insert(
      'sync_meta',
      {'key': key, 'value': jsonEncode(ids), 'updated_at': iso},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSyncMetaKey(String key) async {
    final db = await database;
    await db.delete(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
    );
  }
}
