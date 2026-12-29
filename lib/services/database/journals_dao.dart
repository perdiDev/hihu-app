part of '../app_database.dart';

extension AppDatabaseJournalsDao on AppDatabase {
  // ---------------------------------------------------------------------------
  // Journal Templates
  // ---------------------------------------------------------------------------

  Future<List<JournalTemplateModel>> getJournalTemplates(String userId) async {
    final db = await database;
    final rows = await db.query(
      'journal_templates',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'sort_order ASC, created_at ASC',
    );
    return rows.map(JournalTemplateModel.fromMap).toList();
  }

  Future<void> upsertJournalTemplate(
    String userId,
    JournalTemplateModel template,
  ) async {
    final db = await database;
    await db.insert(
      'journal_templates',
      template.toMap(userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertJournalTemplatesBatch(
    String userId,
    List<JournalTemplateModel> templates,
  ) async {
    if (templates.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final template in templates) {
        batch.insert(
          'journal_templates',
          template.toMap(userId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deleteJournalTemplate(String userId, String templateId) async {
    final db = await database;
    await db.delete(
      'journal_templates',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, templateId],
    );
  }

  // ---------------------------------------------------------------------------
  // Journal Entries
  // ---------------------------------------------------------------------------

  Future<List<JournalEntryModel>> getJournals(String userId) async {
    final db = await database;
    final rows = await db.query(
      'journals',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'date_key DESC, is_pinned DESC, updated_at DESC',
    );
    return rows.map(JournalEntryModel.fromMap).toList();
  }

  Future<void> upsertJournal(String userId, JournalEntryModel entry) async {
    final db = await database;
    await db.insert(
      'journals',
      entry.toMap(userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteJournalPermanently(String userId, String entryId) async {
    final db = await database;
    await db.delete(
      'journals',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, entryId],
    );
  }

  Future<void> emptyJournalTrash(String userId) async {
    final db = await database;
    await db.delete(
      'journals',
      where: 'user_id = ? AND is_trashed = 1',
      whereArgs: [userId],
    );
  }

  Future<int> purgeExpiredTrashedJournals(
    String userId,
    DateTime cutoff,
  ) async {
    final db = await database;
    return db.delete(
      'journals',
      where:
          'user_id = ? AND is_trashed = 1 AND COALESCE(trashed_at, updated_at) < ?',
      whereArgs: [userId, cutoff.toIso8601String()],
    );
  }
}
