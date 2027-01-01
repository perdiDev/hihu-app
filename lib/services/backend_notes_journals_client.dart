import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';
import 'secure_token_store.dart';

/// REST client for native Hihuu Notes & Journal endpoints (`/v1/notes`,
/// `/v1/journals`). Payloads are encrypted at rest by `hihuu-backend` using
/// AES-256-GCM bound to the authenticated user and entity ID.
class BackendNotesJournalsClient {
  BackendNotesJournalsClient({
    String? baseUrl,
    SecureTokenStore? tokenStore,
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 20),
  })  : _baseUrl = (baseUrl ?? GoogleAuthService.apiBaseUrl).trim(),
        _tokenStore = tokenStore ?? FlutterSecureTokenStore(),
        _http = TimeoutHttpClient(
          httpClient ?? http.Client(),
          timeout: timeout,
          ownsInner: httpClient == null,
        );

  final String _baseUrl;
  final SecureTokenStore _tokenStore;
  final http.Client _http;

  bool get isConfigured => _baseUrl.isNotEmpty;

  void close() => _http.close();

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final uri = Uri.parse('$normalized$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({bool jsonBody = false}) async {
    final token = await _tokenStore.readSessionToken();
    if (token == null || token.isEmpty) {
      throw StateError('Belum login ke Hihuu backend.');
    }
    return {
      'Authorization': 'Bearer $token',
      if (jsonBody) 'Content-Type': 'application/json',
    };
  }

  // ---------------------------------------------------------------------------
  // Notes (`/v1/notes`)
  // ---------------------------------------------------------------------------

  Future<({List<NoteModel> notes, int serverTime, Set<String> deletedIds})>
      fetchNotes({
    int? updatedSince,
    bool includeDeleted = false,
  }) async {
    final query = <String, String>{
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final res = await _http.get(
      _uri('/v1/notes', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat catatan.');
    final rawList = body['notes'];
    final notes = <NoteModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        notes.add(_parseNote(map));
      }
    }
    return (
      notes: notes,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<({NoteModel note, int version})> createNote(NoteModel note) async {
    final res = await _http.post(
      _uri('/v1/notes'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_noteToPayload(note, includeId: true)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat catatan.');
    final raw = _asMap(body['note']);
    return (
      note: _parseNote(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<({NoteModel note, int version})> updateNote(
    NoteModel note, {
    int? expectedVersion,
  }) async {
    final payload = _noteToPayload(note, includeId: false);
    if (expectedVersion != null) {
      payload['expectedVersion'] = expectedVersion;
    }
    final res = await _http.patch(
      _uri('/v1/notes/${Uri.encodeComponent(note.id)}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui catatan.');
    final raw = _asMap(body['note']);
    return (
      note: _parseNote(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<void> deleteNote(String noteId, {int? expectedVersion}) async {
    final query = <String, String>{
      if (expectedVersion != null)
        'expectedVersion': expectedVersion.toString(),
    };
    final res = await _http.delete(
      _uri('/v1/notes/${Uri.encodeComponent(noteId)}', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus catatan.');
  }

  // ---------------------------------------------------------------------------
  // Journals (`/v1/journals`)
  // ---------------------------------------------------------------------------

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
    final query = <String, String>{
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
      if (dateFrom != null && dateFrom.isNotEmpty) 'dateFrom': dateFrom,
      if (dateTo != null && dateTo.isNotEmpty) 'dateTo': dateTo,
    };
    final res = await _http.get(
      _uri('/v1/journals', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat jurnal.');
    final rawList = body['entries'];
    final entries = <JournalEntryModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        entries.add(_parseJournal(map));
      }
    }
    return (
      entries: entries,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<({JournalEntryModel entry, int version})> createJournal(
    JournalEntryModel entry,
  ) async {
    final res = await _http.post(
      _uri('/v1/journals'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_journalToPayload(entry, includeId: true)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat jurnal.');
    final raw = _asMap(body['entry']);
    return (
      entry: _parseJournal(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<({JournalEntryModel entry, int version})> updateJournal(
    JournalEntryModel entry, {
    int? expectedVersion,
  }) async {
    final payload = _journalToPayload(entry, includeId: false);
    if (expectedVersion != null) {
      payload['expectedVersion'] = expectedVersion;
    }
    final res = await _http.patch(
      _uri('/v1/journals/${Uri.encodeComponent(entry.id)}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui jurnal.');
    final raw = _asMap(body['entry']);
    return (
      entry: _parseJournal(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<void> deleteJournal(String entryId, {int? expectedVersion}) async {
    final query = <String, String>{
      if (expectedVersion != null)
        'expectedVersion': expectedVersion.toString(),
    };
    final res = await _http.delete(
      _uri('/v1/journals/${Uri.encodeComponent(entryId)}', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus jurnal.');
  }

  // ---------------------------------------------------------------------------
  // Journal Templates (`/v1/journal-templates`)
  // ---------------------------------------------------------------------------

  Future<
      ({
        List<JournalTemplateModel> templates,
        int serverTime,
        Set<String> deletedIds,
      })> fetchJournalTemplates({
    int? updatedSince,
    bool includeDeleted = false,
  }) async {
    final query = <String, String>{
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final res = await _http.get(
      _uri('/v1/journal-templates', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat template jurnal.');
    final rawList = body['templates'];
    final templates = <JournalTemplateModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        templates.add(_parseJournalTemplate(map));
      }
    }
    return (
      templates: templates,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<({JournalTemplateModel template, int version})> createJournalTemplate(
    JournalTemplateModel template,
  ) async {
    final res = await _http.post(
      _uri('/v1/journal-templates'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_journalTemplateToPayload(template, includeId: true)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat template jurnal.');
    final raw = _asMap(body['template']);
    return (
      template: _parseJournalTemplate(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<({JournalTemplateModel template, int version})> updateJournalTemplate(
    JournalTemplateModel template, {
    int? expectedVersion,
  }) async {
    final payload = _journalTemplateToPayload(template, includeId: false);
    if (expectedVersion != null) {
      payload['expectedVersion'] = expectedVersion;
    }
    final res = await _http.patch(
      _uri('/v1/journal-templates/${Uri.encodeComponent(template.id)}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui template jurnal.');
    final raw = _asMap(body['template']);
    return (
      template: _parseJournalTemplate(raw),
      version: (raw['version'] as num?)?.toInt() ?? 1,
    );
  }

  Future<void> deleteJournalTemplate(
    String templateId, {
    int? expectedVersion,
  }) async {
    final query = <String, String>{
      if (expectedVersion != null)
        'expectedVersion': expectedVersion.toString(),
    };
    final res = await _http.delete(
      _uri('/v1/journal-templates/${Uri.encodeComponent(templateId)}', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus template jurnal.');
  }

  // ---------------------------------------------------------------------------
  // Serialization helpers
  // ---------------------------------------------------------------------------

  static Map<String, Object?> _noteToPayload(
    NoteModel note, {
    required bool includeId,
  }) {
    return {
      if (includeId) 'id': note.id,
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
    };
  }

  static NoteModel _parseNote(Map<String, Object?> map) {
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
    final trashedRaw = map['trashedAt'] as String?;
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
      trashedAt: trashedRaw != null ? DateTime.tryParse(trashedRaw) : null,
      isLocked: map['isLocked'] as bool? ?? false,
      createdAt: _parseEpochSeconds(map['createdAt']),
      updatedAt: _parseEpochSeconds(map['updatedAt']),
    );
  }

  static Map<String, Object?> _journalToPayload(
    JournalEntryModel entry, {
    required bool includeId,
  }) {
    return {
      if (includeId) 'id': entry.id,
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
    };
  }

  static JournalEntryModel _parseJournal(Map<String, Object?> map) {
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
    final trashedRaw = map['trashedAt'] as String?;
    final fallbackNow = DateTime.now();
    return JournalEntryModel(
      id: map['id']?.toString() ?? '',
      dateKey:
          map['dateKey'] as String? ?? JournalEntryModel.formatDateKey(fallbackNow),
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
      trashedAt: trashedRaw != null ? DateTime.tryParse(trashedRaw) : null,
      createdAt: _parseEpochSeconds(map['createdAt']),
      updatedAt: _parseEpochSeconds(map['updatedAt']),
    );
  }

  static Map<String, Object?> _journalTemplateToPayload(
    JournalTemplateModel template, {
    required bool includeId,
  }) {
    return {
      if (includeId) 'id': template.id,
      'name': template.name,
      'description': template.description,
      'iconKey': template.iconKey,
      'colorHex': template.colorHex,
      'sections': template.sections.map((s) => s.toJson()).toList(),
      'defaultTags': template.defaultTags,
      'isDefault': template.isDefault,
      'sortOrder': template.sortOrder,
    };
  }

  static JournalTemplateModel _parseJournalTemplate(Map<String, Object?> map) {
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
    final defaultTags = rawTags is List
        ? rawTags
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList()
        : const <String>[];
    return JournalTemplateModel(
      id: map['id']?.toString() ?? '',
      name: map['name'] as String? ?? '',
      description: map['description'] as String? ?? '',
      iconKey: map['iconKey'] as String? ?? 'book',
      colorHex: map['colorHex'] as String? ?? '#4F7CAC',
      sections: sections,
      defaultTags: defaultTags,
      isDefault: map['isDefault'] as bool? ?? false,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: _parseEpochSeconds(map['createdAt']),
      updatedAt: _parseEpochSeconds(map['updatedAt']),
    );
  }

  static DateTime _parseEpochSeconds(Object? value) {
    if (value is num && value > 0) {
      return DateTime.fromMillisecondsSinceEpoch(
        value.toInt() * 1000,
        isUtc: true,
      ).toLocal();
    }
    return DateTime.now();
  }

  Map<String, Object?> _decodeJson(http.Response res) {
    if (res.body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // Ignore malformed JSON.
    }
    return const {};
  }

  Map<String, Object?> _asMap(Object? value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    return const {};
  }

  void _throwIfError(
    http.Response res,
    Map<String, Object?> body,
    String fallback,
  ) {
    if (res.statusCode < 400) return;
    final err = body['error'];
    final message =
        (err is Map && err['message'] is String) ? err['message'] as String : fallback;
    final code = (err is Map && err['code'] is String) ? err['code'] as String : null;
    throw BackendHttpException(
      statusCode: res.statusCode,
      message: message,
      code: code,
    );
  }
}
