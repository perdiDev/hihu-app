import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import '../providers/journals_controller.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import '../widgets/app_date_picker.dart';
import '../widgets/app_feedback.dart';
import '../widgets/entity_links_bar.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import '../widgets/journal/daily_context_summary_card.dart';
import '../widgets/note_lock_dialog.dart';
import 'note_editor_screen.dart';

/// Full-screen journal editor supporting template prompt sections, mood picker,
/// free writing, auto-save, entity links (`[[note:...]]`/`[[task:...]]`),
/// Daily Hub auto-summary, pin, color tint, and PIN/biometric lock.
class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({
    super.key,
    this.existingEntry,
    this.template,
    this.initialDate,
  });

  final JournalEntryModel? existingEntry;
  final JournalTemplateModel? template;
  final DateTime? initialDate;

  static Future<void> open(
    BuildContext context, {
    JournalEntryModel? existingEntry,
    JournalTemplateModel? template,
    DateTime? initialDate,
  }) async {
    if (existingEntry != null && existingEntry.isLocked) {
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
        builder: (_) => JournalEditorScreen(
          existingEntry: existingEntry,
          template: template,
          initialDate: initialDate,
        ),
      ),
    );
  }

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late final JournalsController _controller;
  late final String _entryId;
  late final String? _templateId;
  late final String _templateName;
  late final DateTime _createdAt;

  late DateTime _selectedDate;
  late JournalMood _mood;
  late NoteColor _color;
  late bool _isPinned;
  late bool _isLocked;
  late bool _isTrashed;
  late List<String> _tags;
  late List<JournalSectionAnswer> _sections;

  late final TextEditingController _titleController;
  late final TextEditingController _contentController;
  final Map<String, TextEditingController> _sectionControllers = {};

  bool _dirty = false;
  bool _isSavingOrExiting = false;
  Timer? _autoSaveTimer;

  @override
  void initState() {
    super.initState();
    _controller = context.read<JournalsController>();

    final base = widget.existingEntry ??
        _controller.buildDraftFromTemplate(
          template: widget.template?.id == '__blank__' ? null : widget.template,
          date: widget.initialDate,
        );

    _entryId = base.id;
    _templateId = base.templateId;
    _templateName = base.templateName;
    _createdAt = base.createdAt;
    _selectedDate = base.date;
    _mood = base.mood;
    _color = base.color;
    _isPinned = base.isPinned;
    _isLocked = base.isLocked;
    _isTrashed = base.isTrashed;
    _tags = List<String>.from(base.tags);
    _sections = List<JournalSectionAnswer>.from(base.sections);

    _titleController = TextEditingController(text: base.title);
    _contentController = TextEditingController(text: base.content);

    for (final s in _sections) {
      final c = TextEditingController(text: s.answer);
      c.addListener(_markDirty);
      _sectionControllers[s.id] = c;
    }

    _titleController.addListener(_markDirty);
    _contentController.addListener(_markDirty);
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    if (_dirty && !_isSavingOrExiting && !_isTrashed) {
      final entry = _buildEntry();
      if (!entry.isEmpty) {
        unawaited(_controller.saveEntry(entry));
      }
    }
    _titleController.dispose();
    _contentController.dispose();
    for (final c in _sectionControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  JournalEntryModel _buildEntry() {
    final updatedSections = _sections
        .map(
          (s) => s.copyWith(
            answer: _sectionControllers[s.id]?.text ?? s.answer,
          ),
        )
        .toList();
    return JournalEntryModel(
      id: _entryId,
      dateKey: JournalEntryModel.formatDateKey(_selectedDate),
      templateId: _templateId,
      templateName: _templateName,
      title: _titleController.text,
      content: _contentController.text,
      sections: updatedSections,
      mood: _mood,
      tags: _tags,
      color: _color,
      isPinned: _isPinned,
      isLocked: _isLocked,
      isTrashed: _isTrashed,
      createdAt: _createdAt,
      updatedAt: DateTime.now(),
    );
  }

  void _markDirty() {
    if (!_dirty) {
      setState(() => _dirty = true);
    }
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted || _isTrashed) return;
      final entry = _buildEntry();
      if (!entry.isEmpty) {
        unawaited(_controller.saveEntry(entry));
        _dirty = false;
      }
    });
  }

  Future<void> _saveNowAndPop() async {
    _isSavingOrExiting = true;
    _autoSaveTimer?.cancel();
    final entry = _buildEntry();
    if (!entry.isEmpty && !_isTrashed) {
      await _controller.saveEntry(entry);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _selectedDate = DateTime(picked.year, picked.month, picked.day);
    });
    _markDirty();
  }

  Future<void> _toggleLock() async {
    if (!_isLocked && !await NoteLockService.isEnabled()) {
      if (!mounted) return;
      final ok = await NoteLockDialog.promptSetPin(context);
      if (!ok) return;
    } else if (_isLocked &&
        await NoteLockService.isEnabled() &&
        !NoteLockService.isSessionUnlocked) {
      if (!mounted) return;
      final ok = await NoteLockDialog.promptUnlock(context);
      if (!ok) return;
    }
    setState(() => _isLocked = !_isLocked);
    _markDirty();
  }

  Future<void> _linkEntity() async {
    final link = await showEntityLinkPicker(context);
    if (link == null || !mounted) return;
    final next = LinkAndTagUtils.appendLink(_contentController.text, link);
    _contentController.text = next;
    _markDirty();
  }

  void _linkNote(NoteModel note) {
    final link = EntityLink(
      type: 'note',
      id: note.id,
      title: note.displayTitle,
    );
    final next = LinkAndTagUtils.appendLink(_contentController.text, link);
    _contentController.text = next;
    _markDirty();
    AppFeedback.showInfo(context, 'Note "${note.displayTitle}" ditautkan.');
  }

  Future<void> _deleteEntry() async {
    final confirmed = await AppFeedback.confirm(
      context,
      title: 'Pindahkan Jurnal ke Tong Sampah?',
      message:
          'Jurnal ini akan disimpan di Tong Sampah selama 30 hari sebelum dihapus permanen.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    _isSavingOrExiting = true;
    _isTrashed = true;
    await _controller.moveToTrash(_entryId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final dateLabel =
        DateFormat('EEEE, d MMMM yyyy', locale).format(_selectedDate);
    final bg = _color.surfaceTint(isDark: palette.isDark) ?? palette.canvas;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_saveNowAndPop());
        }
      },
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          leading: IconButton(
            icon: const Icon(LucideIcons.arrowLeft),
            onPressed: _saveNowAndPop,
          ),
          actions: [
            IconButton(
              tooltip: 'Tautkan Note / Task',
              icon: const Icon(LucideIcons.link),
              onPressed: _linkEntity,
            ),
            IconButton(
              tooltip: _isPinned ? 'Lepas pin' : 'Pin',
              icon: Icon(
                _isPinned ? LucideIcons.pin : LucideIcons.pin,
                color: _isPinned ? palette.accent : null,
              ),
              onPressed: () {
                setState(() => _isPinned = !_isPinned);
                _markDirty();
              },
            ),
            IconButton(
              tooltip: _isLocked ? 'Buka kunci' : 'Kunci jurnal',
              icon: Icon(
                _isLocked ? LucideIcons.lock : LucideIcons.lockOpen,
              ),
              onPressed: _toggleLock,
            ),
            if (widget.existingEntry != null)
              IconButton(
                tooltip: 'Hapus',
                icon: Icon(LucideIcons.trash2, color: palette.danger),
                onPressed: _deleteEntry,
              ),
          ],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            4,
            16,
            MediaQuery.paddingOf(context).bottom + 36,
          ),
          children: [
            // Date & template row
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ActionChip(
                  avatar: Icon(
                    LucideIcons.calendar,
                    size: 14,
                    color: palette.accent,
                  ),
                  label: Text(
                    dateLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  onPressed: _pickDate,
                ),
                if (_templateName.isNotEmpty)
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      _templateName,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: palette.accent,
                      ),
                    ),
                    backgroundColor: palette.accent.withValues(alpha: 0.12),
                    side: BorderSide.none,
                  ),
              ],
            ),
            const SizedBox(height: 12),

            // Mood picker
            HorizontalScrollEdgeFade(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final mood in JournalMood.values)
                      if (mood != JournalMood.none)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text('${mood.emoji} ${mood.label}'),
                            selected: _mood == mood,
                            onSelected: (selected) {
                              setState(
                                () =>
                                    _mood = selected ? mood : JournalMood.none,
                              );
                              _markDirty();
                            },
                          ),
                        ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Daily Hub auto-summary (Option C)
            DailyContextSummaryCard(
              date: _selectedDate,
              onTapNote: (note) =>
                  NoteEditorScreen.open(context, existingNote: note),
              onLinkNote: _linkNote,
            ),
            const SizedBox(height: 16),

            // Title input
            TextField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Judul jurnal...',
                hintStyle: TextStyle(color: palette.textMuted),
                border: InputBorder.none,
              ),
            ),
            const SizedBox(height: 8),

            // Prompt sections from template
            for (final section in _sections) ...[
              Text(
                section.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.accent,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _sectionControllers[section.id],
                textCapitalization: TextCapitalization.sentences,
                maxLines: null,
                minLines: 2,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: palette.textPrimary,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: section.hint.isNotEmpty
                      ? section.hint
                      : 'Tulis jawabanmu...',
                  filled: true,
                  fillColor: palette.surface.withValues(alpha: 0.7),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: palette.hairline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: palette.hairline),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Free writing area
            if (_sections.isNotEmpty) ...[
              Text(
                'Catatan bebas',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
            ],
            TextField(
              controller: _contentController,
              textCapitalization: TextCapitalization.sentences,
              maxLines: null,
              minLines: 5,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textPrimary,
                height: 1.5,
              ),
              decoration: InputDecoration(
                hintText: 'Tulis cerita bebas atau tautkan note/task...',
                filled: true,
                fillColor: palette.surface.withValues(alpha: 0.7),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.hairline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: palette.hairline),
                ),
              ),
            ),
            const SizedBox(height: 10),
            EntityLinksBar(
              text: _contentController.text,
              onRemoveLink: (link) {
                _contentController.text =
                    LinkAndTagUtils.removeLink(_contentController.text, link);
                _markDirty();
              },
            ),
          ],
        ),
      ),
    );
  }
}
