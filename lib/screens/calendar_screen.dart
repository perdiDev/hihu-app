import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/calendar/calendar_components.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/recurring_delete_dialog.dart';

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
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.calendarNoWritable),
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
                  Text(
                    AppLocalizations.of(ctx).calendarTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (cal.calendars.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        AppLocalizations.of(ctx).calendarNoSynced,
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

  String _agendaCountLabel(
    AppLocalizations l10n,
    int eventsCount,
    int tasksCount,
  ) {
    final parts = <String>[];
    if (eventsCount > 0) {
      parts.add(
        eventsCount == 1
            ? l10n.calendarEventSingular(eventsCount)
            : l10n.calendarEventPlural(eventsCount),
      );
    }
    if (tasksCount > 0) {
      parts.add(
        tasksCount == 1
            ? l10n.calendarTaskSingular(tasksCount)
            : l10n.calendarTaskPlural(tasksCount),
      );
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                tooltip: l10n.calendarFilterTooltip,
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
            tooltip: l10n.calendarSyncTooltip,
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
              tooltip: l10n.calendarNewEventTooltip,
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
                              l10n.calendarToday,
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
                    CalendarCompactIconButton(
                      tooltip: l10n.calendarPrevMonthTooltip,
                      icon: Icons.chevron_left_rounded,
                      color: palette.textSecondary,
                      onPressed: () => _changeMonth(calController, -1),
                    ),
                    const SizedBox(width: 4),
                    CalendarCompactIconButton(
                      tooltip: l10n.calendarNextMonthTooltip,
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
                    child: CalendarMonthGrid(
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
                      l10n.calendarConnectTitle,
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.calendarConnectSubtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: calController.isLoading
                          ? null
                          : calController.grantCalendarAccess,
                      child: Text(l10n.calendarGrantAccess),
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
                      child: Text(l10n.commonDismiss),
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
                              l10n.calendarTodayBadge,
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
                            _agendaCountLabel(
                              l10n,
                              dayEvents.length,
                              dayTasks.length,
                            ),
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
                            l10n.calendarEmptyTitle,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.calendarEmptySubtitle,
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
                              label: Text(l10n.calendarAddEvent),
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
                            CalendarAllDayEventRow(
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
                            CalendarTimedEventRow(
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
                            l10n.calendarTasksDueSection,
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
                            CalendarDueTaskRow(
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
