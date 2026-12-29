import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../models/note_model.dart';
import '../../providers/notes_controller.dart';
import '../../screens/main_shell.dart';
import '../../screens/note_editor_screen.dart';
import '../../services/note_lock_service.dart';
import '../../theme/app_theme.dart';
import '../note_lock_dialog.dart';

/// Shows up to 3 most recently updated active notes on Beranda.
/// Strictly respects [NoteLockService] so locked note content is never leaked.
class RecentNotesSection extends StatefulWidget {
  const RecentNotesSection({super.key});

  @override
  State<RecentNotesSection> createState() => _RecentNotesSectionState();
}

class _RecentNotesSectionState extends State<RecentNotesSection> {
  bool _pinLockEnabled = false;
  bool _checked = false;

  @override
  void initState() {
    super.initState();
    NoteLockService.stateVersion.addListener(_refreshLockState);
    _refreshLockState();
  }

  Future<void> _refreshLockState() async {
    final enabled = await NoteLockService.isEnabled();
    if (!mounted) return;
    setState(() {
      _pinLockEnabled = enabled;
      _checked = true;
    });
  }

  @override
  void dispose() {
    NoteLockService.stateVersion.removeListener(_refreshLockState);
    super.dispose();
  }

  Future<void> _unlock() async {
    final ok = await NoteLockDialog.promptUnlock(context);
    if (!ok || !mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final notesController = context.watch<NotesController>();

    final isLocked = _checked &&
        _pinLockEnabled &&
        !NoteLockService.isSessionUnlocked;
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
          child: isLocked
              ? InkWell(
                  onTap: _unlock,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            l10n.dashboardNotesLocked,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: palette.textMuted,
                        ),
                      ],
                    ),
                  ),
                )
              : recentNotes.isEmpty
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
