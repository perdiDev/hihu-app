import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/journal_entry_model.dart';
import '../../models/nav_tab.dart';
import '../../models/note_model.dart';
import '../../providers/journals_controller.dart';
import '../../providers/notes_controller.dart';
import '../../screens/journal_editor_screen.dart';
import '../../screens/main_shell.dart';
import '../../screens/note_editor_screen.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format_cache.dart';
import 'dashboard_section_header.dart';

enum _WritingKind { note, journal }

class _WritingEntry {
  const _WritingEntry.note(this.note)
      : kind = _WritingKind.note,
        journal = null;

  const _WritingEntry.journal(this.journal)
      : kind = _WritingKind.journal,
        note = null;

  final _WritingKind kind;
  final NoteModel? note;
  final JournalEntryModel? journal;
}

/// Unified Beranda section combining recent unlocked Notes (Catatan) and
/// Journal entries for [selectedDate] directly on the dashboard surface.
class DashboardWritingsSection extends StatelessWidget {
  const DashboardWritingsSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  static const int _maxAllVisible = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final notesController = context.watch<NotesController>();
    final journalsController = context.watch<JournalsController>();

    final recentNotes = notesController.recentActiveNotes(limit: 4);
    final journalEntries = journalsController.entriesForDate(selectedDate);
    final totalCount = recentNotes.length + journalEntries.length;
    final hasJournalToday = journalEntries.isNotEmpty;

    final entries = [
      for (final j in journalEntries) _WritingEntry.journal(j),
      for (final n in recentNotes) _WritingEntry.note(n),
    ];
    final shown = entries.take(_maxAllVisible).toList();
    final remaining = entries.length - shown.length;

    final Widget? headerTrailing = totalCount > 0
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
            decoration: BoxDecoration(
              color: hasJournalToday
                  ? palette.success.withValues(alpha: palette.isDark ? 0.16 : 0.1)
                  : palette.surfaceSubtle,
              borderRadius:
                  BorderRadius.circular(shape.chipRadius.clamp(8.0, 999.0)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hasJournalToday) ...[
                  Icon(
                    LucideIcons.check,
                    size: 12.5,
                    color: palette.success,
                  ),
                  const SizedBox(width: 4),
                ],
                Text(
                  '$totalCount',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: hasJournalToday ? palette.success : palette.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.notebookPen,
          title: l10n.dashboardWritingsTitle,
          trailing: headerTrailing,
        ),
        const SizedBox(height: 10),
        Container(
          decoration: shape.cardDecoration(palette),
          child: Material(
            color: Colors.transparent,
            shape: shape.outlinedBorder(shape.cardRadius),
            clipBehavior: Clip.antiAlias,
            child: shown.isEmpty
                ? DashboardEmptyState(
                    icon: LucideIcons.notebookPen,
                    message: l10n.dashboardNoWritings,
                    subtitle: l10n.dashboardNoWritingsHint,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var i = 0; i < shown.length; i++) ...[
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 49,
                            endIndent: 14,
                            color: palette.hairline,
                          ),
                        switch (shown[i].kind) {
                          _WritingKind.note => _CompactNoteRow(
                              note: shown[i].note!,
                              onTap: () => NoteEditorScreen.open(
                                context,
                                existingNote: shown[i].note!,
                              ),
                            ),
                          _WritingKind.journal => _CompactJournalRow(
                              entry: shown[i].journal!,
                              onTap: () => JournalEditorScreen.open(
                                context,
                                existingEntry: shown[i].journal!,
                              ),
                            ),
                        },
                      ],
                      if (remaining > 0) ...[
                        Divider(height: 1, color: palette.hairline),
                        InkWell(
                          onTap: () =>
                              MainShell.switchToTab(context, AppNavTab.notes),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            child: Center(
                              child: Text(
                                l10n.dashboardMoreItems(remaining),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _CompactNoteRow extends StatelessWidget {
  const _CompactNoteRow({
    required this.note,
    required this.onTap,
  });

  final NoteModel note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final title = note.title.trim().isNotEmpty
        ? note.title.trim()
        : l10n.dashboardUntitledNote;

    String preview = '';
    if (note.content.trim().isNotEmpty) {
      preview = note.content.trim().replaceAll('\n', ' ');
    } else if (note.checklist.isNotEmpty) {
      final done = note.checklist.where((i) => i.isDone).length;
      preview = '$done/${note.checklist.length} · ${note.checklist.first.text}';
    }

    final timeLabel = DateFormatCache.format('d MMM', note.updatedAt, locale);
    final hasColor = note.color != NoteColor.none;
    final accentColor = hasColor
        ? note.color.swatchColor(isDark: palette.isDark)
        : palette.accent;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.14),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 9)),
              ),
              child: Icon(
                LucideIcons.stickyNote,
                size: 13.5,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (note.isPinned) ...[
                        Icon(
                          LucideIcons.pin,
                          size: 12,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 10)),
              ),
              child: Text(
                timeLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: palette.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactJournalRow extends StatelessWidget {
  const _CompactJournalRow({
    required this.entry,
    required this.onTap,
  });

  final JournalEntryModel entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    final preview =
        entry.isLocked ? l10n.dashboardJournalLocked : entry.previewText;
    final badgeLabel = entry.templateName.trim().isNotEmpty
        ? entry.templateName.trim()
        : l10n.dashboardFilterJournal;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11.5),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.14),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 9)),
              ),
              child: entry.mood != JournalMood.none
                  ? Text(
                      entry.mood.emoji,
                      style: const TextStyle(fontSize: 12.5),
                    )
                  : Icon(
                      LucideIcons.bookOpen,
                      size: 13.5,
                      color: palette.accent,
                    ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (entry.isPinned) ...[
                        Icon(
                          LucideIcons.pin,
                          size: 12,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (entry.isLocked) ...[
                        Icon(
                          LucideIcons.lock,
                          size: 12,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Expanded(
                        child: Text(
                          entry.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (preview.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.1),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 10)),
              ),
              child: Text(
                badgeLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
