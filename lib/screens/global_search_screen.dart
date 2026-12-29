import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/calendar_event_model.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../providers/calendar_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/app_database.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import '../widgets/task_editor_sheet.dart';
import 'main_shell.dart';
import 'note_editor_screen.dart';

enum SmartViewFilter { today, starred, all, notes }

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

  String _listTitle(TasksController controller, String listId) {
    final match = controller.taskLists.where((l) => l.id == listId).firstOrNull;
    return match?.title ?? 'List';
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

    final updated = task.copyWith(
      title: result.title,
      notes: result.notes,
      priority: result.priority,
      due: result.due,
      clearDue: result.due == null,
      dueTime: result.dueTime,
      clearDueTime: result.due == null || result.dueTime == null,
      repeatDays: result.repeatDays,
      recurrence: result.recurrence,
      clearRecurrence: result.recurrence == null,
      isStarred: result.isStarred,
      remindBeforeMinutes: result.remindBeforeMinutes,
    );
    if (result.taskListId != task.taskListId) {
      await controller.moveTaskToList(
        task,
        targetListId: result.taskListId,
        updatedValues: updated,
      );
    } else {
      await controller.updateTask(updated);
    }
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final tasksController = context.watch<TasksController>();
    final notesController = context.watch<NotesController>();
    final calendarController = context.watch<CalendarController>();

    final q = _query.trim().toLowerCase();

    final todayTasks = _allTasks.where(_isDueTodayOrOverdue).toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final starredTasks = _allTasks
        .where((t) => t.isStarred && !t.isCompleted)
        .toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final pendingTasks = _allTasks.where((t) => !t.isCompleted).toList()
      ..sort((a, b) => a.priority.sortWeight.compareTo(b.priority.sortWeight));
    final activeNotes =
        notesController.allNotes.where((n) => !n.isTrashed).toList();

    final filteredTasks = switch (_filter) {
      SmartViewFilter.today => todayTasks,
      SmartViewFilter.starred => starredTasks,
      SmartViewFilter.all => pendingTasks,
      SmartViewFilter.notes => const <TaskItemModel>[],
    }
        .where((t) => _matchesQuery(q, [t.title, t.notes]))
        .toList();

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

    final isEmpty =
        filteredTasks.isEmpty && filteredNotes.isEmpty && filteredEvents.isEmpty;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _searchController,
          autofocus: widget.autofocusSearch,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(
            hintText: 'Cari task, note, atau event...',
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
              tooltip: 'Hapus pencarian',
              icon: const Icon(Icons.close_rounded, size: 20),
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
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _FilterPill(
                  label: 'Hari Ini',
                  count: todayTasks.length,
                  icon: Icons.today_rounded,
                  selected: _filter == SmartViewFilter.today,
                  onTap: () => setState(() => _filter = SmartViewFilter.today),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Berbintang',
                  count: starredTasks.length,
                  icon: Icons.star_rounded,
                  selected: _filter == SmartViewFilter.starred,
                  onTap: () =>
                      setState(() => _filter = SmartViewFilter.starred),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Semua Task',
                  count: pendingTasks.length,
                  icon: Icons.inbox_rounded,
                  selected: _filter == SmartViewFilter.all,
                  onTap: () => setState(() => _filter = SmartViewFilter.all),
                ),
                const SizedBox(width: 8),
                _FilterPill(
                  label: 'Catatan',
                  count: activeNotes.length,
                  icon: Icons.sticky_note_2_outlined,
                  selected: _filter == SmartViewFilter.notes,
                  onTap: () => setState(() => _filter = SmartViewFilter.notes),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: palette.hairline),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : isEmpty
                    ? Center(
                        child: Text(
                          q.isEmpty
                              ? 'Belum ada item pada tampilan ini.'
                              : 'Tidak ada hasil untuk "$_query".',
                          style: TextStyle(color: palette.textMuted),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          if (filteredTasks.isNotEmpty) ...[
                            _SectionLabel(
                              title: 'TASKS',
                              count: filteredTasks.length,
                            ),
                            const SizedBox(height: 6),
                            for (final task in filteredTasks)
                              _CompactTaskRow(
                                task: task,
                                listTitle:
                                    _listTitle(tasksController, task.taskListId),
                                onToggle: () => _toggleTask(task),
                                onTap: () => _editTask(task),
                              ),
                          ],
                          if (filteredNotes.isNotEmpty) ...[
                            if (filteredTasks.isNotEmpty)
                              const SizedBox(height: 14),
                            _SectionLabel(
                              title: 'NOTES',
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
                              title: 'CALENDAR',
                              count: filteredEvents.length,
                            ),
                            const SizedBox(height: 6),
                            for (final event in filteredEvents)
                              _CompactEventRow(
                                event: event,
                                onTap: () {
                                  calendarController.selectDate(event.start);
                                  Navigator.of(context).pop();
                                  MainShell.switchToTab(context, 1);
                                },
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
    final bg = selected ? palette.textPrimary : palette.surfaceSubtle;
    final fg = selected ? palette.surface : palette.textSecondary;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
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

class _CompactTaskRow extends StatelessWidget {
  const _CompactTaskRow({
    required this.task,
    required this.listTitle,
    required this.onToggle,
    required this.onTap,
  });

  final TaskItemModel task;
  final String listTitle;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final cleanNotes = LinkAndTagUtils.stripLinks(task.notes);
    final ringColor = task.priority != TaskPriority.none
        ? task.priority.color
        : palette.textMuted;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(6, 2, 12, 2),
        leading: IconButton(
          icon: Icon(
            task.isCompleted
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            size: 20,
            color: task.isCompleted ? palette.accent : ringColor,
          ),
          onPressed: onToggle,
        ),
        title: Row(
          children: [
            if (task.isStarred) ...[
              const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
            ),
          ],
        ),
        subtitle: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                listTitle,
                style: TextStyle(fontSize: 10.5, color: palette.textSecondary),
              ),
            ),
            if (task.due != null) ...[
              const SizedBox(width: 6),
              Text(
                DateFormat('d MMM').format(task.due!),
                style: TextStyle(
                  fontSize: 11,
                  color: task.isOverdue ? palette.danger : palette.textMuted,
                ),
              ),
            ],
            if (cleanNotes.isNotEmpty) ...[
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  cleanNotes,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: palette.textMuted),
                ),
              ),
            ],
          ],
        ),
      ),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: const Icon(
          Icons.sticky_note_2_outlined,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: ListTile(
        dense: true,
        onTap: onTap,
        leading: Icon(
          Icons.event_outlined,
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
