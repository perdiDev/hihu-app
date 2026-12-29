import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../models/note_model.dart';
import '../../providers/notes_controller.dart';
import '../../screens/main_shell.dart';
import '../../screens/note_editor_screen.dart';
import '../../theme/app_theme.dart';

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
    final theme = Theme.of(context);
    final notesController = context.watch<NotesController>();

    final recentNotes = notesController.recentActiveNotes(limit: 3);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.dashboardRecentNotes,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => MainShell.switchToTab(context, AppNavTab.notes),
              child: Text(
                l10n.dashboardSeeAll,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: recentNotes.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.sticky_note_2_outlined,
                            size: 20,
                            color: palette.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.dashboardNoNotes,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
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

    final timeLabel = DateFormat('d MMM', locale).format(note.updatedAt);
    final hasColor = note.color != NoteColor.none;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasColor
                    ? note.color.swatchColor(isDark: palette.isDark)
                    : palette.accent.withValues(alpha: 0.45),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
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
            Text(
              timeLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
