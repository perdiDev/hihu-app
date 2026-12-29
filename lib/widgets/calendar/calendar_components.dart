import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../models/calendar_event_model.dart';
import '../../models/task_item_model.dart';
import '../../theme/app_theme.dart';
import '../themed_checkmark.dart';

class CalendarCompactIconButton extends StatelessWidget {
  const CalendarCompactIconButton({
    super.key,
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

class CalendarMonthGrid extends StatelessWidget {
  const CalendarMonthGrid({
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
                child: _CalendarDayCell(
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

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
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

class CalendarAllDayEventRow extends StatelessWidget {
  const CalendarAllDayEventRow({
    super.key,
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

class CalendarTimedEventRow extends StatelessWidget {
  const CalendarTimedEventRow({
    super.key,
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
              Container(
                width: 2.5,
                margin: const EdgeInsets.symmetric(vertical: 2),
                decoration: BoxDecoration(
                  color: event.accentColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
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

class CalendarDueTaskRow extends StatelessWidget {
  const CalendarDueTaskRow({
    super.key,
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
            if (completedOnDay &&
                task.isRecurringCompletedToday() &&
                task.due != null) ...[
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
