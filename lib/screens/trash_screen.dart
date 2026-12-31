import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../models/journal_entry_model.dart';
import '../models/note_model.dart';
import '../models/trash_item_model.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/misa_mascot.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';

/// Unified 30-day Trash Bin for Notes, Todos, Habits, and Journals with
/// category filter chips, remaining-days countdown, restore, and permanent delete.
class TrashScreen extends StatefulWidget {
  const TrashScreen({
    super.key,
    this.initialCategory = TrashCategory.all,
  });

  final TrashCategory initialCategory;

  static Future<void> open(
    BuildContext context, {
    TrashCategory initialCategory = TrashCategory.all,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TrashScreen(initialCategory: initialCategory),
      ),
    );
  }

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  late TrashCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final tasks = context.read<TasksController>();
      final uid = tasks.currentUserId;
      final notes = context.read<NotesController>();
      final habits = context.read<HabitsController>();
      final journals = context.read<JournalsController>();

      notes.initializeIfNeeded(userId: uid).then((_) => notes.purgeExpiredTrash());
      habits.initializeIfNeeded(userId: uid).then((_) => habits.purgeExpiredTrash());
      journals.initializeIfNeeded(userId: uid).then((_) => journals.purgeExpiredTrash());
      tasks.purgeExpiredTaskTrash();
    });
  }

  String _categoryLabel(AppLocalizations l10n, TrashCategory cat) {
    switch (cat) {
      case TrashCategory.all:
        return l10n.trashChipAll;
      case TrashCategory.note:
        return l10n.trashChipNotes;
      case TrashCategory.todo:
        return l10n.trashChipTodos;
      case TrashCategory.habit:
        return l10n.trashChipHabits;
      case TrashCategory.journal:
        return l10n.trashChipJournals;
    }
  }

  IconData _categoryIcon(TrashCategory cat) {
    switch (cat) {
      case TrashCategory.all:
        return LucideIcons.trash2;
      case TrashCategory.note:
        return LucideIcons.stickyNote;
      case TrashCategory.todo:
        return LucideIcons.circleCheck;
      case TrashCategory.habit:
        return LucideIcons.repeat;
      case TrashCategory.journal:
        return LucideIcons.bookOpen;
    }
  }

  List<_UnifiedTrashEntry> _buildEntries({
    required NotesController notes,
    required TasksController tasks,
    required HabitsController habits,
    required JournalsController journals,
    required String localeTag,
  }) {
    final entries = <_UnifiedTrashEntry>[];

    if (_selectedCategory == TrashCategory.all ||
        _selectedCategory == TrashCategory.note) {
      for (final note in notes.trashedNotes) {
        final preview = note.previewText.trim().isNotEmpty
            ? note.previewText.trim().replaceAll('\n', ' ')
            : (note.hasChecklist
                ? '${note.checklistCompletedCount}/${note.checklistTotalCount} checklist'
                : '');
        entries.add(
          _UnifiedTrashEntry(
            id: note.id,
            category: TrashCategory.note,
            title: note.displayTitle,
            subtitle: preview,
            trashedAt: note.effectiveTrashedAt,
            icon: LucideIcons.stickyNote,
            note: note,
          ),
        );
      }
    }

    if (_selectedCategory == TrashCategory.all ||
        _selectedCategory == TrashCategory.todo) {
      for (final item in tasks.trashedTasks) {
        final parts = <String>[];
        if (item.taskListTitle.trim().isNotEmpty) {
          parts.add(item.taskListTitle.trim());
        }
        if (item.task.due != null) {
          parts.add(DateFormat('d MMM', localeTag).format(item.task.due!));
        }
        if (item.task.subtasks.isNotEmpty) {
          parts.add('${item.task.subtasks.length} subtask');
        }
        entries.add(
          _UnifiedTrashEntry(
            id: item.id,
            category: TrashCategory.todo,
            title: item.title.trim().isEmpty ? '(Untitled)' : item.title,
            subtitle: parts.join(' • '),
            trashedAt: item.trashedAt,
            icon: LucideIcons.circleCheck,
            trashedTask: item,
          ),
        );
      }
    }

    if (_selectedCategory == TrashCategory.all ||
        _selectedCategory == TrashCategory.habit) {
      for (final habit in habits.trashedHabits) {
        final parts = <String>[];
        if (habit.hasCategory) parts.add(habit.category.trim());
        if (habit.description.trim().isNotEmpty) {
          parts.add(habit.description.trim());
        }
        entries.add(
          _UnifiedTrashEntry(
            id: habit.id,
            category: TrashCategory.habit,
            title: habit.title,
            subtitle: parts.join(' • '),
            trashedAt: habit.effectiveTrashedAt,
            icon: habit.icon,
            accentColor: habit.color,
            habit: habit,
          ),
        );
      }
    }

    if (_selectedCategory == TrashCategory.all ||
        _selectedCategory == TrashCategory.journal) {
      for (final entry in journals.trashedEntries) {
        final parts = <String>[];
        if (entry.mood != JournalMood.none) {
          parts.add('${entry.mood.emoji} ${entry.mood.label}');
        }
        parts.add(entry.dateKey);
        final preview = entry.previewText.trim().replaceAll('\n', ' ');
        if (preview.isNotEmpty) parts.add(preview);
        entries.add(
          _UnifiedTrashEntry(
            id: entry.id,
            category: TrashCategory.journal,
            title: entry.displayTitle,
            subtitle: parts.join(' • '),
            trashedAt: entry.effectiveTrashedAt,
            icon: LucideIcons.bookOpen,
            journal: entry,
          ),
        );
      }
    }

    entries.sort((a, b) => b.trashedAt.compareTo(a.trashedAt));
    return entries;
  }

  Future<void> _restoreEntry(_UnifiedTrashEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    switch (entry.category) {
      case TrashCategory.note:
        await context.read<NotesController>().restoreFromTrash(entry.id);
        break;
      case TrashCategory.todo:
        await context.read<TasksController>().restoreTrashedTask(entry.id);
        break;
      case TrashCategory.habit:
        await context.read<HabitsController>().restoreFromTrash(entry.id);
        break;
      case TrashCategory.journal:
        await context.read<JournalsController>().restoreFromTrash(entry.id);
        break;
      case TrashCategory.all:
        break;
    }

    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.trashRestoredFeedback(entry.title)),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteForever(_UnifiedTrashEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await AppFeedback.confirm(
      context,
      title: l10n.trashDeleteOneTitle,
      message: l10n.trashDeleteOneMessage(entry.title),
      confirmLabel: l10n.trashDeleteForever,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    switch (entry.category) {
      case TrashCategory.note:
        await context.read<NotesController>().deletePermanently(entry.id);
        break;
      case TrashCategory.todo:
        await context
            .read<TasksController>()
            .deleteTrashedTaskPermanently(entry.id);
        break;
      case TrashCategory.habit:
        await context.read<HabitsController>().deleteHabit(entry.id);
        break;
      case TrashCategory.journal:
        await context
            .read<JournalsController>()
            .deleteEntryPermanently(entry.id);
        break;
      case TrashCategory.all:
        break;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.trashDeletedForeverFeedback),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmEmpty(int visibleCount) async {
    if (visibleCount <= 0) return;
    final l10n = AppLocalizations.of(context);
    final title = _selectedCategory == TrashCategory.all
        ? l10n.trashEmptyAllTitle
        : l10n.trashEmptyCategoryTitle(
            _categoryLabel(l10n, _selectedCategory),
          );

    final confirmed = await AppFeedback.confirm(
      context,
      title: title,
      message: l10n.trashEmptyConfirmMessage(visibleCount),
      confirmLabel: l10n.trashEmptyAction,
      isDestructive: true,
      header: context.shape.showsMisa
          ? const MisaMascot(
              size: 108,
              pose: MisaPose.standing,
              expression: MisaExpression.crying,
              animation: MisaAnimation.tremble,
            )
          : null,
    );
    if (!confirmed || !mounted) return;

    final notes = context.read<NotesController>();
    final tasks = context.read<TasksController>();
    final habits = context.read<HabitsController>();
    final journals = context.read<JournalsController>();

    switch (_selectedCategory) {
      case TrashCategory.all:
        await Future.wait([
          notes.emptyTrash(),
          tasks.emptyTaskTrash(),
          habits.emptyTrash(),
          journals.emptyTrash(),
        ]);
        break;
      case TrashCategory.note:
        await notes.emptyTrash();
        break;
      case TrashCategory.todo:
        await tasks.emptyTaskTrash();
        break;
      case TrashCategory.habit:
        await habits.emptyTrash();
        break;
      case TrashCategory.journal:
        await journals.emptyTrash();
        break;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.trashEmptiedFeedback),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    final notes = context.watch<NotesController>();
    final tasks = context.watch<TasksController>();
    final habits = context.watch<HabitsController>();
    final journals = context.watch<JournalsController>();

    final counts = <TrashCategory, int>{
      TrashCategory.note: notes.trashedCount,
      TrashCategory.todo: tasks.trashedCount,
      TrashCategory.habit: habits.trashedCount,
      TrashCategory.journal: journals.trashedCount,
    };
    final totalCount = counts.values.fold<int>(0, (sum, c) => sum + c);
    counts[TrashCategory.all] = totalCount;

    final entries = _buildEntries(
      notes: notes,
      tasks: tasks,
      habits: habits,
      journals: journals,
      localeTag: localeTag,
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(l10n.trashTitle),
            if (totalCount > 0) ...[
              const SizedBox(width: 8),
              Text(
                '$totalCount',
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
          if (entries.isNotEmpty)
            TextButton(
              onPressed: () => _confirmEmpty(entries.length),
              style: TextButton.styleFrom(
                foregroundColor: palette.danger,
              ),
              child: Text(l10n.trashEmptyAction),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // 30-day auto-delete info banner
          Container(
            margin: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(shape.cardRadius.clamp(8, 16)),
              border: Border.all(color: palette.hairline, width: shape.borderWidth),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.trash2,
                  size: 18,
                  color: palette.textSecondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.trashRetentionBanner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Category filter chips
          SizedBox(
            height: 40,
            child: HorizontalScrollEdgeFade(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final category in TrashCategory.values) ...[
                    _TrashCategoryChip(
                      icon: _categoryIcon(category),
                      label: _categoryLabel(l10n, category),
                      count: counts[category] ?? 0,
                      selected: _selectedCategory == category,
                      onTap: () => setState(() => _selectedCategory = category),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Items list or empty state
          Expanded(
            child: entries.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (shape.showsMisa)
                            const MisaMascot(
                              size: 128,
                              pose: MisaPose.standing,
                              expression: MisaExpression.proud,
                              animation: MisaAnimation.idle,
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
                                LucideIcons.trash2,
                                size: 26,
                                color: palette.accent,
                              ),
                            ),
                          const SizedBox(height: 10),
                          Text(
                            _selectedCategory == TrashCategory.all
                                ? l10n.trashEmptyStateTitle
                                : l10n.trashEmptyStateCategoryTitle(
                                    _categoryLabel(l10n, _selectedCategory),
                                  ),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.trashEmptyStateSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      2,
                      16,
                      MediaQuery.paddingOf(context).bottom + 24,
                    ),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, index) {
                      final entry = entries[index];
                      return _TrashItemCard(
                        entry: entry,
                        categoryLabel: _categoryLabel(l10n, entry.category),
                        daysLeftLabel: l10n.trashDaysLeft(
                          TrashRetention.remainingDays(entry.trashedAt),
                        ),
                        isExpiringSoon:
                            TrashRetention.remainingDays(entry.trashedAt) <= 3,
                        restoreLabel: l10n.trashRestore,
                        deleteLabel: l10n.trashDeleteForever,
                        onRestore: () => _restoreEntry(entry),
                        onDeleteForever: () => _deleteForever(entry),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _UnifiedTrashEntry {
  const _UnifiedTrashEntry({
    required this.id,
    required this.category,
    required this.title,
    required this.subtitle,
    required this.trashedAt,
    required this.icon,
    this.accentColor,
    this.note,
    this.trashedTask,
    this.habit,
    this.journal,
  });

  final String id;
  final TrashCategory category;
  final String title;
  final String subtitle;
  final DateTime trashedAt;
  final IconData icon;
  final Color? accentColor;
  final NoteModel? note;
  final TrashedTaskModel? trashedTask;
  final HabitModel? habit;
  final JournalEntryModel? journal;
}

class _TrashCategoryChip extends StatelessWidget {
  const _TrashCategoryChip({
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
    final theme = Theme.of(context);

    final bg = selected ? palette.accent : palette.surface;
    final fg = selected ? Colors.white : palette.textSecondary;
    final borderColor = selected ? palette.accent : palette.hairline;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(shape.chipRadius),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(shape.chipRadius),
          border: Border.all(color: borderColor, width: shape.borderWidth),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: fg,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '$count',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: selected ? Colors.white : palette.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrashItemCard extends StatelessWidget {
  const _TrashItemCard({
    required this.entry,
    required this.categoryLabel,
    required this.daysLeftLabel,
    required this.isExpiringSoon,
    required this.restoreLabel,
    required this.deleteLabel,
    required this.onRestore,
    required this.onDeleteForever,
  });

  final _UnifiedTrashEntry entry;
  final String categoryLabel;
  final String daysLeftLabel;
  final bool isExpiringSoon;
  final String restoreLabel;
  final String deleteLabel;
  final VoidCallback onRestore;
  final VoidCallback onDeleteForever;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final badgeColor = entry.accentColor ?? palette.accent;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Category badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(entry.icon, size: 13, color: badgeColor),
                    const SizedBox(width: 4),
                    Text(
                      categoryLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: badgeColor,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              // Remaining days pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isExpiringSoon
                      ? palette.dangerSurface
                      : palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  daysLeftLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: isExpiringSoon
                        ? palette.danger
                        : palette.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            entry.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              color: palette.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (entry.subtitle.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              entry.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
                height: 1.35,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Divider(height: 1, color: palette.hairline),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRestore,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: palette.accent,
                    side: BorderSide(
                      color: palette.accent.withValues(alpha: 0.35),
                      width: shape.borderWidth,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    visualDensity: VisualDensity.compact,
                    shape: shape.outlinedBorder(shape.buttonRadius.clamp(6, 16)),
                  ),
                  icon: const Icon(LucideIcons.archiveRestore, size: 17),
                  label: Text(restoreLabel),
                ),
              ),
              const SizedBox(width: 10),
              IconButton(
                tooltip: deleteLabel,
                onPressed: onDeleteForever,
                style: IconButton.styleFrom(
                  foregroundColor: palette.danger,
                  backgroundColor: palette.dangerSurface,
                  shape: shape.outlinedBorder(shape.buttonRadius.clamp(6, 16)),
                ),
                icon: const Icon(LucideIcons.trash2, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
