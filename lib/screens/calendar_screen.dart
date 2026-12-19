import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/calendar_event_sheet.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  List<TaskItemModel> _tasksDueOn(
    List<TaskItemModel> allTasks,
    DateTime day,
  ) {
    return allTasks.where((t) {
      final due = t.due;
      if (due == null) return false;
      return due.year == day.year &&
          due.month == day.month &&
          due.day == day.day;
    }).toList();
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final calController = context.watch<CalendarController>();
    final tasksController = context.watch<TasksController>();

    final selectedDate = calController.selectedDate;
    final dayEvents = calController.eventsForDay(selectedDate);
    final dayTasks = _tasksDueOn(tasksController.allTasks, selectedDate);
    final monthTitle = DateFormat('MMMM yyyy').format(calController.focusedMonth);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                monthTitle,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: calController.jumpToToday,
            style: TextButton.styleFrom(
              foregroundColor: palette.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              minimumSize: const Size(44, 36),
            ),
            child: const Text('Today'),
          ),
          IconButton(
            tooltip: 'Filter calendars',
            icon: const Icon(Icons.layers_outlined, size: 20),
            onPressed: () => _showCalendarFilterSheet(calController),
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
          const SizedBox(width: 4),
        ],
      ),
      floatingActionButton: calController.needsPermission
          ? null
          : FloatingActionButton(
              tooltip: 'New event',
              backgroundColor: palette.accent,
              foregroundColor: palette.onAccent,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onPressed: () => _openEventSheet(calController),
              child: const Icon(Icons.add_rounded, size: 24),
            ),
      body: Column(
        children: [
          // Month switcher & grid
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 10),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Previous month',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                        onPressed: () => calController.changeMonth(-1),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            for (final wd in _weekdays)
                              SizedBox(
                                width: 28,
                                child: Text(
                                  wd,
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    fontSize: 10.5,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Next month',
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: palette.textSecondary,
                        ),
                        onPressed: () => calController.changeMonth(1),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  _MonthGrid(
                    focusedMonth: calController.focusedMonth,
                    selectedDate: selectedDate,
                    eventsForDay: calController.previewEventsForDay,
                    onSelectDate: calController.selectDate,
                  ),
                ],
              ),
            ),
          ),

          if (calController.needsPermission)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.hairline),
                ),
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
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: palette.dangerSurface,
                  borderRadius: BorderRadius.circular(12),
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
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
                    child: Row(
                      children: [
                        Text(
                          DateFormat('EEEE, d MMM').format(selectedDate).toUpperCase(),
                          style: theme.textTheme.labelSmall,
                        ),
                        const SizedBox(width: 8),
                        if (dayEvents.isNotEmpty || dayTasks.isNotEmpty)
                          Text(
                            '${dayEvents.length + dayTasks.length}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (dayEvents.isEmpty && dayTasks.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 28,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 22,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Clear schedule',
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
                        ],
                      ),
                    ),
                  for (final event in dayEvents) ...[
                    _EventRowCard(
                      event: event,
                      onTap: () =>
                          _openEventSheet(calController, existing: event),
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (dayTasks.isNotEmpty) ...[
                    if (dayEvents.isNotEmpty) const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
                      child: Text('TASKS DUE', style: theme.textTheme.labelSmall),
                    ),
                    for (final task in dayTasks) ...[
                      _DueTaskRow(
                        task: task,
                        onToggle: () =>
                            tasksController.toggleTaskCompletion(task),
                      ),
                      const SizedBox(height: 8),
                    ],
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

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.focusedMonth,
    required this.selectedDate,
    required this.eventsForDay,
    required this.onSelectDate,
  });

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final List<CalendarEventModel> Function(DateTime day) eventsForDay;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final leadingDays = firstOfMonth.weekday - 1; // Mon = 0 .. Sun = 6
    final daysInMonth = DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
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
            for (final day in week)
              Expanded(
                child: _DayCell(
                  day: day,
                  inCurrentMonth: day.month == focusedMonth.month,
                  isToday: day == today,
                  isSelected: day.year == selectedDate.year &&
                      day.month == selectedDate.month &&
                      day.day == selectedDate.day,
                  previewEvents: eventsForDay(day),
                  onTap: () => onSelectDate(day),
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
    required this.inCurrentMonth,
    required this.isToday,
    required this.isSelected,
    required this.previewEvents,
    required this.onTap,
    required this.palette,
  });

  final DateTime day;
  final bool inCurrentMonth;
  final bool isToday;
  final bool isSelected;
  final List<CalendarEventModel> previewEvents;
  final VoidCallback onTap;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final textColor = isSelected
        ? palette.surface
        : !inCurrentMonth
            ? palette.textMuted.withValues(alpha: 0.45)
            : isToday
                ? palette.accent
                : palette.textPrimary;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: SizedBox(
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? palette.textPrimary : Colors.transparent,
                shape: BoxShape.circle,
                border: isToday && !isSelected
                    ? Border.all(color: palette.accent, width: 1.2)
                    : null,
              ),
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      isSelected || isToday ? FontWeight.w600 : FontWeight.w500,
                  color: textColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 5,
              child: previewEvents.isEmpty
                  ? null
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final ev in previewEvents)
                          Container(
                            width: 4,
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? palette.accent
                                  : ev.accentColor,
                              shape: BoxShape.circle,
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

class _EventRowCard extends StatelessWidget {
  const _EventRowCard({
    required this.event,
    required this.onTap,
  });

  final CalendarEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: event.accentColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      event.location.isNotEmpty
                          ? '${event.timeLabel} · ${event.location}'
                          : event.timeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: palette.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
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
    required this.onToggle,
  });

  final TaskItemModel task;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Material(
      color: palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onToggle,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline),
          ),
          child: Row(
            children: [
              Icon(
                task.isCompleted
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 20,
                color: task.isCompleted ? palette.accent : palette.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: task.isCompleted
                            ? palette.textMuted
                            : palette.textPrimary,
                        decoration: task.isCompleted
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (task.dueTime != null)
                      Text(
                        task.dueTime!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: palette.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
