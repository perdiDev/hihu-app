import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/note_model.dart';
import '../models/trash_item_model.dart';
import '../services/app_database.dart';
import '../services/note_lock_service.dart';
import '../services/notes_journals_sync_service.dart';
import '../services/widget_bridge_service.dart';

/// Offline-first controller for the Notes workspace.
///
/// Persists every change immediately to SQLite via [AppDatabase] and keeps
/// UI state reactive for search, tag filters, pinning, archiving, trash,
/// sorting, and grid/list layout preferences.
class NotesController extends ChangeNotifier {
  NotesController({
    AppDatabase? database,
    WidgetBridgeService? widgetBridge,
    NotesJournalsSyncService? syncService,
  })  : _db = database ?? AppDatabase.instance,
        _widgetBridge = widgetBridge ?? WidgetBridgeService(),
        _syncService = syncService ?? NotesJournalsSyncService(db: database) {
    NoteLockService.stateVersion.addListener(_onNoteLockStateChanged);
  }

  void _onNoteLockStateChanged() {
    if (!_isInitialized) return;
    unawaited(_syncNotesWidget());
  }

  @override
  void dispose() {
    NoteLockService.stateVersion.removeListener(_onNoteLockStateChanged);
    super.dispose();
  }

  static const String _prefGridViewKey = 'notes_is_grid_view';
  static const String _prefSortOrderKey = 'notes_sort_order';

  final AppDatabase _db;
  final WidgetBridgeService _widgetBridge;
  final NotesJournalsSyncService _syncService;
  final Random _random = Random();

  bool _canSyncRemotely(String uid) =>
      uid.isNotEmpty && uid != 'local_guest' && _syncService.isConfigured;

  /// Replays any queued offline note mutations and pulls delta updates from
  /// `hihuu-backend`. Safe to call on app resume or realtime events.
  Future<void> syncFromBackend() async {
    final uid = _userId;
    if (uid == null || !_canSyncRemotely(uid)) return;
    final res = await _syncService.pullNotes(uid);
    if (res.changed && _userId == uid) {
      await reload(userId: uid);
    }
  }

  String? _userId;
  bool _isLoading = false;
  bool _isInitialized = false;
  String? _errorMessage;

  List<NoteModel> _notes = [];
  NoteViewFilter _viewFilter = NoteViewFilter.all;
  String? _selectedTag;
  String _searchQuery = '';
  NoteSortOrder _sortOrder = NoteSortOrder.updatedDesc;
  bool _isGridView = true;

  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get errorMessage => _errorMessage;
  String? get userId => _userId;

  NoteViewFilter get viewFilter => _viewFilter;
  String? get selectedTag => _selectedTag;
  String get searchQuery => _searchQuery;
  NoteSortOrder get sortOrder => _sortOrder;
  bool get isGridView => _isGridView;

  List<NoteModel> get allNotes => List.unmodifiable(_notes);

  /// All unlocked notes safe for search indexing, widgets, previews, and links.
  List<NoteModel> get unlockedNotes =>
      List.unmodifiable(_notes.where((n) => !n.isLocked));

  /// Most recently updated active, unlocked notes (non-archived, non-trashed).
  List<NoteModel> recentActiveNotes({int limit = 3}) {
    if (limit <= 0) return const [];
    final active = _notes
        .where((n) => !n.isTrashed && !n.isArchived && !n.isLocked)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return List.unmodifiable(active.take(limit));
  }

  int get activeCount =>
      _notes.where((n) => !n.isTrashed && !n.isArchived && !n.isLocked).length;

  int get pinnedCount => _notes
      .where((n) => !n.isTrashed && !n.isArchived && !n.isLocked && n.isPinned)
      .length;

  int get checklistCount => _notes
      .where(
        (n) => !n.isTrashed && !n.isArchived && !n.isLocked && n.hasChecklist,
      )
      .length;

  int get archivedCount =>
      _notes.where((n) => !n.isTrashed && n.isArchived && !n.isLocked).length;

  int get lockedCount =>
      _notes.where((n) => !n.isTrashed && n.isLocked).length;

  int get trashedCount =>
      _notes.where((n) => n.isTrashed && !n.isLocked).length;

  /// Trashed unlocked notes sorted newest trashed first.
  List<NoteModel> get trashedNotes {
    final list = _notes.where((n) => n.isTrashed && !n.isLocked).toList()
      ..sort((a, b) => b.effectiveTrashedAt.compareTo(a.effectiveTrashedAt));
    return List.unmodifiable(list);
  }

  bool get hasActiveFilters =>
      _selectedTag != null || _searchQuery.trim().isNotEmpty;

  /// All unique tags across non-trashed, unlocked notes, sorted alphabetically.
  List<String> get allTags {
    final set = <String>{};
    for (final note in _notes) {
      if (note.isTrashed || note.isLocked) continue;
      for (final tag in note.tags) {
        final trimmed = tag.trim();
        if (trimmed.isNotEmpty) set.add(trimmed);
      }
    }
    final list = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list;
  }

  /// Notes matching the current [viewFilter], [selectedTag], [searchQuery],
  /// and sorted by [sortOrder].
  List<NoteModel> get filteredNotes {
    final query = _searchQuery.trim().toLowerCase();
    final tagFilter = _selectedTag?.toLowerCase();

    final result = _notes.where((note) {
      switch (_viewFilter) {
        case NoteViewFilter.all:
          if (note.isTrashed || note.isArchived || note.isLocked) return false;
          break;
        case NoteViewFilter.pinned:
          if (note.isTrashed ||
              note.isArchived ||
              note.isLocked ||
              !note.isPinned) {
            return false;
          }
          break;
        case NoteViewFilter.checklist:
          if (note.isTrashed ||
              note.isArchived ||
              note.isLocked ||
              !note.hasChecklist) {
            return false;
          }
          break;
        case NoteViewFilter.archived:
          if (note.isTrashed || !note.isArchived || note.isLocked) return false;
          break;
        case NoteViewFilter.locked:
          if (note.isTrashed || !note.isLocked) return false;
          break;
        case NoteViewFilter.trashed:
          if (!note.isTrashed || note.isLocked) return false;
          break;
      }

      if (tagFilter != null) {
        final hasTag = note.tags.any((t) => t.toLowerCase() == tagFilter);
        if (!hasTag) return false;
      }

      if (query.isNotEmpty) {
        final matchesTitle = note.title.toLowerCase().contains(query);
        final matchesContent = note.content.toLowerCase().contains(query);
        final matchesTag = note.tags.any((t) => t.toLowerCase().contains(query));
        final matchesChecklist =
            note.checklist.any((i) => i.text.toLowerCase().contains(query));
        if (!matchesTitle &&
            !matchesContent &&
            !matchesTag &&
            !matchesChecklist) {
          return false;
        }
      }
      return true;
    }).toList();

    result.sort((a, b) {
      // Keep pinned notes first in the main `all` view.
      if (_viewFilter == NoteViewFilter.all && a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      switch (_sortOrder) {
        case NoteSortOrder.updatedDesc:
          return b.updatedAt.compareTo(a.updatedAt);
        case NoteSortOrder.createdDesc:
          return b.createdAt.compareTo(a.createdAt);
        case NoteSortOrder.titleAsc:
          return a.displayTitle
              .toLowerCase()
              .compareTo(b.displayTitle.toLowerCase());
      }
    });

    return result;
  }

  List<NoteModel> get pinnedNotes => _viewFilter == NoteViewFilter.all
      ? filteredNotes.where((n) => n.isPinned).toList()
      : const [];

  List<NoteModel> get otherNotes => _viewFilter == NoteViewFilter.all
      ? filteredNotes.where((n) => !n.isPinned).toList()
      : filteredNotes;

  String generateId() {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final rand = _random.nextInt(1 << 20).toRadixString(36);
    return 'note_${micros}_$rand';
  }

  String generateChecklistItemId() {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final rand = _random.nextInt(1 << 16).toRadixString(36);
    return 'chk_${micros}_$rand';
  }

  Future<void> initializeIfNeeded({String? userId}) async {
    final effectiveUserId = userId ?? _userId;
    if (effectiveUserId == null || effectiveUserId.isEmpty) return;

    if (_isInitialized && _userId == effectiveUserId) return;

    _userId = effectiveUserId;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _loadPreferences();
      await _db.purgeExpiredTrashedNotes(
        effectiveUserId,
        TrashRetention.cutoffDate(),
      );
      _notes = await _db.getNotes(effectiveUserId);
      _isInitialized = true;
      unawaited(_syncNotesWidget());
    } catch (e) {
      _errorMessage = 'Could not load notes.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> reload({String? userId}) async {
    final uid = userId ?? _userId;
    if (uid == null || uid.isEmpty) return;
    _userId = uid;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _db.purgeExpiredTrashedNotes(uid, TrashRetention.cutoffDate());
      _notes = await _db.getNotes(uid);
      _isInitialized = true;
      unawaited(_syncNotesWidget());
    } catch (_) {
      _errorMessage = 'Could not refresh notes.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _userId = null;
    _notes = [];
    _isInitialized = false;
    _isLoading = false;
    _errorMessage = null;
    _viewFilter = NoteViewFilter.all;
    _selectedTag = null;
    _searchQuery = '';
    unawaited(_widgetBridge.pushNotesSnapshot(notes: const [], isSignedIn: false));
    notifyListeners();
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _isGridView = prefs.getBool(_prefGridViewKey) ?? true;
      final sortRaw = prefs.getString(_prefSortOrderKey);
      if (sortRaw != null) {
        _sortOrder = NoteSortOrder.values.firstWhere(
          (s) => s.name == sortRaw,
          orElse: () => NoteSortOrder.updatedDesc,
        );
      }
    } catch (_) {
      // Non-fatal preference read failure.
    }
  }

  // ---------------------------------------------------------------------------
  // Filters & Layout
  // ---------------------------------------------------------------------------

  void setViewFilter(NoteViewFilter filter) {
    if (_viewFilter == filter) return;
    _viewFilter = filter;
    if (filter == NoteViewFilter.trashed) {
      _selectedTag = null;
    }
    notifyListeners();
  }

  void setSelectedTag(String? tag) {
    final normalized = tag?.trim().isEmpty == true ? null : tag?.trim();
    if (_selectedTag == normalized) {
      _selectedTag = null;
    } else {
      _selectedTag = normalized;
    }
    notifyListeners();
  }

  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  void clearFilters() {
    _selectedTag = null;
    _searchQuery = '';
    notifyListeners();
  }

  Future<void> setSortOrder(NoteSortOrder order) async {
    if (_sortOrder == order) return;
    _sortOrder = order;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefSortOrderKey, order.name);
    } catch (_) {}
  }

  Future<void> toggleGridView() async {
    _isGridView = !_isGridView;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefGridViewKey, _isGridView);
    } catch (_) {}
  }

  // ---------------------------------------------------------------------------
  // CRUD & Actions
  // ---------------------------------------------------------------------------

  NoteModel? getNoteById(String id) {
    for (final note in _notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  /// Creates or updates a [note] in memory and persists it to SQLite.
  /// If a brand-new note is completely empty, it is discarded silently.
  Future<void> saveNote(NoteModel note) async {
    final uid = _userId;
    if (uid == null) return;

    final existingIdx = _notes.indexWhere((n) => n.id == note.id);
    if (existingIdx == -1 && note.isEmpty) {
      return;
    }

    final normalized = note.copyWith(
      tags: _normalizeTags(note.tags),
      updatedAt: DateTime.now(),
    );

    if (existingIdx == -1) {
      _notes = [normalized, ..._notes];
    } else {
      final updated = [..._notes];
      updated[existingIdx] = normalized;
      _notes = updated;
    }
    notifyListeners();

    await _persistNote(uid, normalized);
    unawaited(_syncNotesWidget());
  }

  Future<NoteModel?> createNote({
    String title = '',
    String content = '',
    List<NoteChecklistItem> checklist = const [],
    List<String> tags = const [],
    NoteColor color = NoteColor.none,
    bool isPinned = false,
  }) async {
    final uid = _userId;
    if (uid == null) return null;
    final now = DateTime.now();
    final note = NoteModel(
      id: generateId(),
      title: title,
      content: content,
      checklist: checklist,
      tags: _normalizeTags(tags),
      color: color,
      isPinned: isPinned,
      createdAt: now,
      updatedAt: now,
    );
    if (note.isEmpty) return note;
    _notes = [note, ..._notes];
    notifyListeners();
    await _persistNote(uid, note);
    unawaited(_syncNotesWidget());
    return note;
  }

  Future<void> togglePin(String id) async {
    final note = getNoteById(id);
    if (note == null || note.isTrashed) return;
    await _replaceAndPersist(
      note.copyWith(
        isPinned: !note.isPinned,
        isArchived: false,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> toggleArchive(String id) async {
    final note = getNoteById(id);
    if (note == null || note.isTrashed) return;
    final archiving = !note.isArchived;
    await _replaceAndPersist(
      note.copyWith(
        isArchived: archiving,
        isPinned: archiving ? false : note.isPinned,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> toggleLock(String id) async {
    final note = getNoteById(id);
    if (note == null || note.isTrashed) return;
    final locking = !note.isLocked;
    await _replaceAndPersist(
      note.copyWith(
        isLocked: locking,
        isPinned: locking ? false : note.isPinned,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> moveToTrash(String id) async {
    final note = getNoteById(id);
    if (note == null) return;
    final now = DateTime.now();
    await _replaceAndPersist(
      note.copyWith(
        isTrashed: true,
        trashedAt: now,
        isPinned: false,
        isArchived: false,
        updatedAt: now,
      ),
    );
  }

  Future<void> restoreFromTrash(String id) async {
    final note = getNoteById(id);
    if (note == null) return;
    await _replaceAndPersist(
      note.copyWith(
        isTrashed: false,
        clearTrashedAt: true,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<void> purgeExpiredTrash({DateTime? now}) async {
    final uid = _userId;
    if (uid == null) return;
    final cutoff = TrashRetention.cutoffDate(now: now);
    final expiredIds = _notes
        .where((n) => n.isTrashed && n.effectiveTrashedAt.isBefore(cutoff))
        .map((n) => n.id)
        .toList(growable: false);
    if (expiredIds.isNotEmpty) {
      _notes = _notes
          .where((n) => !n.isTrashed || !n.effectiveTrashedAt.isBefore(cutoff))
          .toList();
      notifyListeners();
    }
    try {
      await _db.purgeExpiredTrashedNotes(uid, cutoff);
      if (_canSyncRemotely(uid)) {
        for (final id in expiredIds) {
          unawaited(_syncService.pushNoteDelete(uid, id));
        }
      }
    } catch (_) {}
  }

  Future<void> deletePermanently(String id) async {
    final uid = _userId;
    if (uid == null) return;
    _notes = _notes.where((n) => n.id != id).toList();
    notifyListeners();
    try {
      await _db.deleteNotePermanently(uid, id);
      unawaited(_syncNotesWidget());
      if (_canSyncRemotely(uid)) {
        unawaited(_syncService.pushNoteDelete(uid, id));
      }
    } catch (_) {
      _errorMessage = 'Could not delete note.';
      notifyListeners();
    }
  }

  Future<void> emptyTrash() async {
    final uid = _userId;
    if (uid == null) return;
    final trashedIds = _notes
        .where((n) => n.isTrashed)
        .map((n) => n.id)
        .toList(growable: false);
    _notes = _notes.where((n) => !n.isTrashed).toList();
    notifyListeners();
    try {
      await _db.emptyNoteTrash(uid);
      unawaited(_syncNotesWidget());
      if (_canSyncRemotely(uid)) {
        for (final id in trashedIds) {
          unawaited(_syncService.pushNoteDelete(uid, id));
        }
      }
    } catch (_) {
      _errorMessage = 'Could not empty trash.';
      notifyListeners();
    }
  }

  Future<NoteModel?> duplicateNote(String id) async {
    final uid = _userId;
    final source = getNoteById(id);
    if (uid == null || source == null) return null;

    final now = DateTime.now();
    final copy = source.copyWith(
      id: generateId(),
      title: source.title.trim().isEmpty
          ? ''
          : '${source.title.trim()} (Copy)',
      checklist: source.checklist
          .map(
            (item) => item.copyWith(id: generateChecklistItemId()),
          )
          .toList(),
      isPinned: false,
      isTrashed: false,
      createdAt: now,
      updatedAt: now,
    );
    _notes = [copy, ..._notes];
    notifyListeners();
    await _persistNote(uid, copy);
    unawaited(_syncNotesWidget());
    return copy;
  }

  Future<void> setNoteColor(String id, NoteColor color) async {
    final note = getNoteById(id);
    if (note == null || note.color == color) return;
    await _replaceAndPersist(
      note.copyWith(color: color, updatedAt: DateTime.now()),
    );
  }

  Future<void> toggleChecklistItem(String noteId, String itemId) async {
    final note = getNoteById(noteId);
    if (note == null || note.isTrashed) return;
    final updatedChecklist = note.checklist.map((item) {
      if (item.id == itemId) {
        return item.copyWith(isDone: !item.isDone);
      }
      return item;
    }).toList();
    await _replaceAndPersist(
      note.copyWith(checklist: updatedChecklist, updatedAt: DateTime.now()),
    );
  }

  Future<void> _replaceAndPersist(NoteModel updatedNote) async {
    final uid = _userId;
    if (uid == null) return;
    final idx = _notes.indexWhere((n) => n.id == updatedNote.id);
    if (idx == -1) return;
    final next = [..._notes];
    next[idx] = updatedNote;
    _notes = next;
    notifyListeners();
    await _persistNote(uid, updatedNote);
    unawaited(_syncNotesWidget());
  }

  Future<void> _syncNotesWidget() async {
    final unlocked = _notes.where((n) => !n.isLocked).toList(growable: false);
    await _widgetBridge.pushNotesSnapshot(
      notes: unlocked,
      isSignedIn: _userId != null,
      isLocked: false,
    );
  }

  Future<void> _persistNote(String uid, NoteModel note) async {
    try {
      await _db.upsertNote(uid, note);
      if (_canSyncRemotely(uid)) {
        unawaited(_syncService.pushNoteUpsert(uid, note));
      }
    } catch (_) {
      _errorMessage = 'Could not save note locally.';
      notifyListeners();
    }
  }

  List<String> _normalizeTags(List<String> raw) {
    final seen = <String>{};
    final result = <String>[];
    for (final tag in raw) {
      final cleaned = tag.trim().replaceFirst(RegExp(r'^#+'), '').trim();
      if (cleaned.isEmpty) continue;
      final key = cleaned.toLowerCase();
      if (seen.add(key)) {
        result.add(cleaned);
      }
    }
    return result;
  }
}
