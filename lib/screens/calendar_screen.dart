import 'package:material_ui/material_ui.dart';
import '../utils/date_format_cache.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/misa_mascot.dart';
import '../utils/week_utils.dart';
import '../widgets/app_feedback.dart';
import '../widgets/calendar/calendar_components.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/journal/journal_entry_card.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
import '../widgets/recurring_delete_dialog.dart';
import '../widgets/task_editor_sheet.dart';
import 'habit_detail_screen.dart';
import 'journal_editor_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  int _monthSlideDirection = 1;
  bool _isWeekView = false;
  bool _isTimelineView = false;
  bool _showHabitsLayer = true;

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
    final l10n = AppLocalizations.of(context);
    if (existing == null && calController.needsPermission) {
      AppFeedback.showInfo(context, l10n.calendarPermissionNeededForEvent);
      await calController.grantCalendarAccess();
      return;
    }
    final writable = calController.writableCalendars;
    final available = existing != null && existing.isReadOnly
        ? calController.calendars
        : writable;
    if (available.isEmpty) {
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
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => Consumer<CalendarController>(
        builder: (_, cal, __) => CalendarLayerFilterSheet(
          calendars: cal.calendars,
          visibleCalendarIds: cal.visibleCalendarIds,
          onToggleCalendar: cal.toggleCalendarVisibility,
          onSetAllVisible: cal.setAllCalendarsVisible,
        ),
      ),
    );
  }

  Future<void> _openTaskEditor(
    TasksController tasksController,
    TaskItemModel task,
    DateTime selectedDate,
  ) async {
    final result = await TaskEditorSheet.show(
      context,
      taskLists: tasksController.taskLists,
      initialListId: task.taskListId,
      existingTask: task,
      deleteAnchorDate: selectedDate,
    );
    if (result == null || !mounted) return;

    await TaskEditorSheet.applyExistingResult(
      context,
      tasksController,
      existing: task,
      result: result,
    );
  }

  Future<bool> _confirmOrHandleCalendarTaskDelete(
    TasksController tasksController,
    TaskItemModel task,
    DateTime selectedDate,
  ) async {
    if (!task.hasRepeat) return true;
    final scope = await showRecurringDeleteDialog(
      context,
      taskTitle: task.title,
      anchorDate: selectedDate,
    );
    if (scope == null || !mounted) return false;
    switch (scope) {
      case RecurringDeleteScope.thisOnly:
        await tasksController.deleteRecurringTask(
          task,
          anchorDate: selectedDate,
          mode: 'thisOnly',
        );
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.homeSkippedDate(
                  DateFormatCache.format(
                    'EEE, d MMM',
                    selectedDate,
                    Localizations.localeOf(context).toLanguageTag(),
                  ),
                ),
              ),
            ),
          );
        }
        return false;
      case RecurringDeleteScope.thisAndFollowing:
        await tasksController.deleteRecurringTask(
          task,
          anchorDate: selectedDate,
          mode: 'thisAndFollowing',
        );
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.homeStoppedRepeating)),
          );
        }
        return false;
      case RecurringDeleteScope.allIncludingPrevious:
        return true;
    }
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
    final habitsController = context.watch<HabitsController>();
    final journalsController = context.watch<JournalsController>();

    final today = _today();
    final selectedDate = calController.selectedDate;
    final dayHabits = _showHabitsLayer
        ? habitsController.habitsForDate(selectedDate)
        : const [];
    final dayJournals = journalsController.entriesForDate(selectedDate);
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

    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final monthName = DateFormatCache.format('MMMM', focusedMonth, localeTag);
    final yearText = DateFormatCache.format('yyyy', focusedMonth, localeTag);
    final weekDays = centeredWeekDays(selectedDate, today);
    final headerDates = _isWeekView
        ? weekDays
        : List<DateTime>.generate(7, (i) => DateTime(2024, 1, 1 + i));
    final weekdayLabels = headerDates
        .map(
          (d) => DateFormatCache.format('E', d, localeTag)
              .characters
              .first
              .toUpperCase(),
        )
        .toList(growable: false);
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
                  LucideIcons.layers,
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
                : const Icon(LucideIcons.refreshCw, size: 20),
            onPressed: calController.isSyncing ? null : calController.refresh,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'calendar_fab',
        tooltip: calController.needsPermission
            ? l10n.calendarGrantAccess
            : l10n.calendarNewEventTooltip,
        onPressed: () => _openEventSheet(calController),
        child: const Icon(LucideIcons.plus, size: 24),
      ),
      body: Column(
        children: [
          // Open-canvas minimalist month grid
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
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
                    const SizedBox(width: 6),
                    Material(
                      color: palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(
                        shape.chipRadius.clamp(6, 16),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          shape.chipRadius.clamp(6, 16),
                        ),
                        onTap: () => setState(() => _isWeekView = !_isWeekView),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _isWeekView
                                    ? LucideIcons.calendarDays
                                    : LucideIcons.columns3,
                                size: 14,
                                color: palette.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _isWeekView
                                    ? l10n.calendarViewMonth
                                    : l10n.calendarViewWeek,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontSize: 12,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Spacer(),
                    CalendarCompactIconButton(
                      tooltip: l10n.calendarPrevMonthTooltip,
                      icon: LucideIcons.chevronLeft,
                      color: palette.textSecondary,
                      onPressed: () => _isWeekView
                          ? calController.selectDate(
                              selectedDate.subtract(const Duration(days: 7)),
                            )
                          : _changeMonth(calController, -1),
                    ),
                    const SizedBox(width: 4),
                    CalendarCompactIconButton(
                      tooltip: l10n.calendarNextMonthTooltip,
                      icon: LucideIcons.chevronRight,
                      color: palette.textSecondary,
                      onPressed: () => _isWeekView
                          ? calController.selectDate(
                              selectedDate.add(const Duration(days: 7)),
                            )
                          : _changeMonth(calController, 1),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Aligned weekday headers (exact same 7 Expanded columns as grid)
                Row(
                  children: [
                    for (var i = 0; i < weekdayLabels.length; i++)
                      Expanded(
                        child: Text(
                          weekdayLabels[i],
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.4,
                            color: headerDates[i].weekday >= DateTime.saturday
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
                    child: _isWeekView
                        ? _CalendarWeekRow(
                            key: ValueKey(
                              'week_${weekDays.first.year}-${weekDays.first.month}-${weekDays.first.day}',
                            ),
                            days: weekDays,
                            selectedDate: selectedDate,
                            today: today,
                            eventsForDay: calController.previewEventsForDay,
                            hasTaskDue: (day) =>
                                _hasTaskDueOn(tasksController.allTasks, day),
                            onSelectDate: calController.selectDate,
                          )
                        : CalendarMonthGrid(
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  MediaQuery.paddingOf(context).bottom + 96,
                ),
                children: [
                  // Selected date header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                    child: Row(
                      children: [
                        Text(
                          DateFormatCache.format(
                            'EEEE, d MMM',
                            selectedDate,
                            localeTag,
                          ).toUpperCase(),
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
                        if (dayEvents.isNotEmpty || dayTasks.isNotEmpty) ...[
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
                          if (timedEvents.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            CalendarCompactIconButton(
                              tooltip: _isTimelineView
                                  ? l10n.calendarAgendaList
                                  : l10n.calendarAgendaTimeline,
                              icon: _isTimelineView
                                  ? LucideIcons.rows3
                                  : LucideIcons.clock,
                              color: _isTimelineView
                                  ? palette.accent
                                  : palette.textSecondary,
                              onPressed: () => setState(
                                () => _isTimelineView = !_isTimelineView,
                              ),
                            ),
                          ],
                        ],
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
                          MisaMascot(
                            size: 120,
                            pose: MisaPose.lyingBack,
                            expression: DateTime.now().hour >= 21 ||
                                    DateTime.now().hour < 5
                                ? MisaExpression.sleepy
                                : MisaExpression.happy,
                            animation: MisaAnimation.breathe,
                          ),
                          const SizedBox(height: 8),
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
                              icon: const Icon(LucideIcons.plus, size: 17),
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

                  // Timed events grouped card or hourly timeline
                  if (timedEvents.isNotEmpty) ...[
                    if (_isTimelineView)
                      _CalendarHourlyTimeline(
                        events: timedEvents,
                        onTapEvent: (ev) =>
                            _openEventSheet(calController, existing: ev),
                      )
                    else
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
                              onEdit: () => _openTaskEditor(
                                tasksController,
                                dayTasks[i],
                                selectedDate,
                              ),
                              confirmDelete: dayTasks[i].hasRepeat
                                  ? () => _confirmOrHandleCalendarTaskDelete(
                                        tasksController,
                                        dayTasks[i],
                                        selectedDate,
                                      )
                                  : null,
                              onDelete: () =>
                                  tasksController.deleteTask(dayTasks[i]),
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
                  if (habitsController.activeHabits.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.repeat,
                            size: 14,
                            color: palette.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.calendarHabitsLayerTitle,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: () => setState(
                              () => _showHabitsLayer = !_showHabitsLayer,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              child: Text(
                                _showHabitsLayer
                                    ? l10n.calendarHabitsHide
                                    : l10n.calendarHabitsShow,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_showHabitsLayer && dayHabits.isNotEmpty)
                      Container(
                        decoration: shape.cardDecoration(palette),
                        clipBehavior: Clip.antiAlias,
                        child: Material(
                          type: MaterialType.transparency,
                          child: Column(
                            children: [
                            for (var i = 0; i < dayHabits.length; i++) ...[
                              if (i > 0)
                                Divider(
                                  height: 1,
                                  indent: 44,
                                  endIndent: 14,
                                  color: palette.hairline,
                                ),
                              Builder(
                                builder: (_) {
                                  final h = dayHabits[i];
                                  final done = habitsController.isCompletedOn(
                                    h.id,
                                    selectedDate,
                                  );
                                  final c = h.color;
                                  return ListTile(
                                    dense: true,
                                    onTap: () => HabitDetailScreen.open(
                                      context,
                                      habitId: h.id,
                                      initialDate: selectedDate,
                                    ),
                                    leading: InkWell(
                                      borderRadius: BorderRadius.circular(999),
                                      onTap: () => habitsController
                                          .toggleOrIncrementHabit(
                                        h.id,
                                        selectedDate,
                                      ),
                                      child: Container(
                                        width: 24,
                                        height: 24,
                                        decoration: BoxDecoration(
                                          color: done
                                              ? c
                                              : palette.surfaceSubtle,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: done ? c : palette.hairline,
                                            width: 1.5,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: done
                                            ? const Icon(
                                                LucideIcons.check,
                                                size: 14,
                                                color: Colors.white,
                                              )
                                            : null,
                                      ),
                                    ),
                                    title: Text(
                                      h.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.w500,
                                        color: done
                                            ? palette.textMuted
                                            : palette.textPrimary,
                                        decoration: done
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                    ),
                                    trailing: Icon(
                                      h.icon,
                                      size: 16,
                                      color: c,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ],
                        ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(left: 2, bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            'Journal',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textMuted,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            onPressed: () async {
                              final tpl = await JournalTemplatePickerSheet.show(
                                context,
                              );
                              if (tpl == null || !context.mounted) return;
                              await JournalEditorScreen.open(
                                context,
                                template: tpl,
                                initialDate: selectedDate,
                              );
                            },
                            icon: const Icon(LucideIcons.plus, size: 15),
                            label: const Text(
                              'Tulis Journal',
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (dayJournals.isNotEmpty) ...[
                      for (final entry in dayJournals) ...[
                        JournalEntryCard(
                          entry: entry,
                          onTap: () => JournalEditorScreen.open(
                            context,
                            existingEntry: entry,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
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

class _CalendarWeekRow extends StatelessWidget {
  const _CalendarWeekRow({
    super.key,
    required this.days,
    required this.selectedDate,
    required this.today,
    required this.eventsForDay,
    required this.hasTaskDue,
    required this.onSelectDate,
  });

  final List<DateTime> days;
  final DateTime selectedDate;
  final DateTime today;
  final List<CalendarEventModel> Function(DateTime day) eventsForDay;
  final bool Function(DateTime day) hasTaskDue;
  final ValueChanged<DateTime> onSelectDate;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        for (var i = 0; i < days.length; i++)
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onSelectDate(days[i]),
              child: Builder(
                builder: (_) {
                  final d = days[i];
                  final isToday = d.year == today.year &&
                      d.month == today.month &&
                      d.day == today.day;
                  final isSelected = d.year == selectedDate.year &&
                      d.month == selectedDate.month &&
                      d.day == selectedDate.day;
                  final preview = eventsForDay(d);
                  final hasTask = hasTaskDue(d);
                  final bgColor = isSelected
                      ? (isToday ? palette.accent : palette.textPrimary)
                      : isToday
                          ? palette.accent.withValues(alpha: 0.12)
                          : Colors.transparent;
                  final textColor = isSelected
                      ? (isToday ? palette.onAccent : palette.surface)
                      : isToday
                          ? palette.accent
                          : d.weekday >= DateTime.saturday
                              ? palette.textSecondary
                              : palette.textPrimary;

                  return SizedBox(
                    height: 52,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: bgColor,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${d.day}',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: textColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        SizedBox(
                          height: 4,
                          child: preview.isEmpty && !hasTask
                              ? null
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (final ev in preview)
                                      Container(
                                        width: 3.5,
                                        height: 3.5,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 1.2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: ev.accentColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                    if (hasTask && preview.length < 3)
                                      Container(
                                        width: 3.5,
                                        height: 3.5,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 1.2,
                                        ),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: palette.textMuted,
                                            width: 1.0,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _CalendarHourlyTimeline extends StatelessWidget {
  const _CalendarHourlyTimeline({
    required this.events,
    required this.onTapEvent,
  });

  final List<CalendarEventModel> events;
  final ValueChanged<CalendarEventModel> onTapEvent;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    var startHour = 8;
    var endHour = 20;
    for (final e in events) {
      if (e.start.hour < startHour) startHour = e.start.hour;
      final endH = e.end.minute > 0 ? e.end.hour + 1 : e.end.hour;
      if (endH > endHour) endHour = endH.clamp(0, 23);
    }

    final fmt = DateFormatCache.get('HH:mm');

    return Container(
      decoration: shape.cardDecoration(palette),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          for (var hour = startHour; hour <= endHour; hour++) ...[
            Builder(
              builder: (_) {
                final hourEvents = events
                    .where((e) => e.start.hour == hour)
                    .toList(growable: false);
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(
                          '${hour.toString().padLeft(2, '0')}:00',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: palette.textMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              height: 1,
                              margin: const EdgeInsets.only(top: 7, bottom: 4),
                              color: palette.hairline.withValues(alpha: 0.65),
                            ),
                            for (final ev in hourEvents)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () => onTapEvent(ev),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 7,
                                    ),
                                    decoration: BoxDecoration(
                                      color: ev.accentColor.withValues(
                                        alpha: palette.isDark ? 0.24 : 0.14,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border(
                                        left: BorderSide(
                                          color: ev.accentColor,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            ev.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: palette.textPrimary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${fmt.format(ev.start)}–${fmt.format(ev.end)}',
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                            fontSize: 10,
                                            color: palette.textSecondary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (hourEvents.isEmpty) const SizedBox(height: 14),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
