import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/journal_entry_model.dart';
import 'package:hihuu/models/journal_template_model.dart';
import 'package:hihuu/models/note_model.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/backend_notes_journals_client.dart';
import 'package:hihuu/services/notes_journals_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeNotesJournalsDb implements NotesJournalsSyncStore {
  final List<PendingMutation> mutations = [];
  final Map<String, NoteModel> notes = {};
  final Map<String, JournalEntryModel> journals = {};
  final Map<String, JournalTemplateModel> journalTemplates = {};
  int _nextId = 1;

  @override
  Future<int> enqueuePendingMutation({
    required String userId,
    required String operation,
    required String entityId,
    required String taskListId,
    required Map<String, Object?> payload,
    DateTime? now,
  }) async {
    final stamp = now ?? DateTime.now();
    final id = _nextId++;
    mutations.add(
      PendingMutation(
        id: id,
        userId: userId,
        operation: operation,
        entityId: entityId,
        taskListId: taskListId,
        payloadJson: jsonEncode(payload),
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    return id;
  }

  @override
  Future<List<PendingMutation>> getPendingMutations(String userId) async {
    final list = mutations.where((m) => m.userId == userId).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  @override
  Future<void> clearPendingMutationsForEntity(
    String userId,
    String entityId,
  ) async {
    mutations.removeWhere(
      (m) => m.userId == userId && m.entityId == entityId,
    );
  }

  @override
  Future<void> deletePendingMutation(int id) async {
    mutations.removeWhere((m) => m.id == id);
  }

  @override
  Future<void> markPendingMutationFailed(
    int id,
    String error, {
    DateTime? nextRetryAt,
    bool deadLetter = false,
    DateTime? now,
  }) async {
    final idx = mutations.indexWhere((m) => m.id == id);
    if (idx < 0) return;
    final m = mutations[idx];
    mutations[idx] = PendingMutation(
      id: m.id,
      mutationId: m.mutationId,
      userId: m.userId,
      operation: m.operation,
      entityId: m.entityId,
      taskListId: m.taskListId,
      payloadJson: m.payloadJson,
      status: deadLetter ? 'failed' : 'pending',
      retryCount: m.retryCount + 1,
      lastError: error,
      nextRetryAt: deadLetter ? null : nextRetryAt,
      createdAt: m.createdAt,
      updatedAt: now ?? DateTime.now(),
    );
  }

  @override
  Future<List<NoteModel>> getNotes(String userId) async =>
      notes.values.toList();

  @override
  Future<void> upsertNote(String userId, NoteModel note) async {
    notes[note.id] = note;
  }

  @override
  Future<void> deleteNotePermanently(String userId, String noteId) async {
    notes.remove(noteId);
  }

  @override
  Future<List<JournalEntryModel>> getJournals(String userId) async =>
      journals.values.toList();

  @override
  Future<void> upsertJournal(String userId, JournalEntryModel entry) async {
    journals[entry.id] = entry;
  }

  @override
  Future<void> deleteJournalPermanently(String userId, String entryId) async {
    journals.remove(entryId);
  }

  @override
  Future<List<JournalTemplateModel>> getJournalTemplates(String userId) async =>
      journalTemplates.values.toList();

  @override
  Future<void> upsertJournalTemplate(
    String userId,
    JournalTemplateModel template,
  ) async {
    journalTemplates[template.id] = template;
  }

  @override
  Future<void> deleteJournalTemplate(String userId, String templateId) async {
    journalTemplates.remove(templateId);
  }
}

class _FakeNotesJournalsClient extends Fake
    implements BackendNotesJournalsClient {
  bool offline = false;
  final List<String> calls = [];
  List<NoteModel> remoteNotes = [];
  Set<String> deletedNoteIds = {};
  List<JournalEntryModel> remoteJournals = [];
  Set<String> deletedJournalIds = {};
  List<JournalTemplateModel> remoteTemplates = [];
  Set<String> deletedTemplateIds = {};
  int serverTime = 1767000100;

  @override
  bool get isConfigured => true;

  void _checkOnline() {
    if (offline) throw const SocketException('Offline');
  }

  @override
  Future<({NoteModel note, int version})> createNote(NoteModel note) async {
    _checkOnline();
    calls.add('createNote:${note.id}:${note.title}');
    return (note: note, version: 1);
  }

  @override
  Future<({NoteModel note, int version})> updateNote(
    NoteModel note, {
    int? expectedVersion,
  }) async {
    _checkOnline();
    calls.add('updateNote:${note.id}:${note.title}');
    return (note: note, version: 2);
  }

  @override
  Future<void> deleteNote(String noteId, {int? expectedVersion}) async {
    _checkOnline();
    calls.add('deleteNote:$noteId');
  }

  @override
  Future<({List<NoteModel> notes, int serverTime, Set<String> deletedIds})>
      fetchNotes({
    int? updatedSince,
    bool includeDeleted = false,
  }) async {
    _checkOnline();
    calls.add('fetchNotes:${updatedSince ?? 0}');
    return (
      notes: remoteNotes,
      serverTime: serverTime,
      deletedIds: deletedNoteIds,
    );
  }

  @override
  Future<({JournalEntryModel entry, int version})> createJournal(
    JournalEntryModel entry,
  ) async {
    _checkOnline();
    calls.add('createJournal:${entry.id}:${entry.title}');
    return (entry: entry, version: 1);
  }

  @override
  Future<({JournalEntryModel entry, int version})> updateJournal(
    JournalEntryModel entry, {
    int? expectedVersion,
  }) async {
    _checkOnline();
    calls.add('updateJournal:${entry.id}:${entry.title}');
    return (entry: entry, version: 2);
  }

  @override
  Future<void> deleteJournal(String entryId, {int? expectedVersion}) async {
    _checkOnline();
    calls.add('deleteJournal:$entryId');
  }

  @override
  Future<
      ({
        List<JournalEntryModel> entries,
        int serverTime,
        Set<String> deletedIds,
      })> fetchJournals({
    int? updatedSince,
    bool includeDeleted = false,
    String? dateFrom,
    String? dateTo,
  }) async {
    _checkOnline();
    calls.add('fetchJournals:${updatedSince ?? 0}');
    return (
      entries: remoteJournals,
      serverTime: serverTime,
      deletedIds: deletedJournalIds,
    );
  }

  @override
  Future<({JournalTemplateModel template, int version})> createJournalTemplate(
    JournalTemplateModel template,
  ) async {
    _checkOnline();
    calls.add('createJournalTemplate:${template.id}:${template.name}');
    return (template: template, version: 1);
  }

  @override
  Future<({JournalTemplateModel template, int version})> updateJournalTemplate(
    JournalTemplateModel template, {
    int? expectedVersion,
  }) async {
    _checkOnline();
    calls.add('updateJournalTemplate:${template.id}:${template.name}');
    return (template: template, version: 2);
  }

  @override
  Future<void> deleteJournalTemplate(
    String templateId, {
    int? expectedVersion,
  }) async {
    _checkOnline();
    calls.add('deleteJournalTemplate:$templateId');
  }

  @override
  Future<
      ({
        List<JournalTemplateModel> templates,
        int serverTime,
        Set<String> deletedIds,
      })> fetchJournalTemplates({
    int? updatedSince,
    bool includeDeleted = false,
  }) async {
    _checkOnline();
    calls.add('fetchJournalTemplates:${updatedSince ?? 0}');
    return (
      templates: remoteTemplates,
      serverTime: serverTime,
      deletedIds: deletedTemplateIds,
    );
  }
}

void main() {
  const userId = 'u1';
  late _FakeNotesJournalsDb db;
  late _FakeNotesJournalsClient client;
  late NotesJournalsSyncService service;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = _FakeNotesJournalsDb();
    client = _FakeNotesJournalsClient();
    service = NotesJournalsSyncService(store: db, client: client);
  });

  NoteModel makeNote(String id, String title, {DateTime? updatedAt}) {
    final t = updatedAt ?? DateTime(2026, 12, 30, 10, 0);
    return NoteModel(
      id: id,
      title: title,
      content: 'Body $title',
      createdAt: t,
      updatedAt: t,
    );
  }

  JournalEntryModel makeJournal(
    String id,
    String title, {
    DateTime? updatedAt,
  }) {
    final t = updatedAt ?? DateTime(2026, 12, 30, 10, 0);
    return JournalEntryModel(
      id: id,
      dateKey: '2026-12-30',
      title: title,
      content: 'Entry $title',
      createdAt: t,
      updatedAt: t,
    );
  }

  test('queues offline note mutations and coalesces per entity', () async {
    client.offline = true;
    await service.pushNoteUpsert(userId, makeNote('n1', 'v1'));
    await service.pushNoteUpsert(userId, makeNote('n1', 'v2'));

    expect(db.mutations, hasLength(1));
    expect(db.mutations.single.taskListId, NotesJournalsSyncService.notesBucket);
    expect(db.mutations.single.entityId, 'n1');
    expect(db.mutations.single.decodePayload()['title'], 'v2');

    await service.pushNoteDelete(userId, 'n1');
    expect(db.mutations, hasLength(1));
    expect(db.mutations.single.operation, NotesJournalsSyncService.opNoteDelete);
  });

  test('replays queued note and journal mutations in FIFO order per bucket',
      () async {
    client.offline = true;
    await service.pushNoteUpsert(userId, makeNote('n1', 'First'));
    await service.pushJournalUpsert(userId, makeJournal('j1', 'Morning'));
    await service.pushNoteDelete(userId, 'n2');

    client.offline = false;
    final notesRes = await service.replayPendingMutations(
      userId,
      bucket: NotesJournalsSyncService.notesBucket,
    );
    expect(notesRes.replayedCount, 2);
    expect(notesRes.remainingCount, 0);

    final journalsRes = await service.replayPendingMutations(
      userId,
      bucket: NotesJournalsSyncService.journalsBucket,
    );
    expect(journalsRes.replayedCount, 1);
    expect(journalsRes.remainingCount, 0);
    expect(db.mutations, isEmpty);
    expect(
      client.calls,
      equals([
        'updateNote:n1:First',
        'deleteNote:n2',
        'updateJournal:j1:Morning',
      ]),
    );
  });

  test('pullNotes applies remote tombstones and skips pending local edits',
      () async {
    final older = DateTime(2026, 12, 30, 9, 0);
    final newer = DateTime(2026, 12, 30, 11, 0);

    db.notes['n-del'] = makeNote('n-del', 'To delete', updatedAt: older);
    db.notes['n-local'] = makeNote('n-local', 'Local edit', updatedAt: older);

    client.offline = true;
    await service.pushNoteUpsert(
      userId,
      makeNote('n-local', 'Local edit', updatedAt: older),
    );

    client.offline = false;
    client.deletedNoteIds = {'n-del'};
    client.remoteNotes = [
      makeNote('n-local', 'Stale remote', updatedAt: newer),
      makeNote('n-new', 'Fresh remote', updatedAt: newer),
    ];

    final pull = await service.pullNotes(userId);
    expect(pull.replayedCount, 1);
    expect(pull.deletedCount, 1);
    expect(db.notes.containsKey('n-del'), isFalse);
    expect(db.notes['n-new']?.title, 'Fresh remote');
  });

  test('queues, coalesces, replays, and pulls journal templates with tombstones',
      () async {
    final older = DateTime(2026, 12, 30, 9, 0);
    final newer = DateTime(2026, 12, 30, 11, 0);

    JournalTemplateModel makeTemplate(
      String id,
      String name, {
      DateTime? updatedAt,
    }) {
      final t = updatedAt ?? older;
      return JournalTemplateModel(
        id: id,
        name: name,
        description: 'Desc $name',
        createdAt: t,
        updatedAt: t,
      );
    }

    db.journalTemplates['tpl-del'] = makeTemplate('tpl-del', 'Old Template');

    client.offline = true;
    await service.pushJournalTemplateUpsert(userId, makeTemplate('tpl-1', 'v1'));
    await service.pushJournalTemplateUpsert(userId, makeTemplate('tpl-1', 'v2'));

    expect(db.mutations, hasLength(1));
    expect(
      db.mutations.single.taskListId,
      NotesJournalsSyncService.journalTemplatesBucket,
    );
    expect(db.mutations.single.decodePayload()['name'], 'v2');

    client.offline = false;
    client.deletedTemplateIds = {'tpl-del'};
    client.remoteTemplates = [
      makeTemplate('tpl-new', 'Remote Template', updatedAt: newer),
    ];

    final pull = await service.pullJournalTemplates(userId);
    expect(pull.replayedCount, 1);
    expect(pull.deletedCount, 1);
    expect(db.journalTemplates.containsKey('tpl-del'), isFalse);
    expect(db.journalTemplates['tpl-new']?.name, 'Remote Template');
    expect(client.calls, contains('updateJournalTemplate:tpl-1:v2'));
  });
}
