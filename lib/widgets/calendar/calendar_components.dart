import 'dart:ui' show lerpDouble;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/calendar_event_model.dart';
import '../../models/task_item_model.dart';
import '../../services/haptic_service.dart';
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
    this.collapseProgress = 0.0,
  });

  static const double rowHeight = 46.0;

  final DateTime focusedMonth;
  final DateTime selectedDate;
  final List<CalendarEventModel> Function(DateTime day) eventsForDay;
  final bool Function(DateTime day) hasTaskDue;
  final ValueChanged<DateTime> onSelectDate;

  /// 0.0 = fully expanded month grid, 1.0 = collapsed single week row
  /// containing the active day (selectedDate, today, or first week).
  final double collapseProgress;

  static int rowCountForMonth(DateTime month) {
    final firstOfMonth = DateTime(month.year, month.month, 1);
    final leadingDays = firstOfMonth.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    return (leadingDays + daysInMonth + 6) ~/ 7;
  }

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

    final rowCount = totalCells ~/ 7;
    final anchorRowIndex = (selectedDate.year == focusedMonth.year &&
            selectedDate.month == focusedMonth.month)
        ? ((leadingDays + selectedDate.day - 1) ~/ 7).clamp(0, rowCount - 1)
        : (today.year == focusedMonth.year &&
                today.month == focusedMonth.month)
            ? ((leadingDays + today.day - 1) ~/ 7).clamp(0, rowCount - 1)
            : 0;

    final t = collapseProgress.clamp(0.0, 1.0);
    final otherRowOpacity = (1.0 - t * 1.4).clamp(0.0, 1.0);

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      final rowIndex = i ~/ 7;
      final week = cells.sublist(i, i + 7);
      final row = Row(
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
      );

      if (t > 0.0 && rowIndex != anchorRowIndex) {
        rows.add(
          IgnorePointer(
            ignoring: t > 0.25,
            child: Opacity(
              opacity: otherRowOpacity,
              child: row,
            ),
          ),
        );
      } else {
        rows.add(row);
      }
    }

    if (t <= 0.0) {
      return Column(mainAxisSize: MainAxisSize.min, children: rows);
    }

    final expandedHeight = rowCount * rowHeight;
    final visibleHeight = lerpDouble(expandedHeight, rowHeight, t)!;
    final offsetY = -t * anchorRowIndex * rowHeight;

    return SizedBox(
      height: visibleHeight,
      child: ClipRect(
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              top: offsetY,
              left: 0,
              right: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: rows,
              ),
            ),
          ],
        ),
      ),
    );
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
                  LucideIcons.lock,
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
    this.onEdit,
    this.onDelete,
    this.confirmDelete,
  });

  final TaskItemModel task;
  final bool completedOnDay;
  final bool showOverdueBadge;
  final VoidCallback onToggle;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final Future<bool> Function()? confirmDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final rowContent = Material(
      color: palette.surface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 46),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Split tap target: comfortable hit area for checkbox toggle.
              InkWell(
                onTap: () {
                  completedOnDay
                      ? HapticService.selection()
                      : HapticService.completion();
                  onToggle();
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 11, 11, 11),
                  child: Center(
                    child: ThemedCheckmark(
                      checked: completedOnDay,
                      checkShape: shape.checkShape,
                      ringColor:
                          showOverdueBadge ? palette.danger : palette.textMuted,
                      fillColor: palette.accent,
                      size: 19,
                    ),
                  ),
                ),
              ),
              // Remaining area opens the task editor when provided.
              Expanded(
                child: InkWell(
                  onTap: onEdit ?? onToggle,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 11, 14, 11),
                    child: Row(
                      children: [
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
                                    decoration: completedOnDay
                                        ? TextDecoration.lineThrough
                                        : null,
                                  ),
                                ),
                              ),
                              if (task.hasRepeat) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  LucideIcons.repeat,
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
                              color: showOverdueBadge
                                  ? palette.danger
                                  : palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (onDelete == null) return rowContent;

    return Dismissible(
      key: ValueKey('calendar_task_${task.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: palette.success.withValues(alpha: 0.14),
        child: Icon(
          completedOnDay
              ? LucideIcons.rotateCcw
              : LucideIcons.circleCheck,
          size: 20,
          color: palette.success,
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        color: palette.dangerSurface,
        child: Icon(
          LucideIcons.trash2,
          size: 20,
          color: palette.danger,
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          completedOnDay
              ? HapticService.selection()
              : HapticService.completion();
          onToggle();
          return false;
        }
        if (confirmDelete != null) {
          return confirmDelete!();
        }
        return true;
      },
      onDismissed: (_) => onDelete!(),
      child: rowContent,
    );
  }
}

class CalendarLayerFilterSheet extends StatelessWidget {
  const CalendarLayerFilterSheet({
    super.key,
    required this.calendars,
    required this.visibleCalendarIds,
    required this.onToggleCalendar,
    required this.onSetAllVisible,
    this.showEvents,
    this.onToggleEvents,
    this.showTasks,
    this.onToggleTasks,
    this.showHabits,
    this.onToggleHabits,
    this.showJournals,
    this.onToggleJournals,
  });

  final List<CalendarInfoModel> calendars;
  final Set<String> visibleCalendarIds;
  final ValueChanged<String> onToggleCalendar;
  final ValueChanged<bool> onSetAllVisible;
  final bool? showEvents;
  final VoidCallback? onToggleEvents;
  final bool? showTasks;
  final VoidCallback? onToggleTasks;
  final bool? showHabits;
  final VoidCallback? onToggleHabits;
  final bool? showJournals;
  final VoidCallback? onToggleJournals;

  bool get _hasAgendaLayers =>
      onToggleEvents != null ||
      onToggleTasks != null ||
      onToggleHabits != null ||
      onToggleJournals != null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final total = calendars.length;
    final visibleCount =
        calendars.where((c) => visibleCalendarIds.contains(c.id)).length;
    final allVisible = total > 0 && visibleCount == total;
    final noneVisible = total > 0 && visibleCount == 0;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.82;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 12),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.calendarTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                if (_hasAgendaLayers) ...[
                  const SizedBox(height: 12),
                  Text(
                    'LAYER AGENDA',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: palette.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (onToggleEvents != null)
                        _AgendaLayerToggleChip(
                          icon: LucideIcons.calendar,
                          label: l10n.dashboardFilterEvents,
                          selected: showEvents ?? true,
                          onTap: onToggleEvents!,
                        ),
                      if (onToggleTasks != null)
                        _AgendaLayerToggleChip(
                          icon: LucideIcons.circleCheck,
                          label: 'To-do',
                          selected: showTasks ?? true,
                          onTap: onToggleTasks!,
                        ),
                      if (onToggleHabits != null)
                        _AgendaLayerToggleChip(
                          icon: LucideIcons.repeat,
                          label: 'Habit',
                          selected: showHabits ?? true,
                          onTap: onToggleHabits!,
                        ),
                      if (onToggleJournals != null)
                        _AgendaLayerToggleChip(
                          icon: LucideIcons.bookOpen,
                          label: l10n.dashboardFilterJournal,
                          selected: showJournals ?? true,
                          onTap: onToggleJournals!,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                if (total > 0) ...[
                  if (_hasAgendaLayers) ...[
                    Text(
                      l10n.calendarEventCalendarSection,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: palette.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    l10n.calendarLayersVisibleCount(visibleCount, total),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _LayerBulkActionButton(
                          icon: LucideIcons.checkCheck,
                          label: l10n.calendarLayersSelectAll,
                          enabled: !allVisible,
                          accent: true,
                          onTap: () => onSetAllVisible(true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _LayerBulkActionButton(
                          icon: LucideIcons.listX,
                          label: l10n.calendarLayersClearAll,
                          enabled: !noneVisible,
                          accent: false,
                          onTap: () => onSetAllVisible(false),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: palette.hairline),
          if (calendars.isEmpty)
            Padding(
              padding: EdgeInsets.fromLTRB(20, 28, 20, bottomPadding + 32),
              child: Text(
                l10n.calendarNoSynced,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
            )
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.fromLTRB(12, 8, 12, bottomPadding + 24),
                itemCount: calendars.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  indent: 48,
                  endIndent: 12,
                  color: palette.hairline.withValues(alpha: 0.7),
                ),
                itemBuilder: (context, index) {
                  final info = calendars[index];
                  final isVisible = visibleCalendarIds.contains(info.id);
                  return _CalendarLayerRow(
                    calendar: info,
                    isVisible: isVisible,
                    onTap: () => onToggleCalendar(info.id),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _AgendaLayerToggleChip extends StatelessWidget {
  const _AgendaLayerToggleChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.chipRadius.clamp(8.0, 999.0);

    return Material(
      color: selected
          ? palette.accent.withValues(alpha: palette.isDark ? 0.2 : 0.12)
          : palette.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: selected
              ? palette.accent.withValues(alpha: 0.45)
              : palette.hairline,
          width: 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14.5,
                color: selected ? palette.accent : palette.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? palette.accent : palette.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LayerBulkActionButton extends StatelessWidget {
  const _LayerBulkActionButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool enabled;
  final bool accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.chipRadius.clamp(8.0, 14.0);

    final bgColor = !enabled
        ? palette.surfaceSubtle.withValues(alpha: 0.55)
        : accent
            ? palette.accent.withValues(alpha: 0.12)
            : palette.surfaceSubtle;
    final fgColor = !enabled
        ? palette.textMuted.withValues(alpha: 0.5)
        : accent
            ? palette.accent
            : palette.textSecondary;

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: enabled ? onTap : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: fgColor),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: fgColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarLayerRow extends StatelessWidget {
  const _CalendarLayerRow({
    required this.calendar,
    required this.isVisible,
    required this.onTap,
  });

  final CalendarInfoModel calendar;
  final bool isVisible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.inputRadius.clamp(8.0, 14.0);
    final checkColor = calendar.color;
    final checkIconColor =
        ThemeData.estimateBrightnessForColor(checkColor) == Brightness.dark
            ? Colors.white
            : Colors.black87;

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 50),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOutCubic,
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: isVisible ? checkColor : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isVisible
                          ? checkColor
                          : checkColor.withValues(alpha: 0.75),
                      width: 2,
                    ),
                  ),
                  child: isVisible
                      ? Icon(
                          LucideIcons.check,
                          size: 15,
                          color: checkIconColor,
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    calendar.summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      height: 1.3,
                      fontWeight:
                          isVisible ? FontWeight.w500 : FontWeight.w400,
                      color: isVisible
                          ? palette.textPrimary
                          : palette.textMuted,
                    ),
                  ),
                ),
                if (!calendar.isWritable) ...[
                  const SizedBox(width: 8),
                  Icon(
                    LucideIcons.lock,
                    size: 15,
                    color: palette.textMuted.withValues(
                      alpha: isVisible ? 0.8 : 0.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
