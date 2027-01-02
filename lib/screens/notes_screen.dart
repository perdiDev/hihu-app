import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../services/haptic_service.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/note_model.dart';
import '../models/trash_item_model.dart';
import '../providers/journals_controller.dart';
import '../providers/notes_controller.dart';
import '../services/google_docs_export_service.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/hihuu_loading_dots.dart';
import '../widgets/misa_mascot.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/dashboard/weekly_calendar_strip.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import '../widgets/journal/journal_entry_card.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
import '../widgets/note_card.dart';
import '../widgets/note_copy_sheet.dart';
import '../widgets/note_lock_dialog.dart';
import 'journal_editor_screen.dart';
import 'journal_templates_screen.dart';
import 'note_editor_screen.dart';
import 'trash_screen.dart';

/// Complete offline-first Notes workspace supporting search, tags, pinning,
/// checklists, color tints, archive, trash/restore, sorting, and grid/list views.
class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  bool _showingJournalChip = false;
  bool _showWeekCalendarFilter = false;
  DateTime? _selectedDateFilter;
  bool _pinLockEnabled = false;
  bool _biometricEnabled = false;
  bool _lockChecked = false;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NoteLockService.stateVersion.addListener(_refreshLockState);
    _refreshLockState();
  }

  Future<void> _refreshLockState() async {
    final enabled = await NoteLockService.isEnabled();
    final bioEnabled =
        enabled && await NoteLockService.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _pinLockEnabled = enabled;
      _biometricEnabled = bioEnabled;
      _lockChecked = true;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_pinLockEnabled && !NoteLockService.isBiometricAuthInProgress) {
        NoteLockService.lockSession();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NoteLockService.stateVersion.removeListener(_refreshLockState);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _promptUnlock() async {
    final ok = await NoteLockDialog.promptUnlock(context);
    if (!ok || !mounted) return;
    setState(() {});
  }

  void _toggleSearch(NotesController controller) {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _searchController.clear();
        controller.setSearchQuery('');
      }
    });
  }

  Future<void> _confirmEmptyTrash(NotesController controller) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await AppFeedback.confirm(
      context,
      title: l10n.notesEmptyTrashTitle,
      message: l10n.notesEmptyTrashMessage(controller.trashedCount),
      confirmLabel: l10n.notesEmptyTrashAction,
      isDestructive: true,
    );
    if (confirmed) {
      await controller.emptyTrash();
    }
  }

  Future<void> _showNoteActionsSheet(
    NotesController controller,
    NoteModel note,
  ) async {
    final l10n = AppLocalizations.of(context);
    HapticService.action();
    final palette = context.palette;

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: palette.hairline,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    note.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
                const SizedBox(height: 10),
                if (!note.isTrashed) ...[
                  // Quick color picker row
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final c in NoteColor.values)
                          GestureDetector(
                            onTap: () {
                              Navigator.of(ctx).pop();
                              controller.setNoteColor(note.id, c);
                            },
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: c.swatchColor(isDark: palette.isDark),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: note.color == c
                                      ? palette.accent
                                      : palette.hairline,
                                  width: note.color == c ? 2.2 : 1,
                                ),
                              ),
                              child: note.color == c
                                  ? Icon(
                                      LucideIcons.check,
                                      size: 14,
                                      color: palette.isDark
                                          ? Colors.white
                                          : palette.textPrimary,
                                    )
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Divider(height: 1, color: palette.hairline),
                  _SheetActionTile(
                    icon: note.isPinned
                        ? LucideIcons.pinOff
                        : LucideIcons.pin,
                    label: note.isPinned ? l10n.notesUnpin : l10n.notesPinToTop,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.togglePin(note.id);
                    },
                  ),
                  _SheetActionTile(
                    icon: LucideIcons.copy,
                    label: l10n.notesCopyText,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      copyNoteWithFormatPicker(context, note);
                    },
                  ),
                  _SheetActionTile(
                    icon: LucideIcons.fileText,
                    label: l10n.notesExportGoogleDocs,
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      final messenger = ScaffoldMessenger.of(context);
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(l10n.notesExportingGoogleDocs),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                      try {
                        final result =
                            await GoogleDocsExportService().exportNote(note);
                        if (!mounted) return;
                        final link = result.webViewLink;
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(
                              l10n.notesExportedGoogleDocs(result.name),
                            ),
                            action: link != null && link.isNotEmpty
                                ? SnackBarAction(
                                    label: l10n.notesCopyLink,
                                    onPressed: () {
                                      Clipboard.setData(
                                        ClipboardData(text: link),
                                      );
                                    },
                                  )
                                : null,
                          ),
                        );
                      } on GoogleDocsExportException catch (e) {
                        if (!mounted) return;
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(content: Text(e.message)),
                        );
                      } catch (e) {
                        if (!mounted) return;
                        messenger.hideCurrentSnackBar();
                        messenger.showSnackBar(
                          SnackBar(content: Text('Export failed: $e')),
                        );
                      }
                    },
                  ),
                  _SheetActionTile(
                    icon: LucideIcons.copyPlus,
                    label: l10n.notesDuplicate,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.duplicateNote(note.id);
                    },
                  ),
                  _SheetActionTile(
                    icon: note.isLocked
                        ? LucideIcons.lockOpen
                        : LucideIcons.lock,
                    label: note.isLocked
                        ? l10n.notesUnlockNote
                        : l10n.notesLockNote,
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      if (!note.isLocked &&
                          !await NoteLockService.isEnabled()) {
                        if (!mounted) return;
                        final ok = await NoteLockDialog.promptSetPin(context);
                        if (!ok) return;
                      } else if (note.isLocked &&
                          await NoteLockService.isEnabled() &&
                          !NoteLockService.isSessionUnlocked) {
                        if (!mounted) return;
                        final ok = await NoteLockDialog.promptUnlock(context);
                        if (!ok) return;
                      }
                      await controller.toggleLock(note.id);
                    },
                  ),
                  _SheetActionTile(
                    icon: note.isArchived
                        ? LucideIcons.archiveRestore
                        : LucideIcons.archive,
                    label: note.isArchived
                        ? l10n.notesUnarchive
                        : l10n.notesArchive,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      final archiving = !note.isArchived;
                      controller.toggleArchive(note.id);
                      AppFeedback.showUndo(
                        context,
                        message:
                            archiving ? l10n.notesArchived : l10n.notesRestored,
                        actionLabel: l10n.commonUndo,
                        icon: archiving
                            ? LucideIcons.archive
                            : LucideIcons.archiveRestore,
                        iconColor: palette.accent,
                        onAction: () => controller.toggleArchive(note.id),
                      );
                    },
                  ),
                  _SheetActionTile(
                    icon: LucideIcons.trash2,
                    label: l10n.notesMoveToTrash,
                    color: palette.danger,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.moveToTrash(note.id);
                      AppFeedback.showUndo(
                        context,
                        message: l10n.notesMovedToTrash,
                        actionLabel: l10n.commonUndo,
                        icon: LucideIcons.trash2,
                        iconColor: palette.danger,
                        onAction: () => controller.restoreFromTrash(note.id),
                      );
                    },
                  ),
                ] else ...[
                  _SheetActionTile(
                    icon: LucideIcons.archiveRestore,
                    label: l10n.notesRestore,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      controller.restoreFromTrash(note.id);
                    },
                  ),
                  _SheetActionTile(
                    icon: LucideIcons.trash2,
                    label: l10n.notesDeleteForever,
                    color: palette.danger,
                    onTap: () async {
                      Navigator.of(ctx).pop();
                      await controller.deletePermanently(note.id);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showCreateMenu(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              _SheetActionTile(
                icon: LucideIcons.alignLeft,
                label: l10n.notesNewTextNote,
                onTap: () {
                  Navigator.of(ctx).pop();
                  NoteEditorScreen.open(context);
                },
              ),
              _SheetActionTile(
                icon: LucideIcons.squareCheck,
                label: l10n.notesNewChecklist,
                onTap: () {
                  Navigator.of(ctx).pop();
                  NoteEditorScreen.open(context, startWithChecklist: true);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<NotesController>();
    final journalsController = context.watch<JournalsController>();
    final palette = context.palette;
    final theme = Theme.of(context);

    final dateFilter = _selectedDateFilter;
    final filtered = dateFilter == null
        ? controller.filteredNotes
        : controller.filteredNotes
            .where((n) => _isSameDay(n.updatedAt, dateFilter))
            .toList();
    final pinned = dateFilter == null
        ? controller.pinnedNotes
        : controller.pinnedNotes
            .where((n) => _isSameDay(n.updatedAt, dateFilter))
            .toList();
    final others = dateFilter == null
        ? controller.otherNotes
        : controller.otherNotes
            .where((n) => _isSameDay(n.updatedAt, dateFilter))
            .toList();
    final journalEntries = dateFilter == null
        ? journalsController.filteredEntries
        : journalsController.entriesForDate(dateFilter);
    final tags = controller.allTags;
    final showSectionHeaders = !_showingJournalChip &&
        controller.viewFilter == NoteViewFilter.all &&
        pinned.isNotEmpty &&
        others.isNotEmpty;

    if (!_lockChecked) {
      return const Scaffold(
        body: Center(child: HihuuLoadingDots()),
      );
    }

    final viewingLockedVault = controller.viewFilter == NoteViewFilter.locked;
    final lockedVaultGateActive =
        viewingLockedVault &&
        _pinLockEnabled &&
        !NoteLockService.isSessionUnlocked;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                onChanged: controller.setSearchQuery,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: palette.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: l10n.notesSearchHint,
                  hintStyle: theme.textTheme.bodyLarge?.copyWith(
                    color: palette.textMuted,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              )
            : Row(
                children: [
                  Flexible(
                    child: Text(
                      l10n.navNotes,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (controller.activeCount > 0) ...[
                    const SizedBox(width: 6),
                    Text(
                      '${controller.activeCount}',
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: palette.textMuted,
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
        actions: [
          if (_pinLockEnabled)
            IconButton(
              tooltip: l10n.notesLockTooltip,
              icon: Icon(
                LucideIcons.lock,
                color: palette.textSecondary,
              ),
              onPressed: NoteLockService.lockSession,
            ),
          IconButton(
            tooltip: _showWeekCalendarFilter
                ? 'Tutup filter kalender'
                : 'Filter kalender mingguan',
            icon: Icon(
              _showWeekCalendarFilter
                  ? LucideIcons.calendar
                  : LucideIcons.calendar,
              color: _showWeekCalendarFilter || _selectedDateFilter != null
                  ? palette.accent
                  : palette.textSecondary,
            ),
            onPressed: () {
              setState(() {
                _showWeekCalendarFilter = !_showWeekCalendarFilter;
                if (!_showWeekCalendarFilter) {
                  _selectedDateFilter = null;
                }
              });
            },
          ),
          IconButton(
            tooltip: _searching
                ? l10n.homeCloseSearchTooltip
                : l10n.notesSearchTooltip,
            icon: Icon(
              _searching ? LucideIcons.x : LucideIcons.search,
              color: palette.textSecondary,
            ),
            onPressed: () => _toggleSearch(controller),
          ),
          IconButton(
            tooltip: controller.isGridView
                ? l10n.notesListViewTooltip
                : l10n.notesGridViewTooltip,
            icon: Icon(
              controller.isGridView
                  ? LucideIcons.rows3
                  : LucideIcons.layoutGrid,
              color: palette.textSecondary,
            ),
            onPressed: controller.toggleGridView,
          ),
          PopupMenuButton<NoteSortOrder>(
            tooltip: l10n.notesSortTooltip,
            icon: Icon(LucideIcons.arrowUpDown, color: palette.textSecondary),
            initialValue: controller.sortOrder,
            onSelected: controller.setSortOrder,
            itemBuilder: (_) => [
              for (final order in NoteSortOrder.values)
                PopupMenuItem(
                  value: order,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 22,
                        child: order == controller.sortOrder
                            ? Icon(
                                LucideIcons.check,
                                size: 17,
                                color: palette.accent,
                              )
                            : null,
                      ),
                      Text(order.label),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Weekly calendar filter right below header (toggled by calendar button)
          if (_showWeekCalendarFilter)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Column(
                children: [
                  WeeklyCalendarStrip(
                    selectedDate: _selectedDateFilter ?? DateTime.now(),
                    hasMarkerForDate: (date) {
                      final hasNote = controller.allNotes.any(
                        (n) => !n.isTrashed && _isSameDay(n.updatedAt, date),
                      );
                      final hasJournal =
                          journalsController.hasEntryOnDate(date);
                      return hasNote || hasJournal;
                    },
                    onSelectDate: (date) {
                      setState(() {
                        _selectedDateFilter =
                            DateTime(date.year, date.month, date.day);
                      });
                    },
                  ),
                  if (_selectedDateFilter != null)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () =>
                            setState(() => _selectedDateFilter = null),
                        icon: const Icon(LucideIcons.x, size: 15),
                        label: const Text(
                          'Semua tanggal',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          // View filter strip (includes Journal chip)
          SizedBox(
            height: 44,
            child: HorizontalScrollEdgeFade(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                children: [
                  _FilterPill(
                    icon: LucideIcons.bookOpen,
                    label: 'Journal',
                    count: journalsController.activeCount,
                    selected: _showingJournalChip,
                    onTap: () => setState(() => _showingJournalChip = true),
                  ),
                  for (final filter in NoteViewFilter.values)
                    if (filter != NoteViewFilter.trashed) ...[
                      const SizedBox(width: 6),
                      _FilterPill(
                        icon: _iconForFilter(filter),
                        label: filter == NoteViewFilter.locked
                            ? l10n.notesFilterLocked
                            : filter.label,
                        count: _countForFilter(controller, filter),
                        selected: !_showingJournalChip &&
                            controller.viewFilter == filter,
                        onTap: () {
                          setState(() => _showingJournalChip = false);
                          controller.setViewFilter(filter);
                        },
                      ),
                    ],
                ],
              ),
            ),
          ),
          Divider(color: palette.hairline),

          // Journal template shortcut row when Journal chip is active
          if (_showingJournalChip)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Journal & Refleksi',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: palette.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => JournalTemplatesScreen.open(context),
                    icon: const Icon(
                      LucideIcons.layoutTemplate,
                      size: 16,
                    ),
                    label: const Text('Template'),
                  ),
                ],
              ),
            ),

          // Tag filter strip (hidden in Trash, Locked vault, and Journal view)
          if (!_showingJournalChip &&
              tags.isNotEmpty &&
              controller.viewFilter != NoteViewFilter.trashed &&
              !viewingLockedVault)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: SizedBox(
                height: 30,
                child: HorizontalScrollEdgeFade(
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final tag in tags) ...[
                        _TagChip(
                          tag: tag,
                          selected: controller.selectedTag?.toLowerCase() ==
                              tag.toLowerCase(),
                          onTap: () => controller.setSelectedTag(tag),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ),
            ),

          // Trash banner
          if (controller.viewFilter == NoteViewFilter.trashed)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 2),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: palette.dangerSurface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      controller.trashedCount > 0
                          ? l10n.notesTrashBanner(controller.trashedCount)
                          : l10n.trashRetentionBanner,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => TrashScreen.open(
                      context,
                      initialCategory: TrashCategory.note,
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: palette.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(l10n.trashOpenFullTrash),
                  ),
                  if (controller.trashedCount > 0)
                    TextButton(
                      onPressed: () => _confirmEmptyTrash(controller),
                      style: TextButton.styleFrom(
                        foregroundColor: palette.danger,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l10n.notesEmptyTrashAction),
                    ),
                ],
              ),
            ),

          const SizedBox(height: 8),

          // Main notes / journal content
          Expanded(
            child: _showingJournalChip
                ? (journalEntries.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.bookOpen,
                                size: 42,
                                color: palette.textMuted,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Belum ada journal',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tekan tombol + untuk memilih template dan menulis.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 96,
                        ),
                        itemCount: journalEntries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final entry = journalEntries[index];
                          return JournalEntryCard(
                            entry: entry,
                            onTap: () => JournalEditorScreen.open(
                              context,
                              existingEntry: entry,
                            ),
                          );
                        },
                      ))
                : lockedVaultGateActive
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: palette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: palette.hairline),
                            ),
                            child: Icon(
                              LucideIcons.lock,
                              size: 26,
                              color: palette.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            l10n.notesLockedTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.notesLockedSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            onPressed: _promptUnlock,
                            icon: Icon(
                              _biometricEnabled
                                  ? LucideIcons.fingerprint
                                  : LucideIcons.lockOpen,
                              size: 18,
                            ),
                            label: Text(
                              _biometricEnabled
                                  ? l10n.notesUnlockButton
                                  : l10n.notesUnlockWithPinButton,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : controller.isLoading && !controller.isInitialized
                ? const AppSkeletonList(count: 5, itemHeight: 92)
                : filtered.isEmpty
                    ? _EmptyNotesState(
                        filter: controller.viewFilter,
                        hasFilters: controller.hasActiveFilters,
                        onClearFilters: () {
                          _searchController.clear();
                          setState(() => _searching = false);
                          controller.clearFilters();
                        },
                        onCreateNote: () => NoteEditorScreen.open(context),
                      )
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 96,
                        ),
                        children: [
                          if (showSectionHeaders) ...[
                            _SectionLabel(label: l10n.notesPinnedSection),
                            const SizedBox(height: 8),
                            _NotesLayout(
                              notes: pinned,
                              isGridView: controller.isGridView,
                              controller: controller,
                              onLongPress: (note) =>
                                  _showNoteActionsSheet(controller, note),
                            ),
                            const SizedBox(height: 18),
                            _SectionLabel(label: l10n.notesOthersSection),
                            const SizedBox(height: 8),
                            _NotesLayout(
                              notes: others,
                              isGridView: controller.isGridView,
                              controller: controller,
                              onLongPress: (note) =>
                                  _showNoteActionsSheet(controller, note),
                            ),
                          ] else
                            _NotesLayout(
                              notes: filtered,
                              isGridView: controller.isGridView,
                              controller: controller,
                              onLongPress: (note) =>
                                  _showNoteActionsSheet(controller, note),
                            ),
                        ],
                      ),
          ),
        ],
      ),
      floatingActionButton: _showingJournalChip
          ? FloatingActionButton.extended(
              heroTag: 'notes_journal_fab',
              onPressed: () async {
                final tpl = await JournalTemplatePickerSheet.show(context);
                if (tpl == null || !context.mounted) return;
                await JournalEditorScreen.open(
                  context,
                  template: tpl,
                  initialDate: _selectedDateFilter,
                );
              },
              icon: const Icon(LucideIcons.pencil, size: 20),
              label: const Text('Tulis Journal'),
            )
          : (controller.viewFilter == NoteViewFilter.trashed ||
                  lockedVaultGateActive)
              ? null
              : GestureDetector(
                  onLongPress: () => _showCreateMenu(context),
                  child: FloatingActionButton(
                    heroTag: 'notes_fab',
                    tooltip: l10n.notesFabTooltip,
                    onPressed: () => NoteEditorScreen.open(context),
                    child: const Icon(LucideIcons.plus, size: 26),
                  ),
                ),
    );
  }

  IconData _iconForFilter(NoteViewFilter filter) {
    return switch (filter) {
      NoteViewFilter.all => LucideIcons.stickyNote,
      NoteViewFilter.pinned => LucideIcons.pin,
      NoteViewFilter.checklist => LucideIcons.listChecks,
      NoteViewFilter.archived => LucideIcons.archive,
      NoteViewFilter.locked => LucideIcons.lock,
      NoteViewFilter.trashed => LucideIcons.trash2,
    };
  }

  int _countForFilter(NotesController controller, NoteViewFilter filter) {
    switch (filter) {
      case NoteViewFilter.all:
        return controller.activeCount;
      case NoteViewFilter.pinned:
        return controller.pinnedCount;
      case NoteViewFilter.checklist:
        return controller.checklistCount;
      case NoteViewFilter.archived:
        return controller.archivedCount;
      case NoteViewFilter.locked:
        return controller.lockedCount;
      case NoteViewFilter.trashed:
        return controller.trashedCount;
    }
  }
}

class _NotesLayout extends StatelessWidget {
  const _NotesLayout({
    required this.notes,
    required this.isGridView,
    required this.controller,
    required this.onLongPress,
  });

  final List<NoteModel> notes;
  final bool isGridView;
  final NotesController controller;
  final void Function(NoteModel note) onLongPress;

  @override
  Widget build(BuildContext context) {
    if (!isGridView) {
      return Column(
        children: [
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            NoteCard(
              note: notes[i],
              isCompactGrid: false,
              onTap: () =>
                  NoteEditorScreen.open(context, existingNote: notes[i]),
              onLongPress: () => onLongPress(notes[i]),
              onToggleChecklistItem: (itemId) =>
                  controller.toggleChecklistItem(notes[i].id, itemId),
            ),
          ],
        ],
      );
    }

    // Two balanced columns for a calm masonry-style layout with zero extra packages.
    final left = <NoteModel>[];
    final right = <NoteModel>[];
    for (var i = 0; i < notes.length; i++) {
      if (i.isEven) {
        left.add(notes[i]);
      } else {
        right.add(notes[i]);
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < left.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                NoteCard(
                  note: left[i],
                  isCompactGrid: true,
                  onTap: () =>
                      NoteEditorScreen.open(context, existingNote: left[i]),
                  onLongPress: () => onLongPress(left[i]),
                  onToggleChecklistItem: (itemId) =>
                      controller.toggleChecklistItem(left[i].id, itemId),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            children: [
              for (var i = 0; i < right.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                NoteCard(
                  note: right[i],
                  isCompactGrid: true,
                  onTap: () =>
                      NoteEditorScreen.open(context, existingNote: right[i]),
                  onLongPress: () => onLongPress(right[i]),
                  onToggleChecklistItem: (itemId) =>
                      controller.toggleChecklistItem(right[i].id, itemId),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontSize: 11,
            letterSpacing: 0.85,
            color: context.palette.textMuted,
          ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final chipRadius = shape.borderRadiusOf(shape.chipRadius.clamp(2, 12));
    final bgColor = selected ? palette.textPrimary : Colors.transparent;
    final fgColor = selected ? palette.surface : palette.textSecondary;

    return InkWell(
      onTap: onTap,
      borderRadius: chipRadius,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: chipRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: fgColor),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    color: fgColor,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 5),
              Text(
                '$count',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: fgColor.withValues(alpha: selected ? 0.72 : 0.65),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.tag,
    required this.selected,
    required this.onTap,
  });

  final String tag;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? palette.accent.withValues(alpha: 0.14)
              : palette.surfaceSubtle,
          borderRadius: shape.borderRadiusOf(shape.chipRadius.clamp(2, 12)),
          border: Border.all(
            color: selected ? palette.accent : Colors.transparent,
            width: 1,
          ),
        ),
        child: Text(
          '#$tag',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? palette.accent : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final effectiveColor = color ?? palette.textPrimary;

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 6),
      leading: Icon(icon, size: 20, color: effectiveColor),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: effectiveColor,
        ),
      ),
      shape: shape.outlinedBorder(shape.buttonRadius.clamp(4, 12)),
      onTap: onTap,
    );
  }
}

class _EmptyNotesState extends StatelessWidget {
  const _EmptyNotesState({
    required this.filter,
    required this.hasFilters,
    required this.onClearFilters,
    required this.onCreateNote,
  });

  final NoteViewFilter filter;
  final bool hasFilters;
  final VoidCallback onClearFilters;
  final VoidCallback onCreateNote;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);

    final (IconData icon, String title, String subtitle) = hasFilters
        ? (
            LucideIcons.searchX,
            l10n.notesEmptyMatchTitle,
            l10n.notesEmptyMatchSubtitle,
          )
        : switch (filter) {
            NoteViewFilter.all => (
                LucideIcons.stickyNote,
                l10n.notesEmptyAllTitle,
                l10n.notesEmptyAllSubtitle,
              ),
            NoteViewFilter.pinned => (
                LucideIcons.pin,
                l10n.notesEmptyPinnedTitle,
                l10n.notesEmptyPinnedSubtitle,
              ),
            NoteViewFilter.checklist => (
                LucideIcons.squareCheck,
                l10n.notesEmptyChecklistTitle,
                l10n.notesEmptyChecklistSubtitle,
              ),
            NoteViewFilter.archived => (
                LucideIcons.archive,
                l10n.notesEmptyArchiveTitle,
                l10n.notesEmptyArchiveSubtitle,
              ),
            NoteViewFilter.locked => (
                LucideIcons.lock,
                l10n.notesLockedTitle,
                l10n.notesLockedSubtitle,
              ),
            NoteViewFilter.trashed => (
                LucideIcons.trash2,
                l10n.notesEmptyTrashStateTitle,
                l10n.notesEmptyTrashStateSubtitle,
              ),
          };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (context.shape.showsMisa)
              MisaMascot(
                size: 120,
                pose: MisaPose.peeking,
                expression: hasFilters
                    ? MisaExpression.thinking
                    : filter == NoteViewFilter.locked
                        ? MisaExpression.cool
                        : filter == NoteViewFilter.trashed
                            ? MisaExpression.proud
                            : MisaExpression.thinking,
                animation: MisaAnimation.sway,
              )
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 26,
                  color: palette.accent,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 16),
            if (hasFilters)
              OutlinedButton(
                onPressed: onClearFilters,
                child: Text(l10n.notesClearFilters),
              )
            else if (filter == NoteViewFilter.all)
              FilledButton.icon(
                onPressed: onCreateNote,
                icon: const Icon(LucideIcons.plus, size: 18),
                label: Text(l10n.notesCreateNote),
              ),
          ],
        ),
      ),
    );
  }
}
