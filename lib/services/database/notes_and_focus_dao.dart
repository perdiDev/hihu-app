part of '../app_database.dart';

extension AppDatabaseNotesAndFocusDao on AppDatabase {
  // ---------------------------------------------------------------------------
  // Notes
  // ---------------------------------------------------------------------------

  Future<List<NoteModel>> getNotes(String userId) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(NoteModel.fromMap).toList();
  }

  Future<void> upsertNote(String userId, NoteModel note) async {
    final db = await database;
    await db.insert(
      'notes',
      note.toMap(userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteNotePermanently(String userId, String noteId) async {
    final db = await database;
    await db.delete(
      'notes',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, noteId],
    );
  }

  Future<void> emptyNoteTrash(String userId) async {
    final db = await database;
    await db.delete(
      'notes',
      where: 'user_id = ? AND is_trashed = 1',
      whereArgs: [userId],
    );
  }

  Future<int> purgeExpiredTrashedNotes(String userId, DateTime cutoff) async {
    final db = await database;
    return db.delete(
      'notes',
      where:
          'user_id = ? AND is_trashed = 1 AND COALESCE(trashed_at, updated_at) < ?',
      whereArgs: [userId, cutoff.toIso8601String()],
    );
  }

  // ---------------------------------------------------------------------------
  // Focus Sessions (Pomodoro & Productivity Stats)
  // ---------------------------------------------------------------------------

  Future<void> insertFocusSession(FocusSessionModel session) async {
    final db = await database;
    await db.insert(
      'focus_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Atomically imports backup notes, focus sessions, habits, and journals in a single transaction.
  Future<void> importBackupData(
    String userId, {
    required List<NoteModel> notes,
    required List<FocusSessionModel> focusSessions,
    List<HabitModel> habits = const [],
    List<HabitLogModel> habitLogs = const [],
    List<JournalTemplateModel> journalTemplates = const [],
    List<JournalEntryModel> journals = const [],
  }) async {
    if (notes.isEmpty &&
        focusSessions.isEmpty &&
        habits.isEmpty &&
        habitLogs.isEmpty &&
        journalTemplates.isEmpty &&
        journals.isEmpty) {
      return;
    }
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final note in notes) {
        batch.insert(
          'notes',
          note.toMap(userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final session in focusSessions) {
        batch.insert(
          'focus_sessions',
          session.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final habit in habits) {
        final m = habit.toMap(overrideUserId: userId);
        // Use ON CONFLICT DO UPDATE (not ConflictAlgorithm.replace) so SQLite
        // never triggers ON DELETE CASCADE on `habit_logs`.
        batch.rawInsert(
          '''
          INSERT INTO habits (
            id, user_id, title, description, icon_key, color_hex, habit_type,
            frequency, target_days_json, target_count, unit, step_size,
            category, focus_duration_minutes, weekly_target, reminder_time,
            time_of_day, start_date, end_mode, end_date, end_repetitions,
            is_archived, is_trashed, trashed_at, sort_order,
            created_at, updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            user_id = excluded.user_id,
            title = excluded.title,
            description = excluded.description,
            icon_key = excluded.icon_key,
            color_hex = excluded.color_hex,
            habit_type = excluded.habit_type,
            frequency = excluded.frequency,
            target_days_json = excluded.target_days_json,
            target_count = excluded.target_count,
            unit = excluded.unit,
            step_size = excluded.step_size,
            category = excluded.category,
            focus_duration_minutes = excluded.focus_duration_minutes,
            weekly_target = excluded.weekly_target,
            reminder_time = excluded.reminder_time,
            time_of_day = excluded.time_of_day,
            start_date = excluded.start_date,
            end_mode = excluded.end_mode,
            end_date = excluded.end_date,
            end_repetitions = excluded.end_repetitions,
            is_archived = excluded.is_archived,
            is_trashed = excluded.is_trashed,
            trashed_at = excluded.trashed_at,
            sort_order = excluded.sort_order,
            updated_at = excluded.updated_at
          ''',
          [
            m['id'],
            m['user_id'],
            m['title'],
            m['description'],
            m['icon_key'],
            m['color_hex'],
            m['habit_type'],
            m['frequency'],
            m['target_days_json'],
            m['target_count'],
            m['unit'],
            m['step_size'],
            m['category'],
            m['focus_duration_minutes'],
            m['weekly_target'],
            m['reminder_time'],
            m['time_of_day'],
            m['start_date'],
            m['end_mode'],
            m['end_date'],
            m['end_repetitions'],
            m['is_archived'],
            m['is_trashed'],
            m['trashed_at'],
            m['sort_order'],
            m['created_at'],
            m['updated_at'],
          ],
        );
      }
      for (final log in habitLogs) {
        batch.insert(
          'habit_logs',
          log.toMap(overrideUserId: userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final tpl in journalTemplates) {
        batch.insert(
          'journal_templates',
          tpl.toMap(userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final entry in journals) {
        batch.insert(
          'journals',
          entry.toMap(userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<FocusSessionModel>> getFocusSessionsSince(
    String userId,
    DateTime since,
  ) async {
    final db = await database;
    final rows = await db.query(
      'focus_sessions',
      where: 'user_id = ? AND completed_at >= ?',
      whereArgs: [userId, since.toIso8601String()],
      orderBy: 'completed_at DESC',
    );
    return rows.map(FocusSessionModel.fromMap).toList();
  }
}
