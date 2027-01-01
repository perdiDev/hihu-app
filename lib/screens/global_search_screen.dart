import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/calendar_event_model.dart';
import '../models/habit_model.dart';
import '../models/nav_tab.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/app_database.dart';
import '../theme/app_theme.dart';
import '../widgets/app_skeleton.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import '../widgets/misa_mascot.dart';
import '../utils/link_and_tag_utils.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_tile.dart';
import 'habit_detail_screen.dart';
import 'main_shell.dart';
import 'note_editor_screen.dart';

enum SmartViewFilter { today, starred, all, notes, habits }

/// Cross-list Smart Views (Today / Starred / All / Notes) and Global Search
/// across Tasks, Notes, and Calendar events.
class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({
    super.key,
    this.initialFilter = SmartViewFilter.today,
    this.autofocusSearch = true,
  });

  final SmartViewFilter initialFilter;
  final bool autofocusSearch;

  static Future<void> open(
    BuildContext context, {
    SmartViewFilter initialFilter = SmartViewFilter.today,
    bool autofocusSearch = true,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'global_search'),
        builder: (_) => GlobalSearchScreen(
          initialFilter: initialFilter,
          autofocusSearch: autofocusSearch,
        ),
      ),
    );
  }

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen> {
  late final TextEditingController _searchController;
  late SmartViewFilter _filter;
  String _query = '';
  bool _loading = true;
  List<TaskItemModel> _allTasks = const [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _filter = widget.initialFilter;
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final tasksController = context.read<TasksController>();
    final notesController = context.read<NotesController>();
    final userId = tasksController.currentUserId;

    await notesController.initializeIfNeeded(userId: userId);
    List<TaskItemModel> tasks = tasksController.allTasks;
    if (userId != null) {
      try {
        final cached = await AppDatabase.instance.getAllTasks(userId);
        if (cached.isNotEmpty) {
          tasks = cached;
        }
      } catch (_) {
        // Fall back to active list in memory.
      }
    }
    if (!mounted) return;
    setState(() {
      _allTasks = tasks;
      _loading = false;
    });
  }

  String _listTitle(
    AppLocalizations l10n,
    TasksController controller,
    String listId,
  ) {
    final match = controller.taskLists.where((l) => l.id == listId).firstOrNull;
    return match?.title ?? l10n.searchListFallback;
  }

  bool _matchesQuery(String q, List<String> fields) {
    if (q.isEmpty) return true;
    for (final f in fields) {
      if (f.toLowerCase().contains(q)) return true;
    }
    return false;
  }

  bool _isDueTodayOrOverdue(TaskItemModel task) {
    if (task.isCompleted || task.isRecurringCompletedToday()) return false;
    return task.isDueToday || task.isOverdue;
  }

  Future<void> _toggleTask(TaskItemModel task) async {
    final controller = context.read<TasksController>();
    await controller.toggleTaskCompletion(task);
    if (!mounted) return;
    await _loadData();
  }

  Future<void> _editTask(TaskItemModel task) async {
    final controller = context.read<TasksController>();
    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: task.taskListId,
      existingTask: task,
    );
    if (result == null || !mounted) return;

    await TaskEditorSheet.applyExistingResult(
      context,
      controller,
      existing: task,
      result: result,
    );
    if (!mounted) return;
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final tasksController = context.watch<TasksController>();
    final notesController = context.watch<NotesController>();
    final calendarController = context.watch<CalendarController>();
    final habitsController = context.watch<HabitsController>();

    final q = _query.trim().toLowerCase();

    final subtasksByParent = <String, List<TaskItemModel>>{};
    for (final t in _allTasks) {
      final parentId = t.parent;
      if (parentId != null && parentId.isNotEmpty) {
        subtasksByParent.putIfAbsent(parentId, () => <TaskItemModel>[]).add(t);
      }
    }
    final topLevelTasks = _allTasks
        .where((t) => t.parent == null)
        .map(
          (t) => subtasksByParent.containsKey(t.id)
              ? t.copyWith(subtasks: subtasksByParent[t.id])
              : t,
        )
        .toList();

    final todayTasks = topLevelTasks.where(_isDueTodayOrOverdue).toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final starredTasks = topLevelTasks
        .where((t) => t.isStarred && !t.isCompleted && !t.isRecurringCompletedToday())
        .toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final pendingTasks = topLevelTasks
        .where((t) => !t.isCompleted && !t.isRecurringCompletedToday())
        .toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final activeNotes =
        notesController.unlockedNotes.where((n) => !n.isTrashed).toList();

    final filteredTasks = switch (_filter) {
      SmartViewFilter.today => todayTasks,
      SmartViewFilter.starred => starredTasks,
      SmartViewFilter.all => pendingTasks,
      SmartViewFilter.notes => const <TaskItemModel>[],
      SmartViewFilter.habits => const <TaskItemModel>[],
    }
        .where((t) => _matchesQuery(q, [t.title, t.notes]))
        .toList();

    final filteredHabits = (q.isNotEmpty || _filter == SmartViewFilter.habits)
        ? habitsController.searchHabits(q)
        : const <HabitModel>[];

    final filteredNotes = (q.isNotEmpty || _filter == SmartViewFilter.notes)
        ? activeNotes
            .where((n) => _matchesQuery(q, [n.title, n.content, n.tags.join(' ')]))
            .toList()
        : const <NoteModel>[];

    final filteredEvents = q.isNotEmpty
        ? calendarController.events
            .where((e) => _matchesQuery(q, [e.title, e.description, e.location]))
            .toList()
        : const <CalendarEventModel>[];

    final isEmpty = filteredTasks.isEmpty &&
        filteredNotes.isEmpty &&
        filteredEvents.isEmpty &&
        filteredHabits.isEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          autofocus: widget.autofocusSearch,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: l10n.searchHint,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
            hintStyle: TextStyle(color: palette.textMuted),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              tooltip: l10n.searchClearTooltip,
              icon: const Icon(LucideIcons.x),
              onPressed: () {
                _searchController.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: HorizontalScrollEdgeFade(
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                children: [
                _FilterPill(
                  label: l10n.searchFilterToday,
                  count: todayTasks.length,
                  icon: LucideIcons.calendar,
                  selected: _filter == SmartViewFilter.today,
                  onTap: () => setState(() => _filter = SmartViewFilter.today),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: l10n.searchFilterStarred,
                  count: starredTasks.length,
                  icon: LucideIcons.star,
                  selected: _filter == SmartViewFilter.starred,
                  onTap: () =>
                      setState(() => _filter = SmartViewFilter.starred),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: l10n.searchFilterAll,
                  count: pendingTasks.length,
                  icon: LucideIcons.inbox,
                  selected: _filter == SmartViewFilter.all,
                  onTap: () => setState(() => _filter = SmartViewFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: l10n.searchFilterNotes,
                  count: activeNotes.length,
                  icon: LucideIcons.stickyNote,
                  selected: _filter == SmartViewFilter.notes,
                  onTap: () => setState(() => _filter = SmartViewFilter.notes),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: l10n.searchFilterHabits,
                  count: habitsController.activeHabits.length,
                  icon: LucideIcons.repeat,
                  selected: _filter == SmartViewFilter.habits,
                  onTap: () => setState(() => _filter = SmartViewFilter.habits),
                ),
              ],
            ),
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Expanded(
            child: _loading
                ? const AppSkeletonList(count: 5, itemHeight: 64)
                : isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (context.shape.showsMisa)
                                MisaMascot(
                                  size: q.isEmpty ? 104 : 124,
                                  pose: q.isEmpty
                                      ? MisaPose.peeking
                                      : MisaPose.sitting,
                                  expression: q.isEmpty
                                      ? MisaExpression.winking
                                      : MisaExpression.thinking,
                                  animation: q.isEmpty
                                      ? MisaAnimation.idle
                                      : MisaAnimation.sway,
                                )
                              else
                                Container(
                                  width: 52,
                                  height: 52,
                                  decoration: BoxDecoration(
                                    color: palette.accent
                                        .withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    LucideIcons.search,
                                    size: 24,
                                    color: palette.accent,
                                  ),
                                ),
                              const SizedBox(height: 10),
                              Text(
                                q.isEmpty
                                    ? l10n.searchEmptyView
                                    : l10n.searchEmptyQuery(_query),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: palette.textMuted),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          if (filteredTasks.isNotEmpty) ...[
                            _SectionLabel(
                              title: l10n.searchSectionTasks,
                              count: filteredTasks.length,
                            ),
                            const SizedBox(height: 6),
                            for (final task in filteredTasks) ...[
                              Padding(
                                padding: const EdgeInsets.only(left: 4, bottom: 2),
                                child: Text(
                                  _listTitle(l10n, tasksController, task.taskListId),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: palette.textMuted,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ),
                              TaskTile(
                                task: task,
                                compact: true,
                                onToggle: () => _toggleTask(task),
                                onEdit: () => _editTask(task),
                                onDelete: () async {
                                  await tasksController.deleteTask(task);
                                  await _loadData();
                                },
                                onToggleSubtask: (sub) => _toggleTask(sub),
                                onAddSubtask: (title) async {
                                  await tasksController.addTask(
                                    title: title,
                                    taskListId: task.taskListId,
                                    parentId: task.id,
                                  );
                                  await _loadData();
                                },
                                onDeleteSubtask: (sub) async {
                                  await tasksController.deleteTask(sub);
                                  await _loadData();
                                },
                              ),
                            ],
                          ],
                          if (filteredNotes.isNotEmpty) ...[
                            if (filteredTasks.isNotEmpty)
                              const SizedBox(height: 14),
                            _SectionLabel(
                              title: l10n.searchSectionNotes,
                              count: filteredNotes.length,
                            ),
                            const SizedBox(height: 6),
                            for (final note in filteredNotes)
                              _CompactNoteRow(
                                note: note,
                                onTap: () => NoteEditorScreen.open(
                                  context,
                                  existingNote: note,
                                ),
                              ),
                          ],
                          if (filteredEvents.isNotEmpty) ...[
                            if (filteredTasks.isNotEmpty ||
                                filteredNotes.isNotEmpty)
                              const SizedBox(height: 14),
                            _SectionLabel(
                              title: l10n.searchSectionCalendar,
                              count: filteredEvents.length,
                            ),
                            const SizedBox(height: 6),
                            for (final event in filteredEvents)
                              _CompactEventRow(
                                event: event,
                                onTap: () {
                                  calendarController.selectDate(event.start);
                                  Navigator.of(context).pop();
                                  MainShell.switchToTab(
                                    context,
                                    AppNavTab.calendar,
                                  );
                                },
                              ),
                          ],
                          if (filteredHabits.isNotEmpty) ...[
                            if (filteredTasks.isNotEmpty ||
                                filteredNotes.isNotEmpty ||
                                filteredEvents.isNotEmpty)
                              const SizedBox(height: 14),
                            _SectionLabel(
                              title: l10n.searchSectionHabits,
                              count: filteredHabits.length,
                            ),
                            const SizedBox(height: 6),
                            for (final h in filteredHabits)
                              ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                leading: Icon(h.icon, color: h.color, size: 20),
                                title: Text(
                                  h.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                subtitle: h.hasCategory
                                    ? Text(
                                        h.category,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: palette.textMuted,
                                        ),
                                      )
                                    : null,
                                trailing: const Icon(
                                  LucideIcons.chevronRight,
                                  size: 18,
                                ),
                                onTap: () => HabitDetailScreen.open(
                                  context,
                                  habitId: h.id,
                                ),
                              ),
                          ],
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final chipRadius = shape.borderRadiusOf(shape.chipRadius.clamp(2, 12));
    final bg = selected ? palette.textPrimary : palette.surfaceSubtle;
    final fg = selected ? palette.surface : palette.textSecondary;

    return InkWell(
      borderRadius: chipRadius,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: chipRadius,
          border: Border.all(
            color: selected ? palette.textPrimary : palette.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: fg,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                color: fg.withValues(alpha: 0.78),
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Text(title, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(width: 6),
        Text(
          '$count',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: palette.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}

class _CompactNoteRow extends StatelessWidget {
  const _CompactNoteRow({required this.note, required this.onTap});

  final NoteModel note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: shape.cardDecoration(
        palette,
        radiusOverride: shape.cardRadius.clamp(4, 16),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: const Icon(
          LucideIcons.stickyNote,
          size: 19,
          color: Color(0xFF10B981),
        ),
        title: Text(
          note.displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: palette.textPrimary,
          ),
        ),
        subtitle: note.previewText.isEmpty
            ? null
            : Text(
                LinkAndTagUtils.stripLinks(note.previewText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11.5, color: palette.textMuted),
              ),
      ),
    );
  }
}

class _CompactEventRow extends StatelessWidget {
  const _CompactEventRow({required this.event, required this.onTap});

  final CalendarEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: shape.cardDecoration(
        palette,
        radiusOverride: shape.cardRadius.clamp(4, 16),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: Icon(
          LucideIcons.calendar,
          size: 19,
          color: palette.accent,
        ),
        title: Text(
          event.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: palette.textPrimary,
          ),
        ),
        subtitle: Text(
          DateFormat('EEE, d MMM · HH:mm').format(event.start),
          style: TextStyle(fontSize: 11.5, color: palette.textMuted),
        ),
      ),
    );
  }
}
