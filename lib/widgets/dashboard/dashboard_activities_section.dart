import '../../services/haptic_service.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/calendar_event_model.dart';
import '../../models/habit_model.dart';
import '../../models/task_item_model.dart';
import '../../models/task_priority.dart';
import '../../providers/calendar_controller.dart';
import '../../providers/habits_controller.dart';
import '../../providers/tasks_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format_cache.dart';
import '../calendar_event_sheet.dart';
import '../task_editor_sheet.dart';
import '../themed_checkmark.dart';
import 'dashboard_section_header.dart';

enum _ActivityKind { event, todo, habit }

class _ActivityEntry {
  const _ActivityEntry.event(this.event)
      : kind = _ActivityKind.event,
        task = null,
        habit = null;

  const _ActivityEntry.todo(this.task)
      : kind = _ActivityKind.todo,
        event = null,
        habit = null;

  const _ActivityEntry.habit(this.habit)
      : kind = _ActivityKind.habit,
        event = null,
        task = null;

  final _ActivityKind kind;
  final CalendarEventModel? event;
  final TaskItemModel? task;
  final HabitModel? habit;
}

/// Unified section combining Calendar events, Todos, and Habits for
/// [selectedDate] directly on the dashboard or calendar surface.
class DashboardActivitiesSection extends StatelessWidget {
  const DashboardActivitiesSection({
    super.key,
    required this.selectedDate,
    this.maxVisible = _maxAllVisible,
    this.showEvents = true,
    this.showTasks = true,
    this.showHabits = true,
    this.headerTrailingExtra,
    this.timelineBuilder,
    this.emptyMessage,
    this.emptySubtitle,
    this.useUnscheduledFallbackOnToday = true,
  });

  final DateTime selectedDate;
  final int? maxVisible;
  final bool showEvents;
  final bool showTasks;
  final bool showHabits;
  final Widget? headerTrailingExtra;
  final Widget Function(
    BuildContext context,
    List<CalendarEventModel> timedEvents,
  )? timelineBuilder;
  final String? emptyMessage;
  final String? emptySubtitle;
  final bool useUnscheduledFallbackOnToday;

  static const int _maxAllVisible = 5;

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<TaskItemModel> _tasksForDay(List<TaskItemModel> all, DateTime day) {
    final today = DateTime.now();
    final isToday = _isSameDay(day, today);
    final matching = all.where((t) => t.isVisibleOnDate(day)).toList();

    final result = (useUnscheduledFallbackOnToday && matching.isEmpty && isToday)
        ? all.where((t) => !t.isCompleted && t.due == null).toList()
        : matching;

    result.sort((a, b) {
      final aDone = a.isCompletedOnDate(day);
      final bDone = b.isCompletedOnDate(day);
      if (aDone != bDone) return aDone ? 1 : -1;
      if (isToday && a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      return b.priority.index.compareTo(a.priority.index);
    });
    return result;
  }

  Future<void> _openEvent(
    BuildContext context,
    CalendarController calController,
    CalendarEventModel event,
  ) async {
    final available = event.isReadOnly
        ? calController.calendars
        : calController.writableCalendars;
    if (available.isEmpty) return;

    final result = await CalendarEventSheet.show(
      context,
      calendars: available,
      initialDate: selectedDate,
      existingEvent: event,
    );
    if (result == null) return;

    if (result.action == CalendarSheetAction.delete) {
      await calController.deleteEvent(event);
      return;
    }

    await calController.updateEvent(
      event.copyWith(
        title: result.title,
        start: result.start,
        end: result.end,
        isAllDay: result.isAllDay,
        description: result.description,
        location: result.location,
      ),
    );
  }

  Future<void> _editTask(
    BuildContext context,
    TasksController controller,
    TaskItemModel existing,
  ) async {
    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: existing.taskListId,
      existingTask: existing,
      deleteAnchorDate: selectedDate,
    );
    if (result == null || !context.mounted) return;
    await TaskEditorSheet.applyExistingResult(
      context,
      controller,
      existing: existing,
      result: result,
    );
  }

  void _openAllActivitiesSheet(BuildContext context) {
    HapticService.action();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllActivitiesSheet(
        selectedDate: selectedDate,
        showEvents: showEvents,
        showTasks: showTasks,
        showHabits: showHabits,
        useUnscheduledFallbackOnToday: useUnscheduledFallbackOnToday,
        tasksForDay: _tasksForDay,
        buildEntries: _buildEntries,
        onOpenEvent: _openEvent,
        onEditTask: _editTask,
      ),
    );
  }

  List<_ActivityEntry> _buildEntries({
    required List<CalendarEventModel> events,
    required List<TaskItemModel> todos,
    required List<HabitModel> habits,
    required HabitsController habitsController,
  }) {
    final activeTodos =
        todos.where((t) => !t.isCompletedOnDate(selectedDate)).toList();
    final doneTodos =
        todos.where((t) => t.isCompletedOnDate(selectedDate)).toList();
    final activeHabits = habits
        .where((h) => !habitsController.isCompletedOn(h.id, selectedDate))
        .toList();
    final doneHabits = habits
        .where((h) => habitsController.isCompletedOn(h.id, selectedDate))
        .toList();

    return [
      for (final e in events) _ActivityEntry.event(e),
      for (final t in activeTodos) _ActivityEntry.todo(t),
      for (final h in activeHabits) _ActivityEntry.habit(h),
      for (final t in doneTodos) _ActivityEntry.todo(t),
      for (final h in doneHabits) _ActivityEntry.habit(h),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final cal = context.watch<CalendarController>();
    final tasks = context.watch<TasksController>();
    final habitsController = context.watch<HabitsController>();

    final events =
        showEvents ? cal.eventsForDay(selectedDate) : const <CalendarEventModel>[];
    final timedEvents = timelineBuilder != null
        ? events.where((e) => !e.isAllDay).toList(growable: false)
        : const <CalendarEventModel>[];
    final cardEvents = timelineBuilder != null && timedEvents.isNotEmpty
        ? events.where((e) => e.isAllDay).toList(growable: false)
        : events;

    final todos = showTasks
        ? _tasksForDay(tasks.allTasks, selectedDate)
        : const <TaskItemModel>[];
    final habits = showHabits
        ? habitsController.habitsForDate(selectedDate)
        : const <HabitModel>[];

    final doneTodos =
        todos.where((t) => t.isCompletedOnDate(selectedDate)).length;
    final doneHabits = habits
        .where((h) => habitsController.isCompletedOn(h.id, selectedDate))
        .length;
    final trackableTotal = todos.length + habits.length;
    final trackableDone = doneTodos + doneHabits;

    final entries = _buildEntries(
      events: cardEvents,
      todos: todos,
      habits: habits,
      habitsController: habitsController,
    );
    final shown =
        maxVisible != null ? entries.take(maxVisible!).toList() : entries;
    final remaining = entries.length - shown.length;
    final hasAnyContent = shown.isNotEmpty || timedEvents.isNotEmpty;

    final Widget? countPill = trackableTotal > 0
        ? DashboardProgressPill(done: trackableDone, total: trackableTotal)
        : (events.isNotEmpty
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(
                    context.shape.chipRadius.clamp(8.0, 999.0),
                  ),
                ),
                child: Text(
                  '${events.length}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              )
            : null);

    final Widget? headerTrailing =
        headerTrailingExtra != null && countPill != null
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  countPill,
                  const SizedBox(width: 4),
                  headerTrailingExtra!,
                ],
              )
            : (headerTrailingExtra ?? countPill);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.calendarCheck,
          title: l10n.dashboardActivitiesTitle,
          trailing: headerTrailing,
        ),
        const SizedBox(height: 10),
        if (!hasAnyContent)
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: DashboardEmptyState(
                icon: LucideIcons.calendarCheck,
                message: emptyMessage ?? l10n.dashboardNoActivities,
                subtitle: emptySubtitle ?? l10n.dashboardNoActivitiesHint,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 16,
                ),
              ),
            ),
          )
        else ...[
          if (timedEvents.isNotEmpty && timelineBuilder != null) ...[
            timelineBuilder!(context, timedEvents),
            if (shown.isNotEmpty) const SizedBox(height: 10),
          ],
          if (shown.isNotEmpty)
            Container(
              decoration: shape.cardDecoration(palette),
              child: Material(
                color: Colors.transparent,
                shape: shape.outlinedBorder(shape.cardRadius),
                clipBehavior: Clip.antiAlias,
                child: Column(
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
                        _ActivityKind.event => _CompactEventRow(
                            event: shown[i].event!,
                            onTap: () =>
                                _openEvent(context, cal, shown[i].event!),
                          ),
                        _ActivityKind.todo => _CompactTodoRow(
                            task: shown[i].task!,
                            selectedDate: selectedDate,
                            onToggle: () {
                              HapticService.completion();
                              tasks.toggleTaskCompletion(shown[i].task!);
                            },
                            onTap: () =>
                                _editTask(context, tasks, shown[i].task!),
                          ),
                        _ActivityKind.habit => _CompactHabitRow(
                            habit: shown[i].habit!,
                            controller: habitsController,
                            date: selectedDate,
                          ),
                      },
                    ],
                    if (remaining > 0) ...[
                      Divider(height: 1, color: palette.hairline),
                      InkWell(
                        onTap: () => _openAllActivitiesSheet(context),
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
      ],
    );
  }
}

class _AllActivitiesSheet extends StatelessWidget {
  const _AllActivitiesSheet({
    required this.selectedDate,
    required this.showEvents,
    required this.showTasks,
    required this.showHabits,
    required this.useUnscheduledFallbackOnToday,
    required this.tasksForDay,
    required this.buildEntries,
    required this.onOpenEvent,
    required this.onEditTask,
  });

  final DateTime selectedDate;
  final bool showEvents;
  final bool showTasks;
  final bool showHabits;
  final bool useUnscheduledFallbackOnToday;
  final List<TaskItemModel> Function(List<TaskItemModel>, DateTime) tasksForDay;
  final List<_ActivityEntry> Function({
    required List<CalendarEventModel> events,
    required List<TaskItemModel> todos,
    required List<HabitModel> habits,
    required HabitsController habitsController,
  }) buildEntries;
  final Future<void> Function(
    BuildContext context,
    CalendarController calController,
    CalendarEventModel event,
  ) onOpenEvent;
  final Future<void> Function(
    BuildContext context,
    TasksController controller,
    TaskItemModel existing,
  ) onEditTask;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final localeCode = Localizations.localeOf(context).toString();

    final cal = context.watch<CalendarController>();
    final tasks = context.watch<TasksController>();
    final habitsController = context.watch<HabitsController>();

    final events = showEvents
        ? cal.eventsForDay(selectedDate)
        : const <CalendarEventModel>[];
    final todos = showTasks
        ? tasksForDay(tasks.allTasks, selectedDate)
        : const <TaskItemModel>[];
    final habits = showHabits
        ? habitsController.habitsForDate(selectedDate)
        : const <HabitModel>[];

    final doneTodos =
        todos.where((t) => t.isCompletedOnDate(selectedDate)).length;
    final doneHabits = habits
        .where((h) => habitsController.isCompletedOn(h.id, selectedDate))
        .length;
    final trackableTotal = todos.length + habits.length;
    final trackableDone = doneTodos + doneHabits;

    final entries = buildEntries(
      events: events,
      todos: todos,
      habits: habits,
      habitsController: habitsController,
    );

    final dateLabel = DateFormatCache.format(
      'EEEE, d MMM y',
      selectedDate,
      localeCode,
    );

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(shape.cardRadius.clamp(20.0, 28.0)),
          ),
          border: Border(
            top: BorderSide(color: palette.hairline),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(
                          shape.chipRadius.clamp(8.0, 12.0),
                        ),
                      ),
                      child: Icon(
                        LucideIcons.calendarCheck,
                        size: 17,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.dashboardActivitiesTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            dateLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (trackableTotal > 0) ...[
                      DashboardProgressPill(
                        done: trackableDone,
                        total: trackableTotal,
                      ),
                      const SizedBox(width: 4),
                    ],
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        LucideIcons.x,
                        size: 18,
                        color: palette.textMuted,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.hairline),
              Flexible(
                child: entries.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 28,
                        ),
                        child: DashboardEmptyState(
                          icon: LucideIcons.calendarCheck,
                          message: l10n.dashboardNoActivities,
                          subtitle: l10n.dashboardNoActivitiesHint,
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 49,
                          endIndent: 14,
                          color: palette.hairline,
                        ),
                        itemBuilder: (context, index) {
                          final entry = entries[index];
                          return switch (entry.kind) {
                            _ActivityKind.event => _CompactEventRow(
                                event: entry.event!,
                                onTap: () =>
                                    onOpenEvent(context, cal, entry.event!),
                              ),
                            _ActivityKind.todo => _CompactTodoRow(
                                task: entry.task!,
                                selectedDate: selectedDate,
                                onToggle: () {
                                  HapticService.completion();
                                  tasks.toggleTaskCompletion(entry.task!);
                                },
                                onTap: () =>
                                    onEditTask(context, tasks, entry.task!),
                              ),
                            _ActivityKind.habit => _CompactHabitRow(
                                habit: entry.habit!,
                                controller: habitsController,
                                date: selectedDate,
                              ),
                          };
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactEventRow extends StatelessWidget {
  const _CompactEventRow({
    required this.event,
    required this.onTap,
  });

  final CalendarEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final timeLabel =
        event.isAllDay ? 'ALL DAY' : DateFormatCache.format('HH:mm', event.start);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: event.accentColor.withValues(alpha: 0.14),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 9)),
              ),
              child: Icon(
                LucideIcons.calendar,
                size: 13.5,
                color: event.accentColor,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (event.location.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 11.5,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            event.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ],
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
                  fontSize: event.isAllDay ? 9.5 : 11,
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                  letterSpacing: event.isAllDay ? 0.5 : 0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactTodoRow extends StatelessWidget {
  const _CompactTodoRow({
    required this.task,
    required this.selectedDate,
    required this.onToggle,
    required this.onTap,
  });

  final TaskItemModel task;
  final DateTime selectedDate;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final isDone = task.isCompletedOnDate(selectedDate);
    final hasPriority = !isDone && task.priority != TaskPriority.none;
    final isOverdue = !isDone && task.isOverdue;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            GestureDetector(
              onTap: onToggle,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: ThemedCheckmark(
                    checked: isDone,
                    checkShape: shape.checkShape,
                    ringColor:
                        hasPriority ? task.priority.color : palette.textMuted,
                    fillColor: palette.accent,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Row(
                children: [
                  if (task.isStarred && !isDone) ...[
                    Icon(
                      LucideIcons.star,
                      size: 13.5,
                      color: palette.warning,
                    ),
                    const SizedBox(width: 5),
                  ],
                  Expanded(
                    child: Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDone ? palette.textMuted : palette.textPrimary,
                        decoration: isDone ? TextDecoration.lineThrough : null,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (task.dueTime != null && task.dueTime!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isOverdue
                      ? palette.dangerSurface
                      : palette.surfaceSubtle,
                  borderRadius:
                      BorderRadius.circular(shape.chipRadius.clamp(6, 10)),
                ),
                child: Text(
                  task.dueTime!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOverdue ? palette.danger : palette.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ] else if (isOverdue) ...[
              const SizedBox(width: 8),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CompactHabitRow extends StatelessWidget {
  const _CompactHabitRow({
    required this.habit,
    required this.controller,
    required this.date,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;
    final isDone = controller.isCompletedOn(habit.id, date);
    final count = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final streak = controller.currentStreak(habit.id, referenceDate: date);

    return InkWell(
      onTap: () {
        HapticService.completion();
        controller.toggleOrIncrementHabit(habit.id, date);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: habitColor.withValues(alpha: 0.14),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(6, 9)),
              ),
              child: Icon(habit.icon, size: 13.5, color: habitColor),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: isDone ? palette.textMuted : palette.textPrimary,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (streak > 0 || target > 1) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (streak > 0) ...[
                          Icon(
                            LucideIcons.flame,
                            size: 11.5,
                            color: habitColor,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            habit.frequency == HabitFrequency.weeklyTarget
                                ? l10n.habitsStreakWeeks(streak)
                                : l10n.habitsStreakDays(streak),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: habitColor,
                            ),
                          ),
                        ],
                        if (streak > 0 && target > 1) const SizedBox(width: 8),
                        if (target > 1)
                          Text(
                            '$count/$target',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isDone ? habitColor : palette.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDone ? habitColor : palette.hairline,
                  width: 1.3,
                ),
              ),
              alignment: Alignment.center,
              child: isDone
                  ? const Icon(
                      LucideIcons.check,
                      size: 14,
                      color: Colors.white,
                    )
                  : target > 1 && count > 0
                      ? Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            color: habitColor,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        )
                      : Icon(
                          LucideIcons.plus,
                          size: 14,
                          color: palette.textSecondary,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
