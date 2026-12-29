import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/calendar_controller.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/nickname_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../utils/daily_greeting.dart';
import '../widgets/app_feedback.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/dashboard/dashboard_events_section.dart';
import '../widgets/dashboard/dashboard_habits_section.dart';
import '../widgets/dashboard/dashboard_journal_section.dart';
import '../widgets/dashboard/dashboard_todos_section.dart';
import '../widgets/dashboard/focus_quick_card.dart';
import '../widgets/dashboard/recent_notes_section.dart';
import '../widgets/dashboard/weekly_calendar_strip.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
import '../widgets/task_editor_sheet.dart';
import 'global_search_screen.dart';
import 'journal_editor_screen.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';

/// Beranda (Home Dashboard):
/// - Top-right Search & Settings buttons
/// - 1-week interactive calendar strip
/// - Quick Focus start / live timer card
/// - Google Calendar events for the selected date
/// - Todo & Habits stacked together for the selected date
/// - Up to 3 most recent active unlocked Notes
/// - Speed-dial Floating Action Button (Todo, Habit, Note, Event)
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late DateTime _selectedDate;
  bool _dialOpen = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<CalendarController>().initializeIfNeeded(userId: uid);
      context.read<NotesController>().initializeIfNeeded(userId: uid);
      context.read<FocusController>().initializeIfNeeded(userId: uid);
      context.read<HabitsController>().initializeIfNeeded(userId: uid);
      context.read<JournalsController>().initializeIfNeeded(userId: uid);
    });
  }

  String _greeting(BuildContext context, String? nickname) {
    final localeCode = Localizations.localeOf(context).languageCode;
    return DailyGreeting.forDate(
      localeCode: localeCode,
      nickname: nickname,
    );
  }

  void _toggleDial() {
    setState(() => _dialOpen = !_dialOpen);
  }

  void _closeDial() {
    if (!_dialOpen) return;
    setState(() => _dialOpen = false);
  }

  Future<void> _openCreateTodo(TasksController controller) async {
    _closeDial();
    final activeId = controller.activeListId;
    if (activeId == null || controller.taskLists.isEmpty) return;

    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: activeId,
      initialDue: _selectedDate,
    );
    if (result == null) return;

    await controller.addTask(
      title: result.title,
      taskListId: result.taskListId,
      notes: result.notes,
      priority: result.priority,
      due: result.due,
      dueTime: result.dueTime,
      repeatDays: result.repeatDays,
      recurrence: result.recurrence,
      isStarred: result.isStarred,
      remindBeforeMinutes: result.remindBeforeMinutes,
    );
  }

  Future<void> _openCreateHabit(HabitsController controller) async {
    _closeDial();
    final result = await HabitEditorSheet.show(context);
    if (result == null) return;

    await controller.createHabit(
      title: result.title,
      description: result.description,
      iconKey: result.iconKey,
      colorHex: result.colorHex,
      habitType: result.habitType,
      frequency: result.frequency,
      targetDays: result.targetDays,
      targetCount: result.targetCount,
      unit: result.unit,
      stepSize: result.stepSize,
      category: result.category,
      focusDurationMinutes: result.focusDurationMinutes,
      weeklyTarget: result.weeklyTarget,
      reminderTime: result.reminderTime,
      timeOfDay: result.timeOfDay,
    );
  }

  Future<void> _openCreateNote() async {
    _closeDial();
    await NoteEditorScreen.open(context);
  }

  Future<void> _openCreateJournal() async {
    _closeDial();
    final tpl = await JournalTemplatePickerSheet.show(context);
    if (tpl == null || !mounted) return;
    await JournalEditorScreen.open(
      context,
      template: tpl,
      initialDate: _selectedDate,
    );
  }

  Future<void> _openCreateEvent(CalendarController calController) async {
    _closeDial();
    final l10n = AppLocalizations.of(context);
    if (calController.needsPermission) {
      AppFeedback.showInfo(context, l10n.calendarPermissionNeededForEvent);
      await calController.grantCalendarAccess();
      return;
    }
    final writable = calController.writableCalendars;
    if (writable.isEmpty) {
      AppFeedback.showInfo(context, l10n.calendarNoWritable);
      return;
    }
    final result = await CalendarEventSheet.show(
      context,
      calendars: writable,
      initialDate: _selectedDate,
    );
    if (result == null) return;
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

  Future<void> _onRefresh() async {
    final tasks = context.read<TasksController>();
    final cal = context.read<CalendarController>();
    await Future.wait([
      tasks.refreshAll(),
      cal.refresh(),
    ]);
  }

  bool _hasMarkerOn(
    DateTime date,
    TasksController tasks,
    HabitsController habits,
    CalendarController calendar,
  ) {
    if (tasks.allTasks.any((t) => !t.isCompleted && t.isVisibleOnDate(date))) {
      return true;
    }
    if (habits.hasScheduledHabitOn(date)) {
      return true;
    }
    if (calendar.eventsForDay(date).isNotEmpty) {
      return true;
    }
    if (context.read<JournalsController>().hasEntryOnDate(date)) {
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final tasks = context.watch<TasksController>();
    final habits = context.watch<HabitsController>();
    final calendar = context.watch<CalendarController>();
    final nicknameController = NicknameController.maybeOf(context);

    final todayLabel = DateFormat('EEEE, d MMM', locale).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _greeting(context, nicknameController?.nickname),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.2,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              todayLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.searchHint,
            icon: const Icon(Icons.search_rounded, size: 22),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const GlobalSearchScreen(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: l10n.settingsTitle,
            icon: const Icon(Icons.settings_outlined, size: 22),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_dialOpen) ...[
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialEvent,
              icon: Icons.event_outlined,
              onTap: () => _openCreateEvent(calendar),
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialNote,
              icon: Icons.sticky_note_2_outlined,
              onTap: _openCreateNote,
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: 'Journal',
              icon: Icons.menu_book_outlined,
              onTap: _openCreateJournal,
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialHabit,
              icon: Icons.repeat_rounded,
              onTap: () => _openCreateHabit(habits),
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardNewTodoTooltip,
              icon: Icons.check_circle_outline_rounded,
              onTap: () => _openCreateTodo(tasks),
            ),
            const SizedBox(height: 14),
          ],
          FloatingActionButton(
            tooltip: l10n.dashboardNewTodoTooltip,
            onPressed: _toggleDial,
            child: AnimatedRotation(
              turns: _dialOpen ? 0.125 : 0,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              child: const Icon(Icons.add_rounded, size: 24),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _onRefresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 96,
              ),
              children: [
                WeeklyCalendarStrip(
                  selectedDate: _selectedDate,
                  onSelectDate: (date) => setState(() => _selectedDate = date),
                  hasMarkerForDate: (date) =>
                      _hasMarkerOn(date, tasks, habits, calendar),
                ),
                const SizedBox(height: 14),
                const FocusQuickCard(),
                const SizedBox(height: 20),
                DashboardEventsSection(selectedDate: _selectedDate),
                const SizedBox(height: 20),
                DashboardTodosSection(selectedDate: _selectedDate),
                const SizedBox(height: 20),
                DashboardHabitsSection(selectedDate: _selectedDate),
                const SizedBox(height: 20),
                DashboardJournalSection(selectedDate: _selectedDate),
                const SizedBox(height: 20),
                const RecentNotesSection(),
              ],
            ),
          ),
          if (_dialOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeDial,
                child: ColoredBox(
                  color: Colors.black.withValues(
                    alpha: palette.isDark ? 0.45 : 0.24,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpeedDialItem extends StatelessWidget {
  const _SpeedDialItem({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: shape.cardDecoration(
            palette,
            radiusOverride: shape.chipRadius.clamp(6, 12),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        FloatingActionButton.small(
          heroTag: null,
          backgroundColor: palette.surface,
          foregroundColor: palette.accent,
          onPressed: onTap,
          child: Icon(icon, size: 20),
        ),
      ],
    );
  }
}
