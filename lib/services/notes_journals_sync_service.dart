import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import 'app_database.dart';
import 'backend_notes_journals_client.dart';
import 'offline_sync_queue.dart';

/// Result returned after pulling notes or journals from `hihuu-backend`.
class NotesJournalsPullResult {
  const NotesJournalsPullResult({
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

/// Minimal storage contract for [NotesJournalsSyncService], enabling pure-Dart
/// unit tests without SQLite FFI (since [AppDatabase] DAOs are extension methods).
abstract interface class NotesJournalsSyncStore {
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
  Future<List<NoteModel>> getNotes(String userId);
  Future<void> upsertNote(String userId, NoteModel note);
  Future<void> deleteNotePermanently(String userId, String noteId);
  Future<List<JournalEntryModel>> getJournals(String userId);
  Future<void> upsertJournal(String userId, JournalEntryModel entry);
  Future<void> deleteJournalPermanently(String userId, String entryId);
  Future<List<JournalTemplateModel>> getJournalTemplates(String userId);
  Future<void> upsertJournalTemplate(
    String userId,
    JournalTemplateModel template,
  );
  Future<void> deleteJournalTemplate(String userId, String templateId);
}

class _AppDatabaseNotesJournalsStore implements NotesJournalsSyncStore {
  _AppDatabaseNotesJournalsStore(this._db);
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
  Future<List<NoteModel>> getNotes(String userId) => _db.getNotes(userId);

  @override
  Future<void> upsertNote(String userId, NoteModel note) =>
      _db.upsertNote(userId, note);

  @override
  Future<void> deleteNotePermanently(String userId, String noteId) =>
      _db.deleteNotePermanently(userId, noteId);

  @override
  Future<List<JournalEntryModel>> getJournals(String userId) =>
      _db.getJournals(userId);

  @override
  Future<void> upsertJournal(String userId, JournalEntryModel entry) =>
      _db.upsertJournal(userId, entry);

  @override
  Future<void> deleteJournalPermanently(String userId, String entryId) =>
      _db.deleteJournalPermanently(userId, entryId);

  @override
  Future<List<JournalTemplateModel>> getJournalTemplates(String userId) =>
      _db.getJournalTemplates(userId);

  @override
  Future<void> upsertJournalTemplate(
    String userId,
    JournalTemplateModel template,
  ) =>
      _db.upsertJournalTemplate(userId, template);

  @override
  Future<void> deleteJournalTemplate(String userId, String templateId) =>
      _db.deleteJournalTemplate(userId, templateId);
}

/// Offline-first sync helper for native Notes (`/v1/notes`) and Journals
/// (`/v1/journals`) on `hihuu-backend`.
///
/// Reuses the existing SQLite `pending_mutations` outbox with dedicated
/// `task_list_id` buckets (`__notes__`, `__journals__`) so task sync queues
/// and notes/journal sync queues never collide.
class NotesJournalsSyncService {
  NotesJournalsSyncService({
    AppDatabase? db,
    NotesJournalsSyncStore? store,
    BackendNotesJournalsClient? client,
  })  : _db = store ?? _AppDatabaseNotesJournalsStore(db ?? AppDatabase.instance),
        _client = client ?? BackendNotesJournalsClient();

  static const String notesBucket = '__notes__';
  static const String journalsBucket = '__journals__';
  static const String journalTemplatesBucket = '__journal_templates__';

  static const String opNoteUpsert = 'note_upsert';
  static const String opNoteDelete = 'note_delete';
  static const String opJournalUpsert = 'journal_upsert';
  static const String opJournalDelete = 'journal_delete';
  static const String opJournalTemplateUpsert = 'journal_template_upsert';
  static const String opJournalTemplateDelete = 'journal_template_delete';

  static const String _notesCursorPrefix = 'notes_sync_cursor_';
  static const String _journalsCursorPrefix = 'journals_sync_cursor_';
  static const String _journalTemplatesCursorPrefix =
      'journal_templates_sync_cursor_';

  final NotesJournalsSyncStore _db;
  final BackendNotesJournalsClient _client;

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

  /// Serializes a [NoteModel] for backend sync and offline mutation replay.
  static Map<String, Object?> serializeNote(NoteModel note) =>
      _serializeNote(note);

  static Map<String, Object?> _serializeNote(NoteModel note) => {
        'id': note.id,
        'title': note.title,
        'content': note.content,
        'checklist': note.checklist.map((e) => e.toJson()).toList(),
        'tags': note.tags,
        'color': note.color.name,
        'isPinned': note.isPinned,
        'isArchived': note.isArchived,
        'isTrashed': note.isTrashed,
        'trashedAt': note.trashedAt?.toIso8601String(),
        'isLocked': note.isLocked,
        'createdAt': note.createdAt.toIso8601String(),
        'updatedAt': note.updatedAt.toIso8601String(),
      };

  static NoteModel _deserializeNote(Map<String, Object?> map) {
    final rawChecklist = map['checklist'];
    final checklist = rawChecklist is List
        ? rawChecklist
            .whereType<Map>()
            .map((e) => NoteChecklistItem.fromJson(
                e.map((k, v) => MapEntry(k.toString(), v))))
            .toList()
        : const <NoteChecklistItem>[];
    final rawTags = map['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final fallbackNow = DateTime.now();
    return NoteModel(
      id: map['id']?.toString() ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      checklist: checklist,
      tags: tags,
      color: NoteColor.fromName(map['color'] as String?),
      isPinned: map['isPinned'] as bool? ?? false,
      isArchived: map['isArchived'] as bool? ?? false,
      isTrashed: map['isTrashed'] as bool? ?? false,
      trashedAt: map['trashedAt'] is String
          ? DateTime.tryParse(map['trashedAt'] as String)
          : null,
      isLocked: map['isLocked'] as bool? ?? false,
      createdAt: (map['createdAt'] is String
              ? DateTime.tryParse(map['createdAt'] as String)
              : null) ??
          fallbackNow,
      updatedAt: (map['updatedAt'] is String
              ? DateTime.tryParse(map['updatedAt'] as String)
              : null) ??
          fallbackNow,
    );
  }

  /// Serializes a [JournalEntryModel] for backend sync and offline mutation replay.
  static Map<String, Object?> serializeJournal(JournalEntryModel entry) =>
      _serializeJournal(entry);

  static Map<String, Object?> _serializeJournal(JournalEntryModel entry) => {
        'id': entry.id,
        'dateKey': entry.dateKey,
        'templateId': entry.templateId,
        'templateName': entry.templateName,
        'title': entry.title,
        'content': entry.content,
        'sections': entry.sections.map((s) => s.toJson()).toList(),
        'mood': entry.mood.name,
        'tags': entry.tags,
        'color': entry.color.name,
        'isPinned': entry.isPinned,
        'isLocked': entry.isLocked,
        'isTrashed': entry.isTrashed,
        'trashedAt': entry.trashedAt?.toIso8601String(),
        'createdAt': entry.createdAt.toIso8601String(),
        'updatedAt': entry.updatedAt.toIso8601String(),
      };

  static JournalEntryModel _deserializeJournal(Map<String, Object?> map) {
    final rawSections = map['sections'];
    final sections = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map((e) => JournalSectionAnswer.fromJson(
                e.map((k, v) => MapEntry(k.toString(), v))))
            .toList()
        : const <JournalSectionAnswer>[];
    final rawTags = map['tags'];
    final tags = rawTags is List
        ? rawTags.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final fallbackNow = DateTime.now();
    return JournalEntryModel(
      id: map['id']?.toString() ?? '',
      dateKey: map['dateKey'] as String? ??
          JournalEntryModel.formatDateKey(fallbackNow),
      templateId: map['templateId'] as String?,
      templateName: map['templateName'] as String? ?? '',
      title: map['title'] as String? ?? '',
      content: map['content'] as String? ?? '',
      sections: sections,
      mood: JournalMood.fromName(map['mood'] as String?),
      tags: tags,
      color: NoteColor.fromName(map['color'] as String?),
      isPinned: map['isPinned'] as bool? ?? false,
      isLocked: map['isLocked'] as bool? ?? false,
      isTrashed: map['isTrashed'] as bool? ?? false,
      trashedAt: map['trashedAt'] is String
          ? DateTime.tryParse(map['trashedAt'] as String)
          : null,
      createdAt: (map['createdAt'] is String
              ? DateTime.tryParse(map['createdAt'] as String)
              : null) ??
          fallbackNow,
      updatedAt: (map['updatedAt'] is String
              ? DateTime.tryParse(map['updatedAt'] as String)
              : null) ??
          fallbackNow,
    );
  }

  Future<void> _upsertNoteRemote(NoteModel note) async {
    try {
      await _client.updateNote(note);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _client.createNote(note);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _deleteNoteRemote(String noteId) async {
    try {
      await _client.deleteNote(noteId);
    } catch (e) {
      if (!_isNotFoundError(e)) rethrow;
    }
  }

  Future<void> _upsertJournalRemote(JournalEntryModel entry) async {
    try {
      await _client.updateJournal(entry);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _client.createJournal(entry);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _deleteJournalRemote(String entryId) async {
    try {
      await _client.deleteJournal(entryId);
    } catch (e) {
      if (!_isNotFoundError(e)) rethrow;
    }
  }

  /// Serializes a [JournalTemplateModel] for backend sync and offline mutation replay.
  static Map<String, Object?> serializeJournalTemplate(
    JournalTemplateModel template,
  ) =>
      _serializeJournalTemplate(template);

  static Map<String, Object?> _serializeJournalTemplate(
    JournalTemplateModel template,
  ) =>
      {
        'id': template.id,
        'name': template.name,
        'description': template.description,
        'iconKey': template.iconKey,
        'colorHex': template.colorHex,
        'sections': template.sections.map((s) => s.toJson()).toList(),
        'defaultTags': template.defaultTags,
        'isDefault': template.isDefault,
        'sortOrder': template.sortOrder,
        'createdAt': template.createdAt.toIso8601String(),
        'updatedAt': template.updatedAt.toIso8601String(),
      };

  static JournalTemplateModel _deserializeJournalTemplate(
    Map<String, Object?> map,
  ) {
    final rawSections = map['sections'];
    final sections = rawSections is List
        ? rawSections
            .whereType<Map>()
            .map(
              (e) => JournalPromptSection.fromJson(
                e.map((k, v) => MapEntry(k.toString(), v)),
              ),
            )
            .toList()
        : const <JournalPromptSection>[];
    final rawTags = map['defaultTags'];
    final tags = rawTags is List
        ? rawTags
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];
    final fallbackNow = DateTime.now();
    return JournalTemplateModel(
      id: map['id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      iconKey: map['iconKey'] as String? ?? 'book',
      colorHex: map['colorHex'] as String? ?? '#4F7CAC',
      sections: sections,
      defaultTags: tags,
      isDefault: map['isDefault'] as bool? ?? false,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: (map['createdAt'] is String
              ? DateTime.tryParse(map['createdAt'] as String)
              : null) ??
          fallbackNow,
      updatedAt: (map['updatedAt'] is String
              ? DateTime.tryParse(map['updatedAt'] as String)
              : null) ??
          fallbackNow,
    );
  }

  Future<void> _upsertJournalTemplateRemote(
    JournalTemplateModel template,
  ) async {
    try {
      await _client.updateJournalTemplate(template);
    } catch (e) {
      if (_isNotFoundError(e)) {
        await _client.createJournalTemplate(template);
      } else {
        rethrow;
      }
    }
  }

  Future<void> _deleteJournalTemplateRemote(String templateId) async {
    try {
      await _client.deleteJournalTemplate(templateId);
    } catch (e) {
      if (!_isNotFoundError(e)) rethrow;
    }
  }

  // ---------------------------------------------------------------------------
  // Outbox-backed push helpers
  // ---------------------------------------------------------------------------

  Future<void> pushNoteUpsert(String userId, NoteModel note) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _upsertNoteRemote(note);
      await _db.clearPendingMutationsForEntity(userId, note.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, note.id);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opNoteUpsert,
          entityId: note.id,
          taskListId: notesBucket,
          payload: _serializeNote(note),
        );
      }
    }
  }

  Future<void> pushNoteDelete(String userId, String noteId) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _deleteNoteRemote(noteId);
      await _db.clearPendingMutationsForEntity(userId, noteId);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, noteId);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opNoteDelete,
          entityId: noteId,
          taskListId: notesBucket,
          payload: {'id': noteId},
        );
      }
    }
  }

  Future<void> pushJournalUpsert(String userId, JournalEntryModel entry) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _upsertJournalRemote(entry);
      await _db.clearPendingMutationsForEntity(userId, entry.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, entry.id);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opJournalUpsert,
          entityId: entry.id,
          taskListId: journalsBucket,
          payload: _serializeJournal(entry),
        );
      }
    }
  }

  Future<void> pushJournalDelete(String userId, String entryId) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _deleteJournalRemote(entryId);
      await _db.clearPendingMutationsForEntity(userId, entryId);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, entryId);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opJournalDelete,
          entityId: entryId,
          taskListId: journalsBucket,
          payload: {'id': entryId},
        );
      }
    }
  }

  Future<void> pushJournalTemplateUpsert(
    String userId,
    JournalTemplateModel template,
  ) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _upsertJournalTemplateRemote(template);
      await _db.clearPendingMutationsForEntity(userId, template.id);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, template.id);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opJournalTemplateUpsert,
          entityId: template.id,
          taskListId: journalTemplatesBucket,
          payload: _serializeJournalTemplate(template),
        );
      }
    }
  }

  Future<void> pushJournalTemplateDelete(
    String userId,
    String templateId,
  ) async {
    if (!isConfigured || userId.isEmpty) return;
    try {
      await _deleteJournalTemplateRemote(templateId);
      await _db.clearPendingMutationsForEntity(userId, templateId);
    } catch (e) {
      if (_shouldQueueError(e)) {
        await _db.clearPendingMutationsForEntity(userId, templateId);
        await _db.enqueuePendingMutation(
          userId: userId,
          operation: opJournalTemplateDelete,
          entityId: templateId,
          taskListId: journalTemplatesBucket,
          payload: {'id': templateId},
        );
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Replay outbox & delta pull
  // ---------------------------------------------------------------------------

  Future<OfflineSyncReplayResult> replayPendingMutations(
    String userId, {
    required String bucket,
  }) async {
    if (!isConfigured || userId.isEmpty) {
      return const OfflineSyncReplayResult(replayedCount: 0, remainingCount: 0);
    }
    final allPending = await _db.getPendingMutations(userId);
    final pending = allPending
        .where((m) => m.taskListId == bucket)
        .toList(growable: false);
    if (pending.isEmpty) {
      return const OfflineSyncReplayResult(replayedCount: 0, remainingCount: 0);
    }

    var replayed = 0;
    var stoppedByNetwork = false;
    final now = DateTime.now();
    const maxRetries = 5;
    for (var i = 0; i < pending.length; i++) {
      final mutation = pending[i];
      if (mutation.nextRetryAt != null && mutation.nextRetryAt!.isAfter(now)) {
        stoppedByNetwork = true;
        return OfflineSyncReplayResult(
          replayedCount: replayed,
          remainingCount: pending.length - i,
          stoppedByNetworkError: true,
        );
      }
      try {
        switch (mutation.operation) {
          case opNoteUpsert:
            await _upsertNoteRemote(_deserializeNote(mutation.decodePayload()));
          case opNoteDelete:
            await _deleteNoteRemote(mutation.entityId);
          case opJournalUpsert:
            await _upsertJournalRemote(
                _deserializeJournal(mutation.decodePayload()));
          case opJournalDelete:
            await _deleteJournalRemote(mutation.entityId);
          case opJournalTemplateUpsert:
            await _upsertJournalTemplateRemote(
              _deserializeJournalTemplate(mutation.decodePayload()),
            );
          case opJournalTemplateDelete:
            await _deleteJournalTemplateRemote(mutation.entityId);
          default:
            continue;
        }
        await _db.deletePendingMutation(mutation.id);
        replayed += 1;
      } catch (e) {
        if (_shouldQueueError(e)) {
          await _db.markPendingMutationFailed(
            mutation.id,
            e.toString(),
            nextRetryAt: DateTime.now()
                .add(OfflineSyncQueue.backoffDelay(mutation.retryCount)),
          );
          stoppedByNetwork = true;
          return OfflineSyncReplayResult(
            replayedCount: replayed,
            remainingCount: pending.length - i,
            stoppedByNetworkError: true,
          );
        }
        final shouldDeadLetter = OfflineSyncQueue.isPermanentError(e) ||
            mutation.retryCount + 1 >= maxRetries;
        await _db.markPendingMutationFailed(
          mutation.id,
          e.toString(),
          nextRetryAt: shouldDeadLetter
              ? null
              : DateTime.now()
                  .add(OfflineSyncQueue.backoffDelay(mutation.retryCount)),
          deadLetter: shouldDeadLetter,
        );
      }
    }

    final remaining = (await _db.getPendingMutations(userId))
        .where((m) => m.taskListId == bucket)
        .length;
    return OfflineSyncReplayResult(
      replayedCount: replayed,
      remainingCount: remaining,
      stoppedByNetworkError: stoppedByNetwork,
    );
  }

  Future<NotesJournalsPullResult> pullNotes(String userId) async {
    if (!isConfigured || userId.isEmpty) {
      return const NotesJournalsPullResult();
    }
    final replay = await replayPendingMutations(userId, bucket: notesBucket);
    if (replay.stoppedByNetworkError) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final cursorKey = '$_notesCursorPrefix$userId';
    final updatedSince = prefs.getInt(cursorKey);

    try {
      final res = await _client.fetchNotes(
        updatedSince: updatedSince,
        includeDeleted: true,
      );
      final pendingIds = (await _db.getPendingMutations(userId))
          .where((m) => m.taskListId == notesBucket)
          .map((m) => m.entityId)
          .toSet();
      final localById = {
        for (final n in await _db.getNotes(userId)) n.id: n,
      };

      var upserted = 0;
      var deleted = 0;
      for (final deletedId in res.deletedIds) {
        if (pendingIds.contains(deletedId)) continue;
        if (localById.containsKey(deletedId)) {
          await _db.deleteNotePermanently(userId, deletedId);
          deleted += 1;
        }
      }
      for (final remote in res.notes) {
        if (pendingIds.contains(remote.id)) continue;
        final local = localById[remote.id];
        if (local == null || !remote.updatedAt.isBefore(local.updatedAt)) {
          await _db.upsertNote(userId, remote);
          upserted += 1;
        }
      }

      if (res.serverTime > 0) {
        await prefs.setInt(cursorKey, res.serverTime);
      }

      return NotesJournalsPullResult(
        changed: upserted > 0 || deleted > 0,
        upsertedCount: upserted,
        deletedCount: deleted,
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    } catch (_) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }
  }

  Future<NotesJournalsPullResult> pullJournals(String userId) async {
    if (!isConfigured || userId.isEmpty) {
      return const NotesJournalsPullResult();
    }
    final replay = await replayPendingMutations(userId, bucket: journalsBucket);
    if (replay.stoppedByNetworkError) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final cursorKey = '$_journalsCursorPrefix$userId';
    final updatedSince = prefs.getInt(cursorKey);

    try {
      final res = await _client.fetchJournals(
        updatedSince: updatedSince,
        includeDeleted: true,
      );
      final pendingIds = (await _db.getPendingMutations(userId))
          .where((m) => m.taskListId == journalsBucket)
          .map((m) => m.entityId)
          .toSet();
      final localById = {
        for (final j in await _db.getJournals(userId)) j.id: j,
      };

      var upserted = 0;
      var deleted = 0;
      for (final deletedId in res.deletedIds) {
        if (pendingIds.contains(deletedId)) continue;
        if (localById.containsKey(deletedId)) {
          await _db.deleteJournalPermanently(userId, deletedId);
          deleted += 1;
        }
      }
      for (final remote in res.entries) {
        if (pendingIds.contains(remote.id)) continue;
        final local = localById[remote.id];
        if (local == null || !remote.updatedAt.isBefore(local.updatedAt)) {
          await _db.upsertJournal(userId, remote);
          upserted += 1;
        }
      }

      if (res.serverTime > 0) {
        await prefs.setInt(cursorKey, res.serverTime);
      }

      return NotesJournalsPullResult(
        changed: upserted > 0 || deleted > 0,
        upsertedCount: upserted,
        deletedCount: deleted,
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    } catch (_) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }
  }

  Future<NotesJournalsPullResult> pullJournalTemplates(String userId) async {
    if (!isConfigured || userId.isEmpty) {
      return const NotesJournalsPullResult();
    }
    final replay = await replayPendingMutations(
      userId,
      bucket: journalTemplatesBucket,
    );
    if (replay.stoppedByNetworkError) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final cursorKey = '$_journalTemplatesCursorPrefix$userId';
    final updatedSince = prefs.getInt(cursorKey);

    try {
      final res = await _client.fetchJournalTemplates(
        updatedSince: updatedSince,
        includeDeleted: true,
      );
      final pendingIds = (await _db.getPendingMutations(userId))
          .where((m) => m.taskListId == journalTemplatesBucket)
          .map((m) => m.entityId)
          .toSet();
      final localById = {
        for (final t in await _db.getJournalTemplates(userId)) t.id: t,
      };

      var upserted = 0;
      var deleted = 0;
      for (final deletedId in res.deletedIds) {
        if (pendingIds.contains(deletedId)) continue;
        if (localById.containsKey(deletedId)) {
          await _db.deleteJournalTemplate(userId, deletedId);
          deleted += 1;
        }
      }
      for (final remote in res.templates) {
        if (pendingIds.contains(remote.id)) continue;
        final local = localById[remote.id];
        if (local == null || !remote.updatedAt.isBefore(local.updatedAt)) {
          await _db.upsertJournalTemplate(userId, remote);
          upserted += 1;
        }
      }

      if (res.serverTime > 0) {
        await prefs.setInt(cursorKey, res.serverTime);
      }

      return NotesJournalsPullResult(
        changed: upserted > 0 || deleted > 0,
        upsertedCount: upserted,
        deletedCount: deleted,
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    } catch (_) {
      return NotesJournalsPullResult(
        replayedCount: replay.replayedCount,
        remainingPendingCount: replay.remainingCount,
      );
    }
  }
}
