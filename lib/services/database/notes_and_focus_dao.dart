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
        batch.insert(
          'habits',
          habit.toMap(overrideUserId: userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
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
