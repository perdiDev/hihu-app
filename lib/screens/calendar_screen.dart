import 'package:material_ui/material_ui.dart';
import '../utils/date_format_cache.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/calendar_event_model.dart';
import '../models/journal_entry_model.dart';
import '../models/task_item_model.dart';
import '../providers/calendar_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../utils/week_utils.dart';
import '../widgets/calendar/calendar_components.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/dashboard/dashboard_activities_section.dart';
import '../widgets/dashboard/dashboard_section_header.dart';
import '../widgets/journal/journal_entry_card.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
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
  bool _showEventsLayer = true;
  bool _showTasksLayer = true;
  bool _showHabitsLayer = true;
  bool _showJournalsLayer = true;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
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
      builder: (_) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => Consumer<CalendarController>(
          builder: (_, cal, __) => CalendarLayerFilterSheet(
            calendars: cal.calendars,
            visibleCalendarIds: cal.visibleCalendarIds,
            onToggleCalendar: cal.toggleCalendarVisibility,
            onSetAllVisible: cal.setAllCalendarsVisible,
            showEvents: _showEventsLayer,
            onToggleEvents: () {
              setState(() => _showEventsLayer = !_showEventsLayer);
              setSheetState(() {});
            },
            showTasks: _showTasksLayer,
            onToggleTasks: () {
              setState(() => _showTasksLayer = !_showTasksLayer);
              setSheetState(() {});
            },
            showHabits: _showHabitsLayer,
            onToggleHabits: () {
              setState(() => _showHabitsLayer = !_showHabitsLayer);
              setSheetState(() {});
            },
            showJournals: _showJournalsLayer,
            onToggleJournals: () {
              setState(() => _showJournalsLayer = !_showJournalsLayer);
              setSheetState(() {});
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openCreateJournal(DateTime selectedDate) async {
    final tpl = await JournalTemplatePickerSheet.show(context);
    if (tpl == null || !mounted) return;
    await JournalEditorScreen.open(
      context,
      template: tpl,
      initialDate: selectedDate,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final calController = context.watch<CalendarController>();
    final tasksController = context.watch<TasksController>();
    final journalsController = context.watch<JournalsController>();

    final today = _today();
    final selectedDate = calController.selectedDate;
    final dayJournals = _showJournalsLayer
        ? journalsController.entriesForDate(selectedDate)
        : const <JournalEntryModel>[];
    final focusedMonth = calController.focusedMonth;
    final isTodaySelected = _isSameDay(selectedDate, today);
    final isCurrentMonth =
        focusedMonth.year == today.year && focusedMonth.month == today.month;
    final isViewingToday = isTodaySelected && isCurrentMonth;

    final dayEvents = _showEventsLayer
        ? calController.eventsForDay(selectedDate)
        : const <CalendarEventModel>[];
    final timedEvents =
        dayEvents.where((e) => !e.isAllDay).toList(growable: false);
    final showActivitiesSection =
        _showEventsLayer || _showTasksLayer || _showHabitsLayer;
    final hasHiddenCalendars = (calController.calendars.isNotEmpty &&
            calController.visibleCalendarIds.length <
                calController.calendars.length) ||
        !_showEventsLayer ||
        !_showTasksLayer ||
        !_showHabitsLayer ||
        !_showJournalsLayer;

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
                : const Icon(LucideIcons.refreshCw),
            onPressed: calController.isSyncing ? null : calController.refresh,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'calendar_fab',
        tooltip: l10n.calendarNewEventTooltip,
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
                            eventsForDay: _showEventsLayer
                                ? calController.previewEventsForDay
                                : (_) => const [],
                            hasTaskDue: (day) =>
                                _showTasksLayer &&
                                _hasTaskDueOn(tasksController.allTasks, day),
                            onSelectDate: calController.selectDate,
                          )
                        : CalendarMonthGrid(
                            key: ValueKey(
                              '${focusedMonth.year}-${focusedMonth.month}',
                            ),
                            focusedMonth: focusedMonth,
                            selectedDate: selectedDate,
                            eventsForDay: _showEventsLayer
                                ? calController.previewEventsForDay
                                : (_) => const [],
                            hasTaskDue: (day) =>
                                _showTasksLayer &&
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
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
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
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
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
                      ],
                    ),
                  ),

                  if (!showActivitiesSection && !_showJournalsLayer)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      decoration: shape.cardDecoration(palette),
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.layers,
                            size: 24,
                            color: palette.textMuted,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Semua layer disembunyikan',
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Aktifkan kembali Acara, To-do, Habit, atau Journal dari filter layer.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: () =>
                                _showCalendarFilterSheet(calController),
                            icon: const Icon(LucideIcons.layers, size: 16),
                            label: Text(l10n.calendarFilterTooltip),
                          ),
                        ],
                      ),
                    ),

                  if (showActivitiesSection) ...[
                    DashboardActivitiesSection(
                      selectedDate: selectedDate,
                      maxVisible: null,
                      showEvents: _showEventsLayer,
                      showTasks: _showTasksLayer,
                      showHabits: _showHabitsLayer,
                      useUnscheduledFallbackOnToday: false,
                      emptyMessage: l10n.calendarEmptyTitle,
                      emptySubtitle: l10n.calendarEmptySubtitle,
                      headerTrailingExtra:
                          _showEventsLayer && timedEvents.isNotEmpty
                              ? CalendarCompactIconButton(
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
                                )
                              : null,
                      timelineBuilder: _isTimelineView
                          ? (_, events) => _CalendarHourlyTimeline(
                                events: events,
                                onTapEvent: (ev) => _openEventSheet(
                                  calController,
                                  existing: ev,
                                ),
                              )
                          : null,
                    ),
                    const SizedBox(height: 22),
                  ],

                  if (_showJournalsLayer)
                    _CalendarJournalSection(
                      selectedDate: selectedDate,
                      isTodaySelected: isTodaySelected,
                      entries: dayJournals,
                      onCreateJournal: () => _openCreateJournal(selectedDate),
                      onOpenEntry: (entry) => JournalEditorScreen.open(
                        context,
                        existingEntry: entry,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalendarJournalSection extends StatelessWidget {
  const _CalendarJournalSection({
    required this.selectedDate,
    required this.isTodaySelected,
    required this.entries,
    required this.onCreateJournal,
    required this.onOpenEntry,
  });

  final DateTime selectedDate;
  final bool isTodaySelected;
  final List<JournalEntryModel> entries;
  final VoidCallback onCreateJournal;
  final ValueChanged<JournalEntryModel> onOpenEntry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final dateLabel = DateFormatCache.format('d MMM', selectedDate, localeTag);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.bookOpen,
          title: l10n.dashboardFilterJournal,
          trailing: entries.isNotEmpty
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.success.withValues(
                          alpha: palette.isDark ? 0.16 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(
                          shape.chipRadius.clamp(8.0, 999.0),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            LucideIcons.check,
                            size: 12.5,
                            color: palette.success,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${entries.length}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: palette.success,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Material(
                      color: palette.accent.withValues(
                        alpha: palette.isDark ? 0.18 : 0.12,
                      ),
                      borderRadius: BorderRadius.circular(
                        shape.chipRadius.clamp(8.0, 999.0),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(
                          shape.chipRadius.clamp(8.0, 999.0),
                        ),
                        onTap: onCreateJournal,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.plus,
                                size: 13.5,
                                color: palette.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Tulis',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : null,
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(shape.cardRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onCreateJournal,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(
                    alpha: palette.isDark ? 0.14 : 0.08,
                  ),
                  borderRadius: BorderRadius.circular(shape.cardRadius),
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: BorderRadius.circular(
                              shape.chipRadius.clamp(10.0, 14.0),
                            ),
                          ),
                          child: Icon(
                            LucideIcons.feather,
                            size: 19,
                            color: palette.onAccent,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isTodaySelected
                                    ? 'Tulis journal hari ini'
                                    : 'Tulis journal untuk $dateLabel',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Catat pikiran, momen, atau refleksimu pada tanggal ini.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onCreateJournal,
                        icon: const Icon(LucideIcons.penLine, size: 16),
                        label: const Text('Tulis Journal'),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.accent,
                          foregroundColor: palette.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              shape.chipRadius.clamp(10.0, 14.0),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                JournalEntryCard(
                  entry: entries[i],
                  onTap: () => onOpenEntry(entries[i]),
                ),
              ],
            ],
          ),
      ],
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
