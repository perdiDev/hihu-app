import 'dart:async';
import '../services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/calendar_controller.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/nickname_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/sync_status_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/connectivity_service.dart';
import '../services/wrapped_schedule.dart';
import '../theme/app_theme.dart';
import '../utils/daily_greeting.dart';
import '../utils/week_utils.dart';
import '../widgets/app_feedback.dart';
import '../widgets/calendar_event_sheet.dart';
import '../widgets/dashboard/dashboard_activities_section.dart';
import '../widgets/dashboard/dashboard_writings_section.dart';
import '../widgets/dashboard/focus_quick_card.dart';
import '../widgets/dashboard/misa_roam_bar.dart';
import '../widgets/dashboard/weekly_calendar_strip.dart';
import '../widgets/dashboard/wrapped_entry_card.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/journal/journal_template_picker_sheet.dart';
import '../widgets/local_guest_migration_sheet.dart';
import '../widgets/sync_status_icon.dart';
import '../widgets/sync_status_sheet.dart';
import '../widgets/task_editor_sheet.dart';
import 'global_search_screen.dart';
import 'journal_editor_screen.dart';
import 'note_editor_screen.dart';
import 'settings_screen.dart';
import 'wrapped_screen.dart';

/// Beranda (Home Dashboard):
/// - Refined greeting header with Search & Settings quick buttons
/// - 1-week interactive calendar strip with swipe gesture
/// - Quick Focus start / live progress timer card
/// - Activities section combining Calendar events, Todos, and Habits for the selected date
/// - Writings section combining recent unlocked Notes and Journal entries for the selected date
/// - Weekly/Monthly Wrapped recap card
/// - Animated speed-dial Floating Action Button (Todo, Habit, Journal, Note, Event)
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late DateTime _selectedDate;
  bool _dialOpen = false;
  List<WrappedBannerEntry> _wrappedEntries = const [];
  Set<String> _seenWrappedKeys = const {};
  bool _wrappedAutoOpenChecked = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _wrappedEntries = WrappedSchedule.activeEntries(now);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<CalendarController>().initializeIfNeeded(userId: uid);
      context.read<NotesController>().initializeIfNeeded(userId: uid);
      context.read<FocusController>().initializeIfNeeded(userId: uid);
      context.read<HabitsController>().initializeIfNeeded(userId: uid);
      context.read<JournalsController>().initializeIfNeeded(userId: uid);
      unawaited(_syncWrappedStateAndMaybeAutoOpen(uid));
    });
  }

  Future<void> _syncWrappedStateAndMaybeAutoOpen(String? uid) async {
    final entries = _wrappedEntries;
    if (entries.isEmpty) return;

    final seen = await WrappedSchedule.loadSeenPeriodKeys(
      entries,
      userId: uid,
    );
    if (!mounted) return;
    setState(() => _seenWrappedKeys = seen);

    if (_wrappedAutoOpenChecked) return;
    _wrappedAutoOpenChecked = true;

    final unseen = WrappedSchedule.firstUnseenEntry(entries, seen);
    if (unseen == null || !mounted) return;

    await _openWrappedEntry(unseen, uid: uid);
  }

  Future<void> _openWrappedEntry(
    WrappedBannerEntry entry, {
    String? uid,
  }) async {
    final userId = uid ?? context.read<TasksController>().currentUserId;
    if (!_seenWrappedKeys.contains(entry.periodKey)) {
      await WrappedSchedule.markSeen(entry.periodKey, userId: userId);
      if (mounted) {
        setState(() {
          _seenWrappedKeys = {..._seenWrappedKeys, entry.periodKey};
        });
      }
    }
    if (!mounted) return;
    await WrappedScreen.open(
      context,
      initialPeriod: entry.period,
      initialAnchor: entry.anchor,
    );
  }

  String _timeGreeting(BuildContext context, String? nickname) {
    final localeCode = Localizations.localeOf(context).languageCode;
    return DailyGreeting.forTimeOfDay(
      localeCode: localeCode,
      nickname: nickname,
    );
  }

  String _greetingPrompt(BuildContext context) {
    final localeCode = Localizations.localeOf(context).languageCode;
    return DailyGreeting.forDate(
      localeCode: localeCode,
    );
  }

  void _toggleDial() {
    HapticService.action();
    setState(() => _dialOpen = !_dialOpen);
  }

  void _closeDial() {
    if (!_dialOpen) return;
    setState(() => _dialOpen = false);
  }

  void _openSyncStatusSheet(BuildContext context) {
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    final syncStatus = context.read<SyncStatusController?>();
    unawaited(syncStatus?.refreshPendingCount(uid));
    SyncStatusSheet.show(
      context,
      onSyncNow: () => _handleManualSync(context),
      onConnectAccount: () =>
          LocalGuestMigrationSheet.runConnectFlow(context, tasks),
      onClearQueue: uid == null
          ? null
          : () async {
              await syncStatus?.clearPendingQueue(uid);
            },
      onRetryFailedMutation: uid == null
          ? null
          : (mutationId) async {
              await syncStatus?.retryFailedMutation(uid, mutationId);
            },
      onDismissFailedMutation: uid == null
          ? null
          : (mutationId) async {
              await syncStatus?.dismissFailedMutation(uid, mutationId);
            },
    );
  }

  void _handleSyncIconTap(BuildContext context) {
    final syncStatus = context.read<SyncStatusController?>();
    final st = syncStatus?.status;
    if (st == AppSyncStatus.error || st == AppSyncStatus.pending) {
      _openSyncStatusSheet(context);
      return;
    }
    _handleManualSync(context);
  }

  Future<void> _handleManualSync(BuildContext context) async {
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (!tasks.isSignedIn || tasks.isLocalGuest || uid == null) return;
    if (ConnectivityService.instance.isOffline) {
      AppFeedback.showInfo(
        context,
        AppLocalizations.of(context).offlineShowingLocal,
      );
      return;
    }
    final syncStatus = context.read<SyncStatusController?>();
    syncStatus?.beginSync();
    String? error;
    try {
      await Future.wait([
        tasks.refreshAll(silent: true),
        context.read<CalendarController>().refresh(silent: true),
        context.read<NotesController>().syncFromBackend(),
        context.read<JournalsController>().syncFromBackend(),
        context.read<HabitsController>().syncFromBackend(),
        context.read<FocusController>().syncFromBackend(),
      ]);
    } catch (e) {
      error = e.toString();
    } finally {
      syncStatus?.endSync(error: error);
      await syncStatus?.refreshPendingCount(uid);
    }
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
      startDate: result.startDate,
      endMode: result.endMode,
      endDate: result.endDate,
      endRepetitions: result.endRepetitions,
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
    if (ConnectivityService.instance.isOffline) {
      AppFeedback.showInfo(
        context,
        AppLocalizations.of(context).offlineShowingLocal,
      );
      return;
    }
    final tasks = context.read<TasksController>();
    final cal = context.read<CalendarController>();
    await Future.wait([
      tasks.refreshAll(),
      cal.refresh(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final nicknameController = NicknameController.maybeOf(context);

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: 14,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _timeGreeting(context, nicknameController?.nickname),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
                letterSpacing: -0.2,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _greetingPrompt(context),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
        actions: [
          SyncStatusIcon(
            onTap: () => _handleSyncIconTap(context),
            onLongPress: () => _openSyncStatusSheet(context),
          ),
          const SizedBox(width: 8),
          _HeaderIconButton(
            tooltip: l10n.searchHint,
            icon: LucideIcons.search,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const GlobalSearchScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          _HeaderIconButton(
            tooltip: l10n.settingsTitle,
            icon: LucideIcons.settings,
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 14),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_dialOpen) ...[
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialEvent,
              icon: LucideIcons.calendar,
              delayIndex: 4,
              onTap: () => _openCreateEvent(context.read<CalendarController>()),
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialNote,
              icon: LucideIcons.stickyNote,
              delayIndex: 3,
              onTap: _openCreateNote,
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: 'Journal',
              icon: LucideIcons.bookOpen,
              delayIndex: 2,
              onTap: _openCreateJournal,
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardSpeedDialHabit,
              icon: LucideIcons.repeat,
              delayIndex: 1,
              onTap: () => _openCreateHabit(context.read<HabitsController>()),
            ),
            const SizedBox(height: 10),
            _SpeedDialItem(
              label: l10n.dashboardNewTodoTooltip,
              icon: LucideIcons.circleCheck,
              delayIndex: 0,
              onTap: () => _openCreateTodo(context.read<TasksController>()),
            ),
            const SizedBox(height: 14),
          ],
          FloatingActionButton(
            heroTag: 'dashboard_fab',
            tooltip: l10n.dashboardNewTodoTooltip,
            onPressed: _toggleDial,
            child: AnimatedRotation(
              turns: _dialOpen ? 0.125 : 0,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: const Icon(LucideIcons.plus, size: 24),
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
                6,
                16,
                MediaQuery.paddingOf(context).bottom + 96,
              ),
              children: [
                _DashboardWeeklyCalendarStrip(
                  selectedDate: _selectedDate,
                  onSelectDate: (date) => setState(() => _selectedDate = date),
                ),
                if (_wrappedEntries.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  for (var i = 0; i < _wrappedEntries.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    WrappedEntryCard(
                      period: _wrappedEntries[i].period,
                      isUnread: !_seenWrappedKeys
                          .contains(_wrappedEntries[i].periodKey),
                      onTap: () => unawaited(
                        _openWrappedEntry(_wrappedEntries[i]),
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                ] else
                  const SizedBox(height: 12),
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const FocusQuickCard(),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: -34,
                      child: MisaRoamBar(
                        selectedDate: _selectedDate,
                        mascotSize: 48,
                        barHeight: 48,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                DashboardActivitiesSection(selectedDate: _selectedDate),
                const SizedBox(height: 22),
                DashboardWritingsSection(selectedDate: _selectedDate),
              ],
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_dialOpen,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _closeDial,
                child: AnimatedOpacity(
                  opacity: _dialOpen ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  child: ColoredBox(
                    color: Colors.black.withValues(
                      alpha: palette.isDark ? 0.48 : 0.24,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardWeeklyCalendarStrip extends StatelessWidget {
  const _DashboardWeeklyCalendarStrip({
    required this.selectedDate,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;

  static int _dayKey(DateTime d) => d.year * 10000 + d.month * 100 + d.day;

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksController>();
    final habits = context.watch<HabitsController>();
    final calendar = context.watch<CalendarController>();
    final journals = context.watch<JournalsController>();

    final today = dateOnly(DateTime.now());
    final selected = dateOnly(selectedDate);
    final days = centeredWeekDays(selected, today);

    // Precompute marker keys for all 7 visible days in a single pass over tasks.
    final markerKeys = <int>{};
    final remainingDays = <DateTime>[];
    for (final day in days) {
      if (habits.hasScheduledHabitOn(day) ||
          calendar.eventsForDay(day).isNotEmpty ||
          journals.hasEntryOnDate(day)) {
        markerKeys.add(_dayKey(day));
      } else {
        remainingDays.add(day);
      }
    }
    if (remainingDays.isNotEmpty) {
      for (final t in tasks.allTasks) {
        if (t.isCompleted) continue;
        for (var i = remainingDays.length - 1; i >= 0; i--) {
          final day = remainingDays[i];
          if (t.isVisibleOnDate(day)) {
            markerKeys.add(_dayKey(day));
            remainingDays.removeAt(i);
          }
        }
        if (remainingDays.isEmpty) break;
      }
    }

    return WeeklyCalendarStrip(
      selectedDate: selectedDate,
      onSelectDate: onSelectDate,
      hasMarkerForDate: (date) => markerKeys.contains(_dayKey(date)),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.chipRadius.clamp(10.0, 14.0);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: palette.hairline, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              icon,
              size: 18,
              color: palette.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeedDialItem extends StatelessWidget {
  const _SpeedDialItem({
    required this.label,
    required this.icon,
    required this.delayIndex,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final int delayIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 160 + (delayIndex * 28)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 10),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.chipRadius.clamp(8, 12),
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
      ),
    );
  }
}
