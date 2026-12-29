import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/calendar_controller.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/dashboard/dashboard_habits_section.dart';
import '../widgets/dashboard/dashboard_todos_section.dart';
import '../widgets/dashboard/focus_quick_card.dart';
import '../widgets/dashboard/recent_notes_section.dart';
import '../widgets/dashboard/weekly_calendar_strip.dart';
import '../widgets/task_editor_sheet.dart';
import 'global_search_screen.dart';
import 'settings_screen.dart';

/// Beranda (Home Dashboard):
/// - Top-right Settings button (moved out of bottom navbar)
/// - 1-week interactive calendar strip
/// - Quick Focus start / live timer card
/// - Todo & Habits stacked together for the selected date
/// - Up to 3 most recent active Notes
/// - Floating Action Button to create a Todo
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late DateTime _selectedDate;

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
    });
  }

  String _greeting(AppLocalizations l10n) {
    final hour = DateTime.now().hour;
    if (hour < 11) return l10n.dashboardGreetingMorning;
    if (hour < 15) return l10n.dashboardGreetingAfternoon;
    if (hour < 19) return l10n.dashboardGreetingEvening;
    return l10n.dashboardGreetingNight;
  }

  Future<void> _openCreateTodo(TasksController controller) async {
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

    final todayLabel = DateFormat('EEEE, d MMM', locale).format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _greeting(l10n),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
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
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.dashboardNewTodoTooltip,
        onPressed: () => _openCreateTodo(tasks),
        child: const Icon(Icons.add_rounded, size: 24),
      ),
      body: RefreshIndicator(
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
            DashboardTodosSection(selectedDate: _selectedDate),
            const SizedBox(height: 20),
            DashboardHabitsSection(selectedDate: _selectedDate),
            const SizedBox(height: 20),
            const RecentNotesSection(),
          ],
        ),
      ),
    );
  }
}
