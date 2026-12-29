import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/nav_tab.dart';
import '../providers/journals_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../screens/journal_editor_screen.dart';
import '../screens/main_shell.dart';
import '../screens/note_editor_screen.dart';
import '../services/external_url_service.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import 'task_editor_sheet.dart';

/// Displays clickable chips for `[[note:id|title]]` / `[[task:id|title]]` links
/// and `http(s)://` URLs extracted from plain text.
class EntityLinksBar extends StatelessWidget {
  const EntityLinksBar({
    super.key,
    required this.text,
    this.compact = false,
    this.onRemoveLink,
    this.onTapLink,
    this.onTapUrl,
  });

  final String text;
  final bool compact;
  final ValueChanged<EntityLink>? onRemoveLink;
  final ValueChanged<EntityLink>? onTapLink;
  final ValueChanged<String>? onTapUrl;

  @override
  Widget build(BuildContext context) {
    final links = LinkAndTagUtils.extractLinks(text);
    final urls = LinkAndTagUtils.extractUrls(text);
    if (links.isEmpty && urls.isEmpty) return const SizedBox.shrink();

    final palette = context.palette;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final link in links)
          _LinkChip(
            icon: link.type == 'note'
                ? LucideIcons.stickyNote
                : link.type == 'journal'
                    ? LucideIcons.bookOpen
                    : LucideIcons.circleCheck,
            label: link.title,
            accent: link.type == 'note'
                ? const Color(0xFF10B981)
                : link.type == 'journal'
                    ? const Color(0xFF8B5CF6)
                    : palette.accent,
            compact: compact,
            onTap: () {
              if (onTapLink != null) {
                onTapLink!(link);
              } else {
                openEntityLink(context, link);
              }
            },
            onRemove:
                onRemoveLink != null ? () => onRemoveLink!(link) : null,
          ),
        for (final url in urls)
          _LinkChip(
            icon: LucideIcons.externalLink,
            label: LinkAndTagUtils.shortUrlLabel(url),
            accent: palette.textSecondary,
            compact: compact,
            onTap: () {
              if (onTapUrl != null) {
                onTapUrl!(url);
              } else {
                openExternalUrl(context, url);
              }
            },
          ),
      ],
    );
  }
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({
    required this.icon,
    required this.label,
    required this.accent,
    required this.compact,
    required this.onTap,
    this.onRemove,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final bool compact;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Material(
      color: accent.withValues(alpha: palette.isDark ? 0.14 : 0.10),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 6 : 8,
            compact ? 3 : 5,
            onRemove != null ? 4 : (compact ? 6 : 8),
            compact ? 3 : 5,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: compact ? 12 : 14, color: accent),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 130 : 200),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: compact ? 11 : 12,
                    fontWeight: FontWeight.w500,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 3),
                GestureDetector(
                  onTap: onRemove,
                  child: Icon(
                    LucideIcons.x,
                    size: 13,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openExternalUrl(BuildContext context, String url) async {
  final ok = await ExternalUrlService.openUrl(url);
  if (!ok && context.mounted) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.linksCannotOpenUrl)),
    );
  }
}

Future<void> openEntityLink(BuildContext context, EntityLink link) async {
  if (link.type == 'note') {
    final notesController = context.read<NotesController>();
    final tasksController = context.read<TasksController>();
    await notesController.initializeIfNeeded(
      userId: tasksController.currentUserId,
    );
    if (!context.mounted) return;
    final note = notesController.getNoteById(link.id);
    if (note == null) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.linksNoteNotFound(link.title))),
      );
      return;
    }
    await NoteEditorScreen.open(context, existingNote: note);
    return;
  }

  if (link.type == 'journal') {
    final journalsController = context.read<JournalsController>();
    final tasksController = context.read<TasksController>();
    await journalsController.initializeIfNeeded(
      userId: tasksController.currentUserId,
    );
    if (!context.mounted) return;
    final entry = journalsController.getEntryById(link.id);
    if (entry == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Journal "${link.title}" tidak ditemukan.')),
      );
      return;
    }
    await JournalEditorScreen.open(context, existingEntry: entry);
    return;
  }

  // link.type == 'task'
  final tasksController = context.read<TasksController>();
  final match = tasksController.allTasks
      .where((t) => t.id == link.id)
      .followedBy(
        tasksController.allTasks
            .expand((t) => t.subtasks)
            .where((s) => s.id == link.id),
      )
      .firstOrNull;
  if (match == null) {
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.linksTaskNotFound(link.title))),
    );
    return;
  }
  MainShell.switchToTab(context, AppNavTab.todo);
  final result = await TaskEditorSheet.show(
    context,
    taskLists: tasksController.taskLists,
    initialListId: match.taskListId,
    existingTask: match,
  );
  if (result == null || !context.mounted) return;
  await TaskEditorSheet.applyExistingResult(
    context,
    tasksController,
    existing: match,
    result: result,
  );
}

/// Modal picker to choose a Note or Task to link via `[[note:id|title]]` /
/// `[[task:id|title]]`.
Future<EntityLink?> showEntityLinkPicker(
  BuildContext context, {
  String? excludeNoteId,
  String? excludeTaskId,
}) async {
  final notesController = context.read<NotesController>();
  final journalsController = context.read<JournalsController>();
  final tasksController = context.read<TasksController>();
  await notesController.initializeIfNeeded(
    userId: tasksController.currentUserId,
  );
  await journalsController.initializeIfNeeded(
    userId: tasksController.currentUserId,
  );
  if (!context.mounted) return null;

  final items = <EntityLink>[
    for (final note in notesController.unlockedNotes)
      if (!note.isTrashed && note.id != excludeNoteId)
        EntityLink(
          type: 'note',
          id: note.id,
          title: note.displayTitle,
        ),
    for (final entry in journalsController.unlockedEntries)
      EntityLink(
        type: 'journal',
        id: entry.id,
        title: entry.displayTitle,
      ),
    for (final task in tasksController.allTasks)
      if (task.id != excludeTaskId)
        EntityLink(
          type: 'task',
          id: task.id,
          title: task.title,
        ),
  ];

  return showModalBottomSheet<EntityLink>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _EntityLinkPickerSheet(items: items),
  );
}

class _EntityLinkPickerSheet extends StatefulWidget {
  const _EntityLinkPickerSheet({required this.items});

  final List<EntityLink> items;

  @override
  State<_EntityLinkPickerSheet> createState() => _EntityLinkPickerSheetState();
}

class _EntityLinkPickerSheetState extends State<_EntityLinkPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final filtered = _query.isEmpty
        ? widget.items
        : widget.items
            .where((item) => item.title.toLowerCase().contains(_query))
            .toList();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SizedBox(
        height: 400,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l10n.linksPickerTitle,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: l10n.linksPickerSearchHint,
                prefixIcon: const Icon(LucideIcons.search, size: 18),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        l10n.linksPickerEmpty,
                        style: TextStyle(color: palette.textMuted),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        final isNote = item.type == 'note';
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isNote
                                ? LucideIcons.stickyNote
                                : LucideIcons.circleCheck,
                            size: 19,
                            color: isNote
                                ? const Color(0xFF10B981)
                                : palette.accent,
                          ),
                          title: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            isNote ? l10n.linksTypeNote : l10n.linksTypeTask,
                          ),
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
