import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../models/note_model.dart';
import '../../providers/notes_controller.dart';
import '../../screens/main_shell.dart';
import '../../screens/note_editor_screen.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format_cache.dart';
import 'dashboard_section_header.dart';

/// Shows up to 3 most recently updated active, unlocked notes on Beranda.
/// Locked notes are strictly excluded by [NotesController.recentActiveNotes]
/// so private note titles and previews never leak onto the dashboard.
class RecentNotesSection extends StatelessWidget {
  const RecentNotesSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final notesController = context.watch<NotesController>();

    final recentNotes = notesController.recentActiveNotes(limit: 3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.stickyNote,
          title: l10n.dashboardRecentNotes,
          badgeText: recentNotes.isNotEmpty ? '${recentNotes.length}' : null,
          onAdd: () => NoteEditorScreen.open(context),
          addTooltip: l10n.dashboardSpeedDialNote,
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => MainShell.switchToTab(context, AppNavTab.notes),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: recentNotes.isEmpty
              ? DashboardEmptyState(
                  icon: LucideIcons.stickyNote,
                  message: l10n.dashboardNoNotes,
                  actionLabel: l10n.dashboardSpeedDialNote,
                  onAction: () => NoteEditorScreen.open(context),
                )
              : Column(
                  children: [
                    for (var i = 0; i < recentNotes.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                          color: palette.hairline,
                        ),
                      _CompactNoteRow(
                        note: recentNotes[i],
                        onTap: () => NoteEditorScreen.open(
                          context,
                          existingNote: recentNotes[i],
                        ),
                      ),
                    ],
                  ],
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
    final swatchColor = hasColor
        ? note.color.swatchColor(isDark: palette.isDark)
        : palette.accent.withValues(alpha: 0.55);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: swatchColor,
                border: hasColor
                    ? Border.all(
                        color: palette.hairline.withValues(alpha: 0.6),
                        width: 0.8,
                      )
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (note.isPinned) ...[
                        Icon(
                          LucideIcons.pin,
                          size: 12.5,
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
            const SizedBox(width: 10),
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
