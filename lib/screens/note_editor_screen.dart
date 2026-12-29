import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/note_model.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/google_docs_export_service.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import '../widgets/entity_links_bar.dart';
import '../widgets/note_card.dart';
import '../widgets/note_lock_dialog.dart';

/// Distraction-free full-screen note editor with auto-save, checklists,
/// tags, subtle color tints, pin/archive/trash actions, and note-to-task
/// conversion.
class NoteEditorScreen extends StatefulWidget {
  const NoteEditorScreen({
    super.key,
    this.existingNote,
    this.startWithChecklist = false,
  });

  final NoteModel? existingNote;
  final bool startWithChecklist;

  static Future<void> open(
    BuildContext context, {
    NoteModel? existingNote,
    bool startWithChecklist = false,
  }) async {
    if (existingNote != null && existingNote.isLocked) {
      final lockEnabled = await NoteLockService.isEnabled();
      if (lockEnabled && !NoteLockService.isSessionUnlocked) {
        if (!context.mounted) return;
        final unlocked = await NoteLockDialog.promptUnlock(context);
        if (!unlocked || !context.mounted) return;
      }
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NoteEditorScreen(
          existingNote: existingNote,
          startWithChecklist: startWithChecklist,
        ),
      ),
    );
  }

  @override
  State<NoteEditorScreen> createState() => _NoteEditorScreenState();
}

class _NoteEditorScreenState extends State<NoteEditorScreen> {
  late final NotesController _notesController;
  late final String _noteId;
  late final DateTime _createdAt;

  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  late final TextEditingController _newChecklistController;
  final FocusNode _newChecklistFocus = FocusNode();

  late List<NoteChecklistItem> _checklist;
  late List<String> _tags;
  late NoteColor _color;
  late bool _isPinned;
  late bool _isArchived;
  late bool _isTrashed;
  late bool _isLocked;
  late DateTime _updatedAt;

  bool _dirty = false;
  bool _hideCompletedChecklist = false;
  bool _showColorBar = false;
  bool _isSavingOrExiting = false;
  bool _isExporting = false;
  Timer? _autoSaveTimer;

  // Per-item controllers for editing checklist text inline.
  final Map<String, TextEditingController> _itemControllers = {};

  @override
  void initState() {
    super.initState();
    _notesController = context.read<NotesController>();

    final existing = widget.existingNote;
    final now = DateTime.now();
    _noteId = existing?.id ?? _notesController.generateId();
    _createdAt = existing?.createdAt ?? now;
    _updatedAt = existing?.updatedAt ?? now;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _contentController = TextEditingController(text: existing?.content ?? '');
    _newChecklistController = TextEditingController();

    _checklist = existing != null
        ? List<NoteChecklistItem>.from(existing.checklist)
        : widget.startWithChecklist
            ? [
                NoteChecklistItem(
                  id: _notesController.generateChecklistItemId(),
                  text: '',
                ),
              ]
            : [];
    _tags = existing != null ? List<String>.from(existing.tags) : [];
    _color = existing?.color ?? NoteColor.none;
    _isPinned = existing?.isPinned ?? false;
    _isArchived = existing?.isArchived ?? false;
    _isTrashed = existing?.isTrashed ?? false;
    _isLocked = existing?.isLocked ?? false;

    for (final item in _checklist) {
      _itemControllers[item.id] = TextEditingController(text: item.text);
    }

    _titleController.addListener(_markDirty);
    _contentController.addListener(_markDirty);

    if (widget.startWithChecklist && existing == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _newChecklistFocus.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    if (_dirty && !_isSavingOrExiting && !_isTrashed) {
      unawaited(_notesController.saveNote(_buildNote()));
    }
    _titleController.dispose();
    _contentController.dispose();
    _newChecklistController.dispose();
    _newChecklistFocus.dispose();
    for (final controller in _itemControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  NoteModel _buildNote() {
    final cleanedChecklist = _checklist
        .where((item) => item.text.trim().isNotEmpty || _checklist.length == 1)
        .toList();
    return NoteModel(
      id: _noteId,
      title: _titleController.text,
      content: _contentController.text,
      checklist: cleanedChecklist,
      tags: _tags,
      color: _color,
      isPinned: _isPinned,
      isArchived: _isArchived,
      isTrashed: _isTrashed,
      isLocked: _isLocked,
      createdAt: _createdAt,
      updatedAt: _updatedAt,
    );
  }

  String _prevContentText = '';
  bool _openingLinkAutocomplete = false;

  void _wrapSelectionWithMarkdown(String prefix, String suffix) {
    final value = _contentController.value;
    final sel = value.selection;
    final text = value.text;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final selected = text.substring(start, end);
    final replacement = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    final cursorPos = selected.isEmpty
        ? start + prefix.length
        : start + replacement.length;
    _prevContentText = nextText;
    _contentController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: cursorPos),
    );
    _markDirty();
  }

  Future<void> _checkDoubleBracketAutocomplete(String nextText) async {
    if (_openingLinkAutocomplete || _isTrashed) return;
    final cursor = _contentController.selection.baseOffset;
    if (nextText.length > _prevContentText.length &&
        cursor >= 2 &&
        nextText.substring(cursor - 2, cursor) == '[[') {
      _openingLinkAutocomplete = true;
      _prevContentText = nextText;
      try {
        final picked = await showEntityLinkPicker(
          context,
          excludeNoteId: _noteId,
        );
        if (picked == null || !mounted) return;
        final current = _contentController.text;
        final safeCursor = cursor.clamp(2, current.length);
        final token = picked.toMarkup();
        final replaced = current.replaceRange(safeCursor - 2, safeCursor, token);
        _prevContentText = replaced;
        _contentController.value = TextEditingValue(
          text: replaced,
          selection: TextSelection.collapsed(
            offset: ((safeCursor - 2) + token.length).toInt(),
          ),
        );
        _markDirty();
      } finally {
        _openingLinkAutocomplete = false;
      }
      return;
    }
    _prevContentText = nextText;
  }

  void _reorderChecklist(int oldIndex, int newIndex) {
    setState(() {
      final moved = _checklist.removeAt(oldIndex);
      _checklist.insert(newIndex, moved);
    });
    _markDirty();
  }

  void _markDirty() {
    if (_isTrashed) return;
    _dirty = true;
    _updatedAt = DateTime.now();
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _saveNow();
    });
    setState(() {});
  }

  Future<void> _saveNow() async {
    _autoSaveTimer?.cancel();
    if (!_dirty) return;
    _dirty = false;
    await _notesController.saveNote(_buildNote());
  }

  Future<void> _saveAndClose() async {
    if (_isSavingOrExiting) return;
    _isSavingOrExiting = true;
    _autoSaveTimer?.cancel();
    if (_dirty && !_isTrashed) {
      _dirty = false;
      await _notesController.saveNote(_buildNote());
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _addChecklistItem([String? textOverride]) {
    if (_isTrashed) return;
    final text = (textOverride ?? _newChecklistController.text).trim();
    if (textOverride == null && text.isEmpty) {
      // Create an empty row so user can start typing immediately.
      final id = _notesController.generateChecklistItemId();
      final item = NoteChecklistItem(id: id, text: '');
      _itemControllers[id] = TextEditingController();
      setState(() => _checklist.add(item));
      _markDirty();
      return;
    }
    final id = _notesController.generateChecklistItemId();
    final item = NoteChecklistItem(id: id, text: text);
    _itemControllers[id] = TextEditingController(text: text);
    _newChecklistController.clear();
    setState(() => _checklist.add(item));
    _markDirty();
    _newChecklistFocus.requestFocus();
  }

  void _updateChecklistText(String id, String text) {
    final idx = _checklist.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    _checklist[idx] = _checklist[idx].copyWith(text: text);
    _markDirty();
  }

  void _toggleChecklistItem(String id) {
    if (_isTrashed) return;
    final idx = _checklist.indexWhere((e) => e.id == id);
    if (idx == -1) return;
    HapticFeedback.selectionClick();
    setState(() {
      _checklist[idx] =
          _checklist[idx].copyWith(isDone: !_checklist[idx].isDone);
    });
    _markDirty();
  }

  void _removeChecklistItem(String id) {
    if (_isTrashed) return;
    final controller = _itemControllers.remove(id);
    setState(() {
      _checklist.removeWhere((e) => e.id == id);
    });
    controller?.dispose();
    _markDirty();
  }

  Future<void> _showAddTagDialog() async {
    if (_isTrashed) return;
    final tagController = TextEditingController();
    final existingTags = _notesController.allTags
        .where((t) => !_tags.any((e) => e.toLowerCase() == t.toLowerCase()))
        .toList();

    final l10n = AppLocalizations.of(context);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.noteEditorAddTagTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: tagController,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                hintText: l10n.noteEditorTagHint,
              ),
              onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
            ),
            if (existingTags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                l10n.noteEditorExistingTags,
                style: Theme.of(ctx).textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: context.palette.textMuted,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in existingTags.take(10))
                    ActionChip(
                      label: Text('#$tag'),
                      onPressed: () => Navigator.of(ctx).pop(tag),
                    ),
                ],
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(tagController.text.trim()),
            child: Text(l10n.noteEditorAddAction),
          ),
        ],
      ),
    );
    tagController.dispose();

    if (result == null) return;
    final cleaned = result.replaceFirst(RegExp(r'^#+'), '').trim();
    if (cleaned.isEmpty) return;
    if (_tags.any((t) => t.toLowerCase() == cleaned.toLowerCase())) return;
    setState(() => _tags.add(cleaned));
    _markDirty();
  }

  Future<void> _copyPlainText() async {
    final text = _buildNote().toPlainText();
    if (text.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.notesCopiedClipboard),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _convertToTask() async {
    final l10n = AppLocalizations.of(context);
    final tasksController = context.read<TasksController>();
    final activeListId = tasksController.activeListId;
    if (activeListId == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noteEditorOpenListFirst)),
      );
      return;
    }
    final note = _buildNote();
    if (note.isEmpty) return;

    await tasksController.addTask(
      title: note.displayTitle,
      taskListId: activeListId,
      notes: note.content.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.noteEditorAddedToTodo),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _exportToGoogleDocs() async {
    final l10n = AppLocalizations.of(context);
    if (_isExporting) return;
    await _saveNow();
    final note = _buildNote();
    if (note.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noteEditorAddContentFirst)),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      final result = await GoogleDocsExportService().exportNote(note);
      if (!mounted) return;
      final link = result.webViewLink;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.notesExportedGoogleDocs(result.name)),
          action: link != null && link.isNotEmpty
              ? SnackBarAction(
                  label: l10n.notesCopyLink,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: link));
                  },
                )
              : null,
        ),
      );
    } on GoogleDocsExportException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _duplicate() async {
    final l10n = AppLocalizations.of(context);
    await _saveNow();
    final copy = await _notesController.duplicateNote(_noteId);
    if (!mounted || copy == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.noteEditorDuplicated),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _moveToTrash() async {
    final l10n = AppLocalizations.of(context);
    _isSavingOrExiting = true;
    _autoSaveTimer?.cancel();
    if (_dirty) {
      _dirty = false;
      await _notesController.saveNote(_buildNote());
    }
    await _notesController.moveToTrash(_noteId);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.notesMovedToTrash),
        action: SnackBarAction(
          label: l10n.commonUndo,
          onPressed: () => _notesController.restoreFromTrash(_noteId),
        ),
      ),
    );
  }

  Future<void> _restoreFromTrash() async {
    final l10n = AppLocalizations.of(context);
    await _notesController.restoreFromTrash(_noteId);
    if (!mounted) return;
    setState(() => _isTrashed = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.notesRestored)),
    );
  }

  Future<void> _deletePermanently() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.noteEditorDeleteForeverTitle),
        content: Text(l10n.noteEditorDeleteForeverMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    _isSavingOrExiting = true;
    await _notesController.deletePermanently(_noteId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final bgTint = _color.surfaceTint(isDark: palette.isDark);
    final scaffoldBg = bgTint ?? palette.canvas;

    final noteSnapshot = _buildNote();
    final visibleChecklist = _hideCompletedChecklist
        ? _checklist.where((item) => !item.isDone).toList()
        : _checklist;
    final completedCount = _checklist.where((item) => item.isDone).length;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _dirty && !_isSavingOrExiting && !_isTrashed) {
          _isSavingOrExiting = true;
          _autoSaveTimer?.cancel();
          unawaited(_notesController.saveNote(_buildNote()));
        }
      },
      child: Scaffold(
        backgroundColor: scaffoldBg,
        appBar: AppBar(
          backgroundColor: scaffoldBg,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: l10n.noteEditorBackTooltip,
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: _saveAndClose,
          ),
          actions: [
            if (!_isTrashed) ...[
              IconButton(
                tooltip: _isLocked ? l10n.notesUnlockNote : l10n.notesLockNote,
                icon: Icon(
                  _isLocked ? Icons.lock_rounded : Icons.lock_open_outlined,
                  color: _isLocked ? palette.accent : palette.textSecondary,
                ),
                onPressed: () async {
                  HapticFeedback.selectionClick();
                  if (!_isLocked && !await NoteLockService.isEnabled()) {
                    if (!context.mounted) return;
                    final ok = await NoteLockDialog.promptSetPin(context);
                    if (!ok) return;
                  }
                  if (!mounted) return;
                  setState(() {
                    _isLocked = !_isLocked;
                    if (_isLocked) _isPinned = false;
                  });
                  _markDirty();
                },
              ),
              IconButton(
                tooltip: _isPinned ? l10n.notesUnpin : l10n.noteEditorPinTooltip,
                icon: Icon(
                  _isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  color: _isPinned ? palette.accent : palette.textSecondary,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isPinned = !_isPinned;
                    if (_isPinned) _isArchived = false;
                  });
                  _markDirty();
                },
              ),
              IconButton(
                tooltip:
                    _isArchived ? l10n.notesUnarchive : l10n.notesArchive,
                icon: Icon(
                  _isArchived
                      ? Icons.unarchive_outlined
                      : Icons.archive_outlined,
                  color: _isArchived ? palette.accent : palette.textSecondary,
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _isArchived = !_isArchived;
                    if (_isArchived) _isPinned = false;
                  });
                  _markDirty();
                },
              ),
              PopupMenuButton<_EditorMenuAction>(
                tooltip: l10n.noteEditorMoreTooltip,
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: palette.textSecondary,
                ),
                onSelected: (action) {
                  switch (action) {
                    case _EditorMenuAction.copy:
                      _copyPlainText();
                      break;
                    case _EditorMenuAction.duplicate:
                      _duplicate();
                      break;
                    case _EditorMenuAction.toTask:
                      _convertToTask();
                      break;
                    case _EditorMenuAction.exportDocs:
                      _exportToGoogleDocs();
                      break;
                    case _EditorMenuAction.trash:
                      _moveToTrash();
                      break;
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: _EditorMenuAction.copy,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.copy_rounded, size: 19),
                      title: Text(l10n.notesCopyText),
                    ),
                  ),
                  PopupMenuItem(
                    value: _EditorMenuAction.duplicate,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.control_point_duplicate_rounded, size: 19),
                      title: Text(l10n.notesDuplicate),
                    ),
                  ),
                  PopupMenuItem(
                    value: _EditorMenuAction.toTask,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.add_task_rounded, size: 19),
                      title: Text(l10n.noteEditorSendToTodo),
                    ),
                  ),
                  PopupMenuItem(
                    value: _EditorMenuAction.exportDocs,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.description_outlined, size: 19),
                      title: Text(l10n.notesExportGoogleDocs),
                    ),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: _EditorMenuAction.trash,
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.delete_outline_rounded, size: 19),
                      title: Text(l10n.notesMoveToTrash),
                    ),
                  ),
                ],
              ),
            ] else ...[
              TextButton.icon(
                onPressed: _restoreFromTrash,
                icon: const Icon(Icons.restore_from_trash_rounded, size: 18),
                label: Text(l10n.notesRestore),
              ),
              IconButton(
                tooltip: l10n.notesDeleteForever,
                icon: Icon(
                  Icons.delete_forever_outlined,
                  color: palette.danger,
                ),
                onPressed: _deletePermanently,
              ),
            ],
            const SizedBox(width: 4),
          ],
        ),
        body: Column(
          children: [
            if (_isExporting)
              LinearProgressIndicator(
                minHeight: 2,
                color: palette.accent,
                backgroundColor: palette.hairline,
              ),
            if (_isTrashed)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                color: palette.dangerSurface,
                child: Text(
                  l10n.noteEditorTrashBanner,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.danger,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                children: [
                  // Title input
                  TextField(
                    controller: _titleController,
                    readOnly: _isTrashed,
                    maxLines: null,
                    textCapitalization: TextCapitalization.sentences,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: palette.textPrimary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                      height: 1.25,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.noteEditorTitleHint,
                      hintStyle: theme.textTheme.headlineSmall?.copyWith(
                        color: palette.textMuted.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.5,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                  ),

                  // Tags row
                  if (_tags.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final tag in _tags)
                          Container(
                            padding: const EdgeInsets.fromLTRB(9, 4, 4, 4),
                            decoration: BoxDecoration(
                              color: palette.textPrimary.withValues(
                                alpha: palette.isDark ? 0.08 : 0.06,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '#$tag',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: palette.textSecondary,
                                  ),
                                ),
                                if (!_isTrashed)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() => _tags.remove(tag));
                                      _markDirty();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 14,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Body input
                  TextField(
                    controller: _contentController,
                    readOnly: _isTrashed,
                    maxLines: null,
                    minLines: _checklist.isEmpty ? 8 : 2,
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: _checkDoubleBracketAutocomplete,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: palette.textPrimary,
                      fontSize: 15.5,
                      height: 1.58,
                    ),
                    decoration: InputDecoration(
                      hintText: _checklist.isEmpty
                          ? l10n.noteEditorBodyHint
                          : 'Add context or notes...',
                      hintStyle: theme.textTheme.bodyLarge?.copyWith(
                        color: palette.textMuted.withValues(alpha: 0.7),
                        fontSize: 15.5,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      contentPadding: const EdgeInsets.symmetric(vertical: 6),
                    ),
                  ),

                  // Linked notes/tasks and clickable URLs
                  if (LinkAndTagUtils.extractLinks(_contentController.text)
                          .isNotEmpty ||
                      LinkAndTagUtils.extractUrls(_contentController.text)
                          .isNotEmpty) ...[
                    const SizedBox(height: 8),
                    EntityLinksBar(
                      text: _contentController.text,
                      onRemoveLink: _isTrashed
                          ? null
                          : (link) {
                              _contentController.text =
                                  LinkAndTagUtils.removeLink(
                                _contentController.text,
                                link,
                              );
                              _markDirty();
                            },
                    ),
                  ],

                  // Checklist section
                  if (_checklist.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Divider(height: 1, color: palette.hairline),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Text(
                          l10n.noteEditorChecklistHeader(
                            completedCount,
                            _checklist.length,
                          ),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.textMuted,
                            fontSize: 11,
                            letterSpacing: 0.8,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const Spacer(),
                        if (completedCount > 0)
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _hideCompletedChecklist =
                                    !_hideCompletedChecklist;
                              });
                            },
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _hideCompletedChecklist
                                  ? 'Show done'
                                  : 'Hide done',
                              style: TextStyle(
                                fontSize: 12,
                                color: palette.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (!_hideCompletedChecklist && !_isTrashed)
                      ReorderableListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        itemCount: _checklist.length,
                        onReorderItem: _reorderChecklist,
                        itemBuilder: (_, idx) {
                          final item = _checklist[idx];
                          return _EditableChecklistRow(
                            key: ValueKey(item.id),
                            item: item,
                            dragIndex: idx,
                            controller: _itemControllers.putIfAbsent(
                              item.id,
                              () => TextEditingController(text: item.text),
                            ),
                            readOnly: _isTrashed,
                            onToggle: () => _toggleChecklistItem(item.id),
                            onChanged: (val) =>
                                _updateChecklistText(item.id, val),
                            onDelete: () => _removeChecklistItem(item.id),
                          );
                        },
                      )
                    else
                      for (final item in visibleChecklist)
                        _EditableChecklistRow(
                          key: ValueKey(item.id),
                          item: item,
                          controller: _itemControllers.putIfAbsent(
                            item.id,
                            () => TextEditingController(text: item.text),
                          ),
                          readOnly: _isTrashed,
                          onToggle: () => _toggleChecklistItem(item.id),
                          onChanged: (val) =>
                              _updateChecklistText(item.id, val),
                          onDelete: () => _removeChecklistItem(item.id),
                        ),
                    if (!_isTrashed)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Row(
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 20,
                              color: palette.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextField(
                                controller: _newChecklistController,
                                focusNode: _newChecklistFocus,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                textInputAction: TextInputAction.done,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: palette.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: l10n.noteEditorChecklistHint,
                                  hintStyle: TextStyle(
                                    fontSize: 15,
                                    color: palette.textMuted,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                ),
                                onSubmitted: (val) {
                                  if (val.trim().isNotEmpty) {
                                    _addChecklistItem(val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),

            // Expandable color swatch bar
            if (_showColorBar && !_isTrashed)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.92),
                  border: Border(top: BorderSide(color: palette.hairline)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (final c in NoteColor.values)
                      _ColorSwatchButton(
                        color: c,
                        selected: c == _color,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _color = c);
                          _markDirty();
                        },
                      ),
                  ],
                ),
              ),

            // Compact Markdown formatting toolbar
            if (!_isTrashed)
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: palette.surface.withValues(alpha: 0.72),
                  border: Border(top: BorderSide(color: palette.hairline)),
                ),
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _MarkdownChip(
                      label: 'B',
                      bold: true,
                      onTap: () => _wrapSelectionWithMarkdown('**', '**'),
                    ),
                    _MarkdownChip(
                      label: 'I',
                      italic: true,
                      onTap: () => _wrapSelectionWithMarkdown('*', '*'),
                    ),
                    _MarkdownChip(
                      label: 'H',
                      bold: true,
                      onTap: () => _wrapSelectionWithMarkdown('# ', ''),
                    ),
                    _MarkdownChip(
                      label: '</>',
                      onTap: () => _wrapSelectionWithMarkdown('`', '`'),
                    ),
                    _MarkdownChip(
                      label: '[[ ]]',
                      onTap: () async {
                        final picked = await showEntityLinkPicker(
                          context,
                          excludeNoteId: _noteId,
                        );
                        if (picked == null || !mounted) return;
                        _contentController.text = LinkAndTagUtils.appendLink(
                          _contentController.text,
                          picked,
                        );
                        _prevContentText = _contentController.text;
                        _markDirty();
                      },
                    ),
                  ],
                ),
              ),

            // Quiet bottom toolbar
            SafeArea(
              top: false,
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: scaffoldBg,
                  border: Border(top: BorderSide(color: palette.hairline)),
                ),
                child: Row(
                  children: [
                    if (!_isTrashed) ...[
                      IconButton(
                        tooltip: l10n.noteEditorChecklistHint,
                        icon: Icon(
                          Icons.check_box_outlined,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                        onPressed: () {
                          _addChecklistItem();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) _newChecklistFocus.requestFocus();
                          });
                        },
                      ),
                      IconButton(
                        tooltip: l10n.noteEditorAddTagTitle,
                        icon: Icon(
                          Icons.label_outline_rounded,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                        onPressed: _showAddTagDialog,
                      ),
                      IconButton(
                        tooltip: l10n.noteEditorLinkTooltip,
                        icon: Icon(
                          Icons.link_rounded,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                        onPressed: () async {
                          final picked = await showEntityLinkPicker(
                            context,
                            excludeNoteId: _noteId,
                          );
                          if (picked == null || !mounted) return;
                          _contentController.text = LinkAndTagUtils.appendLink(
                            _contentController.text,
                            picked,
                          );
                          _markDirty();
                        },
                      ),
                      IconButton(
                        tooltip: l10n.noteEditorColorTooltip,
                        icon: Icon(
                          Icons.palette_outlined,
                          size: 20,
                          color: _showColorBar
                              ? palette.accent
                              : palette.textSecondary,
                        ),
                        onPressed: () =>
                            setState(() => _showColorBar = !_showColorBar),
                      ),
                    ],
                    const Spacer(),
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: Text(
                        '${formatNoteTimestamp(_updatedAt)} · ${noteSnapshot.wordCount} ${noteSnapshot.wordCount == 1 ? 'word' : 'words'}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: palette.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _EditorMenuAction { copy, duplicate, toTask, exportDocs, trash }

class _MarkdownChip extends StatelessWidget {
  const _MarkdownChip({
    required this.label,
    required this.onTap,
    this.bold = false,
    this.italic = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool bold;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      child: InkWell(
        borderRadius: BorderRadius.circular(6),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.surfaceSubtle,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: palette.hairline),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              fontStyle: italic ? FontStyle.italic : FontStyle.normal,
              color: palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _EditableChecklistRow extends StatelessWidget {
  const _EditableChecklistRow({
    super.key,
    required this.item,
    this.dragIndex,
    required this.controller,
    required this.readOnly,
    required this.onToggle,
    required this.onChanged,
    required this.onDelete,
  });

  final NoteChecklistItem item;
  final int? dragIndex;
  final TextEditingController controller;
  final bool readOnly;
  final VoidCallback onToggle;
  final ValueChanged<String> onChanged;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (dragIndex != null && !readOnly)
            ReorderableDragStartListener(
              index: dragIndex!,
              child: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Icon(
                  Icons.drag_indicator_rounded,
                  size: 18,
                  color: palette.textMuted,
                ),
              ),
            ),
          InkWell(
            onTap: readOnly ? null : onToggle,
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                item.isDone
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: item.isDone ? palette.accent : palette.textMuted,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: TextField(
              controller: controller,
              readOnly: readOnly,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              onChanged: onChanged,
              style: TextStyle(
                fontSize: 15,
                height: 1.35,
                color: item.isDone ? palette.textMuted : palette.textPrimary,
                decoration: item.isDone ? TextDecoration.lineThrough : null,
                decorationColor: palette.textMuted,
              ),
              decoration: InputDecoration(
                hintText: AppLocalizations.of(context).noteEditorListItemHint,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
          if (!readOnly)
            IconButton(
              tooltip: AppLocalizations.of(context).noteEditorRemoveItemTooltip,
              icon: Icon(
                Icons.close_rounded,
                size: 17,
                color: palette.textMuted,
              ),
              onPressed: onDelete,
              visualDensity: VisualDensity.compact,
            ),
        ],
      ),
    );
  }
}

class _ColorSwatchButton extends StatelessWidget {
  const _ColorSwatchButton({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final NoteColor color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final swatch = color.swatchColor(isDark: palette.isDark);

    return Tooltip(
      message: color.label,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: swatch,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? palette.accent : palette.hairline,
              width: selected ? 2.2 : 1,
            ),
          ),
          child: selected
              ? Icon(
                  Icons.check_rounded,
                  size: 15,
                  color: palette.isDark ? Colors.white : palette.textPrimary,
                )
              : null,
        ),
      ),
    );
  }
}
