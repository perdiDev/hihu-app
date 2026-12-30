import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import '../models/trash_item_model.dart';
import '../services/app_database.dart';
import '../services/notes_journals_sync_service.dart';

/// Offline-first controller for Journals and Journal Templates.
///
/// Supports multiple journal entries per day (e.g. Refleksi Harian, Refleksi
/// Kerjaan, Refleksi Mingguan, Refleksi Bulanan, or user-created templates),
/// date/template/search filtering, pinning, locking, and trash/restore.
class JournalsController extends ChangeNotifier {
  JournalsController({
    AppDatabase? database,
    NotesJournalsSyncService? syncService,
  })  : _db = database ?? AppDatabase.instance,
        _syncService = syncService ?? NotesJournalsSyncService(db: database);

  final AppDatabase _db;
  final NotesJournalsSyncService _syncService;
  final Random _random = Random();

  bool _canSyncRemotely(String uid) =>
      uid.isNotEmpty && uid != 'local_guest' && _syncService.isConfigured;

  /// Replays any queued offline journal mutations and pulls delta updates from
  /// `hihuu-backend`. Safe to call on app resume or realtime events.
  Future<void> syncFromBackend() async {
    final uid = _userId;
    if (uid == null || !_canSyncRemotely(uid)) return;
    final results = await Future.wait([
      _syncService.pullJournals(uid),
      _syncService.pullJournalTemplates(uid),
    ]);
    if (results.any((r) => r.changed) && _userId == uid) {
      await reload();
    }
  }

  String? _userId;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  List<JournalEntryModel> _entries = [];
  List<JournalTemplateModel> _templates = [];
  String? _selectedTemplateId;
  DateTime? _selectedDateFilter;
  String _searchQuery = '';

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  String? get userId => _userId;

  List<JournalEntryModel> get allEntries => List.unmodifiable(_entries);
  List<JournalTemplateModel> get templates => List.unmodifiable(_templates);
  String? get selectedTemplateId => _selectedTemplateId;
  DateTime? get selectedDateFilter => _selectedDateFilter;
  String get searchQuery => _searchQuery;

  /// Non-trashed, unlocked journal entries sorted newest date first.
  List<JournalEntryModel> get unlockedEntries => List.unmodifiable(
        _entries.where((e) => !e.isTrashed && !e.isLocked),
      );

  /// Active (non-trashed) journal entries including locked ones.
  List<JournalEntryModel> get activeEntries => List.unmodifiable(
        _entries.where((e) => !e.isTrashed),
      );

  int get activeCount => _entries.where((e) => !e.isTrashed).length;
  int get trashedCount => _entries.where((e) => e.isTrashed).length;

  /// Trashed journal entries sorted newest trashed first.
  List<JournalEntryModel> get trashedEntries {
    final list = _entries.where((e) => e.isTrashed).toList()
      ..sort((a, b) => b.effectiveTrashedAt.compareTo(a.effectiveTrashedAt));
    return List.unmodifiable(list);
  }

  /// All distinct `dateKey`s that have at least one active (non-trashed) entry.
  Set<String> get activeDateKeys => _entries
      .where((e) => !e.isTrashed)
      .map((e) => e.dateKey)
      .toSet();

  bool hasEntryOnDate(DateTime date) {
    final key = JournalEntryModel.formatDateKey(date);
    return _entries.any((e) => !e.isTrashed && e.dateKey == key);
  }

  List<JournalEntryModel> entriesForDate(
    DateTime date, {
    bool includeLocked = true,
  }) {
    final key = JournalEntryModel.formatDateKey(date);
    return _entries.where((e) {
      if (e.isTrashed) return false;
      if (!includeLocked && e.isLocked) return false;
      return e.dateKey == key;
    }).toList();
  }

  List<JournalEntryModel> get filteredEntries {
    final query = _searchQuery.trim().toLowerCase();
    final dateKeyFilter = _selectedDateFilter != null
        ? JournalEntryModel.formatDateKey(_selectedDateFilter!)
        : null;

    final result = _entries.where((entry) {
      if (entry.isTrashed) return false;
      if (_selectedTemplateId != null &&
          entry.templateId != _selectedTemplateId) {
        return false;
      }
      if (dateKeyFilter != null && entry.dateKey != dateKeyFilter) {
        return false;
      }
      if (query.isNotEmpty) {
        final haystack = [
          entry.title,
          entry.templateName,
          entry.isLocked ? '' : entry.content,
          if (!entry.isLocked) ...entry.sections.map((s) => '${s.title} ${s.answer}'),
          ...entry.tags.map((t) => '#$t'),
        ].join(' ').toLowerCase();
        if (!haystack.contains(query)) return false;
      }
      return true;
    }).toList();

    result.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      final dateCmp = b.dateKey.compareTo(a.dateKey);
      if (dateCmp != 0) return dateCmp;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return result;
  }

  JournalEntryModel? getEntryById(String id) {
    for (final entry in _entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  JournalTemplateModel? getTemplateById(String? id) {
    if (id == null) return null;
    for (final tpl in _templates) {
      if (tpl.id == id) return tpl;
    }
    return null;
  }

  String generateEntryId() {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 24).toRadixString(36);
    return 'jrn_${ts}_$rand';
  }

  String generateTemplateId() {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 24).toRadixString(36);
    return 'tpl_${ts}_$rand';
  }

  String generateSectionId() {
    final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    final rand = _random.nextInt(1 << 20).toRadixString(36);
    return 'sec_${ts}_$rand';
  }

  Future<void> initializeIfNeeded({String? userId}) async {
    final targetUser = userId ?? _userId;
    if (targetUser == null || targetUser.isEmpty) return;
    if (_isInitialized && _userId == targetUser) return;
    await load(userId: targetUser);
  }

  Future<void> load({String? userId}) async {
    final targetUser = userId ?? _userId;
    if (targetUser == null || targetUser.isEmpty) return;

    _userId = targetUser;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      var templates = await _db.getJournalTemplates(targetUser);
      if (templates.isEmpty) {
        final presets = JournalTemplateModel.defaultPresets();
        await _db.upsertJournalTemplatesBatch(targetUser, presets);
        templates = presets;
      }
      await _db.purgeExpiredTrashedJournals(
        targetUser,
        TrashRetention.cutoffDate(),
      );
      final entries = await _db.getJournals(targetUser);
      _templates = templates;
      _entries = entries;
      _isInitialized = true;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reload() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    await load(userId: uid);
  }

  void clearSession() {
    _userId = null;
    _entries = [];
    _templates = [];
    _selectedTemplateId = null;
    _selectedDateFilter = null;
    _searchQuery = '';
    _isInitialized = false;
    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  void setTemplateFilter(String? templateId) {
    if (_selectedTemplateId == templateId) return;
    _selectedTemplateId = templateId;
    notifyListeners();
  }

  void setDateFilter(DateTime? date) {
    final normalized =
        date != null ? DateTime(date.year, date.month, date.day) : null;
    if (_selectedDateFilter == normalized) return;
    _selectedDateFilter = normalized;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Creates a new unsaved [JournalEntryModel] pre-populated from [template].
  JournalEntryModel buildDraftFromTemplate({
    JournalTemplateModel? template,
    DateTime? date,
  }) {
    final now = DateTime.now();
    final targetDate = date ?? now;
    return JournalEntryModel(
      id: generateEntryId(),
      dateKey: JournalEntryModel.formatDateKey(targetDate),
      templateId: template?.id,
      templateName: template?.name ?? 'Journal Bebas',
      title: template?.name ?? '',
      sections: template != null
          ? template.sections
              .map(
                (s) => JournalSectionAnswer(
                  id: s.id,
                  title: s.title,
                  hint: s.hint,
                ),
              )
              .toList()
          : const [],
      tags: template != null ? List<String>.from(template.defaultTags) : const [],
      createdAt: now,
      updatedAt: now,
    );
  }

  Future<void> saveEntry(JournalEntryModel entry) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    final updated = entry.copyWith(updatedAt: DateTime.now());
    final idx = _entries.indexWhere((e) => e.id == updated.id);
    if (idx >= 0) {
      _entries[idx] = updated;
    } else {
      _entries.insert(0, updated);
    }
    notifyListeners();
    await _db.upsertJournal(uid, updated);
    if (_canSyncRemotely(uid)) {
      unawaited(_syncService.pushJournalUpsert(uid, updated));
    }
  }

  Future<void> togglePin(String entryId) async {
    final entry = getEntryById(entryId);
    if (entry == null) return;
    await saveEntry(entry.copyWith(isPinned: !entry.isPinned));
  }

  Future<void> toggleLock(String entryId) async {
    final entry = getEntryById(entryId);
    if (entry == null) return;
    await saveEntry(entry.copyWith(isLocked: !entry.isLocked));
  }

  Future<void> setEntryColor(String entryId, NoteColor color) async {
    final entry = getEntryById(entryId);
    if (entry == null) return;
    await saveEntry(entry.copyWith(color: color));
  }

  Future<void> moveToTrash(String entryId) async {
    final entry = getEntryById(entryId);
    if (entry == null) return;
    await saveEntry(
      entry.copyWith(
        isTrashed: true,
        trashedAt: DateTime.now(),
        isPinned: false,
      ),
    );
  }

  Future<void> restoreFromTrash(String entryId) async {
    final entry = getEntryById(entryId);
    if (entry == null) return;
    await saveEntry(
      entry.copyWith(
        isTrashed: false,
        clearTrashedAt: true,
      ),
    );
  }

  Future<void> deleteEntryPermanently(String entryId) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    _entries.removeWhere((e) => e.id == entryId);
    notifyListeners();
    await _db.deleteJournalPermanently(uid, entryId);
    if (_canSyncRemotely(uid)) {
      unawaited(_syncService.pushJournalDelete(uid, entryId));
    }
  }

  Future<void> emptyTrash() async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final trashedIds = _entries
        .where((e) => e.isTrashed)
        .map((e) => e.id)
        .toList(growable: false);
    _entries.removeWhere((e) => e.isTrashed);
    notifyListeners();
    await _db.emptyJournalTrash(uid);
    if (_canSyncRemotely(uid)) {
      for (final id in trashedIds) {
        unawaited(_syncService.pushJournalDelete(uid, id));
      }
    }
  }

  Future<void> purgeExpiredTrash({DateTime? now}) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    final cutoff = TrashRetention.cutoffDate(now: now);
    final expiredIds = _entries
        .where((e) => e.isTrashed && e.effectiveTrashedAt.isBefore(cutoff))
        .map((e) => e.id)
        .toList(growable: false);
    if (expiredIds.isNotEmpty) {
      _entries.removeWhere(
        (e) => e.isTrashed && e.effectiveTrashedAt.isBefore(cutoff),
      );
      notifyListeners();
    }
    await _db.purgeExpiredTrashedJournals(uid, cutoff);
    if (_canSyncRemotely(uid)) {
      for (final id in expiredIds) {
        unawaited(_syncService.pushJournalDelete(uid, id));
      }
    }
  }

  Future<void> saveTemplate(JournalTemplateModel template) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;

    final updated = template.copyWith(updatedAt: DateTime.now());
    final idx = _templates.indexWhere((t) => t.id == updated.id);
    if (idx >= 0) {
      _templates[idx] = updated;
    } else {
      _templates.add(updated);
    }
    _templates.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    notifyListeners();
    await _db.upsertJournalTemplate(uid, updated);
    if (_canSyncRemotely(uid)) {
      unawaited(_syncService.pushJournalTemplateUpsert(uid, updated));
    }
  }

  Future<void> deleteTemplate(String templateId) async {
    final uid = _userId;
    if (uid == null || uid.isEmpty) return;
    _templates.removeWhere((t) => t.id == templateId);
    if (_selectedTemplateId == templateId) {
      _selectedTemplateId = null;
    }
    notifyListeners();
    await _db.deleteJournalTemplate(uid, templateId);
    if (_canSyncRemotely(uid)) {
      unawaited(_syncService.pushJournalTemplateDelete(uid, templateId));
    }
  }
}
