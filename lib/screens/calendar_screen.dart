import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/recurring_delete_dialog.dart';
import '../widgets/themed_checkmark.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
  int _monthSlideDirection = 1;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  List<TaskItemModel> _tasksDueOn(
    List<TaskItemModel> allTasks,
    DateTime day,
  ) {
    final matching = allTasks.where((t) => t.isVisibleOnDate(day)).toList();
    matching.sort((a, b) {
      final aDone = a.isCompletedOnDate(day);
      final bDone = b.isCompletedOnDate(day);
      if (aDone != bDone) return aDone ? 1 : -1;
      if (a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      return 0;
    });
    return matching;
  }

  bool _hasTaskDueOn(List<TaskItemModel> allTasks, DateTime day) {
    return allTasks.any((t) => t.isVisibleOnDate(day));
  }

  void _changeMonth(CalendarController controller, int delta) {
    setState(() => _monthSlideDirection = delta >= 0 ? 1 : -1);
    controller.changeMonth(delta);
  }

  void _jumpToToday(CalendarController controller) {
    final today = _today();
    final currentMonth = controller.focusedMonth;
    if (today.year != currentMonth.year || today.month != currentMonth.month) {
      final isAfter = today.isAfter(currentMonth);
      setState(() => _monthSlideDirection = isAfter ? 1 : -1);
    }
    controller.jumpToToday();
  }

  Future<void> _openEventSheet(
    CalendarController calController, {
    CalendarEventModel? existing,
  }) async {
    final writable = calController.writableCalendars;
    final available = existing != null && existing.isReadOnly
        ? calController.calendars
        : writable;
    if (available.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No writable Google Calendar available.'),
        ),
      );
      return;
    }

    final result = await CalendarEventSheet.show(
      context,
      calendars: available,
      initialDate: calController.selectedDate,
      existingEvent: existing,
    );
    if (result == null) return;

    if (result.action == CalendarSheetAction.delete && existing != null) {
      await calController.deleteEvent(existing);
      return;
    }

    if (existing != null) {
      await calController.updateEvent(
        existing.copyWith(
          title: result.title,
          start: result.start,
          end: result.end,
          isAllDay: result.isAllDay,
          description: result.description,
          location: result.location,
        ),
      );
    } else {
      await calController.createEvent(
        calendarId: result.calendarId,
        title: result.title,
        start: result.start,
        end: result.end,
        isAllDay: result.isAllDay,
        description: result.description,
        location: result.location,
      );
    }
  }

  Future<void> _showCalendarFilterSheet(CalendarController controller) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final palette = ctx.palette;
        return Consumer<CalendarController>(
          builder: (_, cal, __) => SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: palette.hairline,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Calendars', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  if (cal.calendars.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        'No calendars synced yet.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    )
                  else
                    for (final info in cal.calendars)
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => cal.toggleCalendarVisibility(info.id),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: info.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  info.summary,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ),
                              Icon(
                                cal.isCalendarVisible(info.id)
                                    ? Icons.check_circle_rounded
                                    : Icons.circle_outlined,
                                size: 20,
                                color: cal.isCalendarVisible(info.id)
                                    ? palette.accent
                                    : palette.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _handleDeleteCalendarTask(
    TasksController tasksController,
    TaskItemModel task,
    DateTime selectedDate,
  ) async {
    if (!task.hasRepeat) {
      await tasksController.deleteTask(task);
      return;
    }
    final scope = await showRecurringDeleteDialog(
      context,
      taskTitle: task.title,
      anchorDate: selectedDate,
    );
    if (scope == null || !mounted) return;
    final mode = switch (scope) {
      RecurringDeleteScope.thisOnly => 'thisOnly',
      RecurringDeleteScope.thisAndFollowing => 'thisAndFollowing',
      RecurringDeleteScope.allIncludingPrevious => 'all',
    };
    await tasksController.deleteRecurringTask(
      task,
      anchorDate: selectedDate,
      mode: mode,
    );
  }

  String _agendaCountLabel(int eventsCount, int tasksCount) {
    final parts = <String>[];
    if (eventsCount > 0) {
      parts.add('$eventsCount ${eventsCount == 1 ? 'event' : 'events'}');
    }
    if (tasksCount > 0) {
      parts.add('$tasksCount ${tasksCount == 1 ? 'task' : 'tasks'}');
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final calController = context.watch<CalendarController>();
    final tasksController = context.watch<TasksController>();

    final today = _today();
    final selectedDate = calController.selectedDate;
    final focusedMonth = calController.focusedMonth;
    final isTodaySelected = _isSameDay(selectedDate, today);
    final isCurrentMonth =
        focusedMonth.year == today.year && focusedMonth.month == today.month;
    final isViewingToday = isTodaySelected && isCurrentMonth;

    final dayEvents = calController.eventsForDay(selectedDate);
    final allDayEvents =
        dayEvents.where((e) => e.isAllDay).toList(growable: false);
    final timedEvents =
        dayEvents.where((e) => !e.isAllDay).toList(growable: false);
    final dayTasks = _tasksDueOn(tasksController.allTasks, selectedDate);
    final hasHiddenCalendars = calController.calendars.isNotEmpty &&
        calController.visibleCalendarIds.length <
            calController.calendars.length;

    final monthName = DateFormat('MMMM').format(focusedMonth);
    final yearText = DateFormat('yyyy').format(focusedMonth);
    final showCalendarName = calController.visibleCalendarIds.length > 1;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(
                monthName,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                ),
              ),
            ),
            const SizedBox(width: 7),
            Text(
              yearText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: palette.textMuted,
                letterSpacing: -0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        actions: [
          Stack(
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: 'Filter calendars',
                icon: Icon(
                  Icons.layers_outlined,
                  size: 20,
                  color: hasHiddenCalendars
                      ? palette.textPrimary
                      : palette.textSecondary,
                ),
                onPressed: () => _showCalendarFilterSheet(calController),
              ),
              if (hasHiddenCalendars)
                Positioned(
                  top: 11,
                  right: 11,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: palette.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: 'Sync calendar',
            icon: calController.isSyncing
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.textSecondary,
                    ),
                  )
                : const Icon(Icons.sync_rounded, size: 20),
            onPressed: calController.isSyncing ? null : calController.refresh,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: calController.needsPermission
          ? null
          : FloatingActionButton(
              tooltip: 'New event',
              backgroundColor: palette.accent,
              foregroundColor: palette.onAccent,
              elevation: 0,
              shape: shape.fabShape(radius: shape.buttonRadius.clamp(12, 18)),
              onPressed: () => _openEventSheet(calController),
              child: const Icon(Icons.add_rounded, size: 24),
            ),
      body: Column(
        children: [
          // Open-canvas minimalist month grid
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Column(
              children: [
                // Compact month controls row
                Row(
                  children: [
                    AnimatedOpacity(
                      duration: const Duration(milliseconds: 160),
                      opacity: isViewingToday ? 0.45 : 1.0,
                      child: Material(
                        color: isViewingToday
                            ? Colors.transparent
                            : palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(
                          shape.chipRadius.clamp(6, 16),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(
                            shape.chipRadius.clamp(6, 16),
                          ),
                          onTap: isViewingToday
                              ? null
                              : () => _jumpToToday(calController),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Text(
                              'Today',
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 12,
                                color: isViewingToday
                                    ? palette.textMuted
                                    : palette.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    _CompactIconButton(
                      tooltip: 'Previous month',
                      icon: Icons.chevron_left_rounded,
                      color: palette.textSecondary,
                      onPressed: () => _changeMonth(calController, -1),
                    ),
                    const SizedBox(width: 4),
                    _CompactIconButton(
                      tooltip: 'Next month',
                      icon: Icons.chevron_right_rounded,
                      color: palette.textSecondary,
                      onPressed: () => _changeMonth(calController, 1),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Aligned weekday headers (exact same 7 Expanded columns as grid)
                Row(
                  children: [
                    for (var i = 0; i < _weekdays.length; i++)
                      Expanded(
                        child: Text(
                          _weekdays[i],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: i >= 5
                                ? palette.textMuted.withValues(alpha: 0.7)
                                : palette.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 6),

                // Swipeable month grid with subtle slide/fade transition
                GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragEnd: (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity < -260) {
                      _changeMonth(calController, 1);
                    } else if (velocity > 260) {
                      _changeMonth(calController, -1);
                    }
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) {
                      final isIncoming = child.key ==
                          ValueKey('${focusedMonth.year}-${focusedMonth.month}');
                      final beginX = isIncoming
                          ? 0.05 * _monthSlideDirection
                          : -0.05 * _monthSlideDirection;
                      return FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: Offset(beginX, 0),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      );
                    },
                    child: _MonthGrid(
                      key: ValueKey(
                        '${focusedMonth.year}-${focusedMonth.month}',
                      ),
                      focusedMonth: focusedMonth,
                      selectedDate: selectedDate,
                      eventsForDay: calController.previewEventsForDay,
                      hasTaskDue: (day) =>
                          _hasTaskDueOn(tasksController.allTasks, day),
                      onSelectDate: calController.selectDate,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Quiet structural hairline separating calendar from agenda
          Divider(height: 1, thickness: 1, color: palette.hairline),

          if (calController.needsPermission)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: shape.cardDecoration(palette),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Connect Google Calendar',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Grant calendar access to view, create, and sync events with your Google account.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: calController.isLoading
                          ? null
                          : calController.grantCalendarAccess,
                      child: const Text('Grant Calendar access'),
                    ),
                  ],
                ),
              ),
            )
          else if (calController.errorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.dangerSurface,
                  borderRadius: BorderRadius.circular(shape.inputRadius),
                  border: Border.all(
                    color: palette.danger.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        calController.errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.danger,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: calController.clearError,
                      style: TextButton.styleFrom(
                        foregroundColor: palette.danger,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: const Text('Dismiss'),
                    ),
                  ],
                ),
              ),
            ),

          // Day Agenda
          Expanded(
            child: RefreshIndicator(
              color: palette.accent,
              backgroundColor: palette.surface,
              onRefresh: calController.refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  // Selected date header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Row(
                      children: [
                        Text(
                          DateFormat('EEEE, d MMM')
                              .format(selectedDate)
                              .toUpperCase(),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                        if (isTodaySelected) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: palette.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'TODAY',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 9.5,
                                color: palette.accent,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (dayEvents.isNotEmpty || dayTasks.isNotEmpty)
                          Text(
                            _agendaCountLabel(dayEvents.length, dayTasks.length),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  if (dayEvents.isEmpty && dayTasks.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 36,
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 24,
                            color: palette.textMuted.withValues(alpha: 0.7),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Nothing scheduled',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'No events or due tasks on this date.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          if (!calController.needsPermission) ...[
                            const SizedBox(height: 14),
                            TextButton.icon(
                              onPressed: () => _openEventSheet(calController),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text('Add event'),
                              style: TextButton.styleFrom(
                                foregroundColor: palette.accent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                  // All-day events strip
                  if (allDayEvents.isNotEmpty) ...[
                    Container(
                      decoration: shape.cardDecoration(palette),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < allDayEvents.length; i++) ...[
                            _AllDayEventRow(
                              event: allDayEvents[i],
                              onTap: () => _openEventSheet(
                                calController,
                                existing: allDayEvents[i],
                              ),
                            ),
                            if (i < allDayEvents.length - 1)
                              Divider(
                                height: 1,
                                indent: 14,
                                endIndent: 14,
                                color: palette.hairline,
                              ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Timed events grouped timeline card
                  if (timedEvents.isNotEmpty) ...[
                    Container(
                      decoration: shape.cardDecoration(palette),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < timedEvents.length; i++) ...[
                            _TimedEventRow(
                              event: timedEvents[i],
                              showCalendarName: showCalendarName,
                              onTap: () => _openEventSheet(
                                calController,
                                existing: timedEvents[i],
                              ),
                            ),
                            if (i < timedEvents.length - 1)
                              Divider(
                                height: 1,
                                indent: 74,
                                endIndent: 14,
                                color: palette.hairline,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  // Due tasks grouped card
                  if (dayTasks.isNotEmpty) ...[
                    SizedBox(height: dayEvents.isNotEmpty ? 20 : 0),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Row(
                        children: [
                          Text(
                            'TASKS DUE',
                            style: theme.textTheme.labelSmall,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${dayTasks.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: shape.cardDecoration(palette),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (var i = 0; i < dayTasks.length; i++) ...[
                            _DueTaskRow(
                              task: dayTasks[i],
                              completedOnDay:
                                  dayTasks[i].isCompletedOnDate(selectedDate),
                              showOverdueBadge: isTodaySelected &&
                                  !dayTasks[i].isCompletedOnDate(selectedDate) &&
                                  dayTasks[i].isOverdue,
                              onToggle: () => tasksController
                                  .toggleTaskCompletion(dayTasks[i]),
                              onLongPress: () => _handleDeleteCalendarTask(
                                tasksController,
                                dayTasks[i],
                                selectedDate,
                              ),
                            ),
                            if (i < dayTasks.length - 1)
                              Divider(
                                height: 1,
                                indent: 44,
                                endIndent: 14,
                                color: palette.hairline,
                              ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactIconButton extends StatelessWidget {
  const _CompactIconButton({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      padding: EdgeInsets.zero,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, size: 20, color: color),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    super.key,
    required this.focusedMonth,
    required this.selectedDate,
    required this.eventsForDay,
    required this.hasTaskDue,
    required this.onSelectDate,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final List<CalendarEventModel> Function(DateTime day) eventsForDay;
  final bool Function(DateTime day) hasTaskDue;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final leadingDays = firstOfMonth.weekday - 1; // Mon = 0 .. Sun = 6
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final totalCells = ((leadingDays + daysInMonth + 6) ~/ 7) * 7;

    final cells = <DateTime>[
      for (var i = 0; i < totalCells; i++)
        DateTime(focusedMonth.year, focusedMonth.month, 1 - leadingDays + i),
    ];

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      final week = cells.sublist(i, i + 7);
      rows.add(
        Row(
          children: [
            for (var wd = 0; wd < week.length; wd++)
              Expanded(
                child: _DayCell(
                  day: week[wd],
                  isWeekend: wd >= 5,
                  inCurrentMonth: week[wd].month == focusedMonth.month,
                  isToday: week[wd] == today,
                  isSelected: week[wd].year == selectedDate.year &&
                      week[wd].month == selectedDate.month &&
                      week[wd].day == selectedDate.day,
                  previewEvents: eventsForDay(week[wd]),
                  hasDueTask: hasTaskDue(week[wd]),
                  onTap: () => onSelectDate(week[wd]),
                  palette: palette,
                ),
              ),
          ],
        ),
      );
    }

    return Column(children: rows);
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isWeekend,
    required this.inCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.previewEvents,
    required this.hasDueTask,
    required this.onTap,
    required this.palette,
  });

  final DateTime day;
  final bool isWeekend;
  final bool inCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final List<CalendarEventModel> previewEvents;
  final bool hasDueTask;
  final VoidCallback onTap;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final bgColor = isSelected
        ? (isToday ? palette.accent : palette.textPrimary)
        : (isToday
            ? palette.accent.withValues(alpha: 0.12)
            : Colors.transparent);

    final textColor = isSelected
        ? (isToday ? palette.onAccent : palette.surface)
        : !inCurrentMonth
            ? palette.textMuted.withValues(alpha: 0.35)
            : isToday
                ? palette.accent
                : isWeekend
                    ? palette.textSecondary
                    : palette.textPrimary;

    final showTaskIndicator = hasDueTask && previewEvents.length < 3;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: SizedBox(
        height: 46,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: isSelected || isToday
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: textColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 3),
            SizedBox(
              height: 4,
              child: previewEvents.isEmpty && !showTaskIndicator
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final ev in previewEvents)
                          Container(
                            width: 3.5,
                            height: 3.5,
                            margin: const EdgeInsets.symmetric(horizontal: 1.2),
                            decoration: BoxDecoration(
                              color: inCurrentMonth
                                  ? ev.accentColor
                                  : ev.accentColor.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                          ),
                        if (showTaskIndicator)
                          Container(
                            width: 3.5,
                            height: 3.5,
                            margin: const EdgeInsets.symmetric(horizontal: 1.2),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: inCurrentMonth
                                    ? palette.textMuted
                                    : palette.textMuted.withValues(alpha: 0.35),
                                width: 1.0,
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllDayEventRow extends StatelessWidget {
  const _AllDayEventRow({
    required this.event,
    required this.onTap,
  });

  final CalendarEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: event.accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                event.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'ALL DAY',
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 9.5,
                color: palette.textMuted,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimedEventRow extends StatelessWidget {
  const _TimedEventRow({
    required this.event,
    required this.showCalendarName,
    required this.onTap,
  });

  final CalendarEventModel event;
  final bool showCalendarName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final fmt = DateFormat('HH:mm');
    final startStr = fmt.format(event.start);
    final endStr = fmt.format(event.end);

    final subtitleParts = <String>[
      if (event.location.isNotEmpty) event.location,
      if (showCalendarName && event.calendarSummary.isNotEmpty)
        event.calendarSummary,
    ];
    final subtitle = subtitleParts.join(' · ');

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Fixed-width time column
              SizedBox(
                width: 46,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      startStr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                        height: 1.2,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      endStr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: palette.textMuted,
                        height: 1.2,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // Subtle vertical accent stem
              Container(
                width: 2.5,
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: event.accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              // Event details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: palette.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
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
              if (event.isReadOnly) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.lock_outline_rounded,
                  size: 14,
                  color: palette.textMuted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DueTaskRow extends StatelessWidget {
  const _DueTaskRow({
    required this.task,
    required this.completedOnDay,
    required this.showOverdueBadge,
    required this.onToggle,
    this.onLongPress,
  });

  final TaskItemModel task;
  final bool completedOnDay;
  final bool showOverdueBadge;
  final VoidCallback onToggle;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return InkWell(
      onTap: onToggle,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            ThemedCheckmark(
              checked: completedOnDay,
              checkShape: shape.checkShape,
              ringColor: showOverdueBadge ? palette.danger : palette.textMuted,
              fillColor: palette.accent,
              size: 19,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: completedOnDay
                            ? palette.textMuted
                            : palette.textPrimary,
                        decoration:
                            completedOnDay ? TextDecoration.lineThrough : null,
                      ),
                    ),
                  ),
                  if (task.hasRepeat) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Icons.repeat_rounded,
                      size: 13,
                      color: palette.textMuted,
                    ),
                  ],
                  if (showOverdueBadge) ...[
                    const SizedBox(width: 6),
                    Text(
                      'Overdue',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        color: palette.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (completedOnDay && task.isRecurringCompletedToday() && task.due != null) ...[
              const SizedBox(width: 10),
              Text(
                'Next: ${DateFormat('d MMM').format(task.due!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  color: palette.textMuted,
                ),
              ),
            ] else if (task.dueTime != null) ...[
              const SizedBox(width: 10),
              Text(
                task.dueTime!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: showOverdueBadge ? palette.danger : palette.textMuted,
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
