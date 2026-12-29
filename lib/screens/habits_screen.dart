import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../providers/habits_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/coach_insight_card.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/habit_milestone_dialog.dart';
import 'focus_screen.dart';
import 'habit_detail_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  bool _showArchived = false;
  bool _isReordering = false;
  bool _showRestDayHabits = false;
  String? _selectedCategory;
  final Set<String> _dismissedCoachKeys = {};
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<HabitsController>().initializeIfNeeded(userId: uid);
    });
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _timeOfDayLabel(AppLocalizations l10n, HabitTimeOfDay slot) {
    switch (slot) {
      case HabitTimeOfDay.morning:
        return l10n.habitTimeOfDayMorning;
      case HabitTimeOfDay.afternoon:
        return l10n.habitTimeOfDayAfternoon;
      case HabitTimeOfDay.evening:
        return l10n.habitTimeOfDayEvening;
      case HabitTimeOfDay.night:
        return l10n.habitTimeOfDayNight;
      case HabitTimeOfDay.anytime:
        return l10n.habitTimeOfDayAnytime;
    }
  }

  void _showUndoSnackbar({
    required String message,
    required VoidCallback onUndo,
    IconData? icon,
    Color? iconColor,
  }) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    AppFeedback.showUndo(
      context,
      message: message,
      actionLabel: l10n.habitsUndoAction,
      onAction: onUndo,
      icon: icon,
      iconColor: iconColor,
      duration: const Duration(seconds: 4),
    );
  }

  Future<void> _handleSwipeComplete(
    HabitsController controller,
    HabitModel habit,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final prevCount = controller.completedCountFor(habit.id, date);
    final wasSkipped = controller.isSkippedOn(habit.id, date);
    final wasDone = controller.isCompletedOn(habit.id, date);
    await controller.toggleOrIncrementHabit(habit.id, date);
    if (!mounted) return;
    final nextCount = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final nowDone = nextCount >= target;
    final msg = nowDone
        ? l10n.habitsCompletedSnackbar(habit.title)
        : l10n.habitsIncrementedSnackbar(habit.title, nextCount, target);
    if (!wasDone && nowDone) {
      final milestone = controller.milestoneFor(habit.id, referenceDate: date);
      if (milestone != null && mounted) {
        await HabitMilestoneDialog.show(context, habit: habit, streak: milestone);
      }
    }
    if (!mounted) return;
    final palette = context.palette;
    _showUndoSnackbar(
      message: msg,
      icon: nowDone ? LucideIcons.circleCheck : LucideIcons.circlePlus,
      iconColor: palette.success,
      onUndo: () async {
        await controller.setHabitCount(habit.id, date, prevCount);
        if (wasSkipped && !controller.isSkippedOn(habit.id, date)) {
          await controller.toggleSkipDay(habit.id, date);
        }
      },
    );
  }

  Future<void> _handleSwipeSkip(
    HabitsController controller,
    HabitModel habit,
    DateTime date,
  ) async {
    final l10n = AppLocalizations.of(context);
    final prevCount = controller.completedCountFor(habit.id, date);
    final wasSkipped = controller.isSkippedOn(habit.id, date);
    await controller.toggleSkipDay(habit.id, date);
    if (!mounted) return;
    final msg = wasSkipped
        ? l10n.habitsUnskippedSnackbar(habit.title)
        : l10n.habitsSkippedSnackbar(habit.title);
    _showUndoSnackbar(
      message: msg,
      icon: wasSkipped ? LucideIcons.rotateCcw : LucideIcons.fastForward,
      iconColor: wasSkipped ? context.palette.accent : context.palette.warning,
      onUndo: () async {
        await controller.toggleSkipDay(habit.id, date);
        if (!wasSkipped && prevCount > 0) {
          await controller.setHabitCount(habit.id, date, prevCount);
        }
      },
    );
  }

  Future<void> _openEditor(
    HabitsController controller, {
    HabitModel? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await HabitEditorSheet.show(
      context,
      existingHabit: existing,
    );
    if (result == null || !mounted) return;

    if (existing != null) {
      if (result.deleteRequested) {
        final confirmed = await AppFeedback.confirm(
          context,
          title: l10n.habitMoveToTrashConfirmTitle,
          message: l10n.habitMoveToTrashConfirmMessage(existing.title),
          confirmLabel: l10n.commonDelete,
          isDestructive: true,
        );
        if (confirmed) {
          await controller.moveToTrash(existing.id);
          if (mounted) {
            _showUndoSnackbar(
              message: l10n.trashMovedToTrashFeedback(existing.title),
              onUndo: () => controller.restoreFromTrash(existing.id),
            );
          }
        }
        return;
      }
      if (result.archiveToggled) {
        await controller.toggleArchive(existing.id);
        return;
      }
      await controller.updateHabit(
        existing.copyWith(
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
          clearReminderTime: result.reminderTime == null,
          timeOfDay: result.timeOfDay,
        ),
      );
      return;
    }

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

  Widget _buildSwipeableHabitCard({
    required HabitModel habit,
    required HabitsController controller,
    required DateTime date,
    bool isRestDay = false,
  }) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final isSkipped = controller.isSkippedOn(habit.id, date);
    final isMulti = habit.safeTargetCount > 1;

    return Dismissible(
      key: ValueKey('habit_swipe_${habit.id}_${date.toIso8601String()}'),
      direction: DismissDirection.horizontal,
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          await _handleSwipeComplete(controller, habit, date);
        } else {
          await _handleSwipeSkip(controller, habit, date);
        }
        return false;
      },
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: habit.color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(shape.cardRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isMulti ? LucideIcons.circlePlus : LucideIcons.check,
              color: habit.color,
              size: 20,
            ),
            const SizedBox(width: 6),
            Text(
              isMulti
                  ? l10n.habitsSwipeIncrementLabel
                  : l10n.habitsSwipeCompleteLabel,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: habit.color,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: BoxDecoration(
          color: palette.warning.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(shape.cardRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isSkipped
                  ? l10n.habitsSwipeUnskipLabel
                  : l10n.habitsSwipeSkipLabel,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: palette.warning,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              LucideIcons.snowflake,
              color: palette.warning,
              size: 18,
            ),
          ],
        ),
      ),
      child: _HabitCard(
        habit: habit,
        controller: controller,
        date: date,
        isArchivedView: false,
        isRestDay: isRestDay,
        onEdit: () => HabitDetailScreen.open(
          context,
          habitId: habit.id,
          initialDate: date,
        ),
      ),
    );
  }

  List<Widget> _buildScheduledSectionWidgets(
    HabitsController controller,
    List<HabitModel> scheduledHabits,
  ) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);

    final hasSpecificSlots =
        scheduledHabits.any((h) => h.timeOfDay != HabitTimeOfDay.anytime);

    if (!hasSpecificSlots) {
      return [
        for (var i = 0; i < scheduledHabits.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildSwipeableHabitCard(
            habit: scheduledHabits[i],
            controller: controller,
            date: _selectedDate,
          ),
        ],
      ];
    }

    final widgets = <Widget>[];
    var isFirstGroup = true;
    for (final slot in HabitTimeOfDay.values) {
      final group = scheduledHabits.where((h) => h.timeOfDay == slot).toList();
      if (group.isEmpty) continue;

      final doneInGroup =
          group.where((h) => controller.isCompletedOn(h.id, _selectedDate)).length;

      if (!isFirstGroup) {
        widgets.add(const SizedBox(height: 16));
      }
      isFirstGroup = false;

      widgets.add(
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Row(
            children: [
              Icon(slot.icon, size: 15, color: palette.textMuted),
              const SizedBox(width: 6),
              Text(
                _timeOfDayLabel(l10n, slot).toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$doneInGroup/${group.length}',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: doneInGroup == group.length
                        ? palette.success
                        : palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      );

      for (var i = 0; i < group.length; i++) {
        if (i > 0) widgets.add(const SizedBox(height: 10));
        widgets.add(
          _buildSwipeableHabitCard(
            habit: group[i],
            controller: controller,
            date: _selectedDate,
          ),
        );
      }
    }
    return widgets;
  }

  Widget _buildReorderBody(HabitsController habits) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final active = habits.activeHabits;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: shape.cardDecoration(palette),
            child: Row(
              children: [
                Icon(LucideIcons.gripVertical,
                    size: 18, color: palette.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.habitsReorderBanner,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.paddingOf(context).bottom + 96,
            ),
            buildDefaultDragHandles: false,
            itemCount: active.length,
            onReorderItem: habits.reorderActiveHabits,
            itemBuilder: (ctx, index) {
              final habit = active[index];
              final habitColor = habit.color;
              return Padding(
                key: ValueKey('reorder_${habit.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: shape.cardDecoration(palette),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: habitColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(shape.chipRadius),
                        ),
                        child: Icon(habit.icon, size: 18, color: habitColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            if (habit.timeOfDay != HabitTimeOfDay.anytime)
                              Text(
                                _timeOfDayLabel(l10n, habit.timeOfDay),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontSize: 11.5,
                                  color: palette.textMuted,
                                ),
                              ),
                          ],
                        ),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            LucideIcons.gripHorizontal,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habits = context.watch<HabitsController>();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isTodaySelected = _isSameDay(_selectedDate, today);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final centeredDays = List<DateTime>.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day + (i - 3)),
    );
    final categories = habits.categories;
    final activeCategory =
        (_selectedCategory != null && categories.contains(_selectedCategory))
            ? _selectedCategory
            : null;
    final scheduledForDate = habits
        .habitsForDate(_selectedDate)
        .where((h) => activeCategory == null || h.category == activeCategory)
        .toList();
    final restDayForDate = habits
        .unscheduledHabitsForDate(_selectedDate)
        .where((h) => activeCategory == null || h.category == activeCategory)
        .toList();
    final doneForDate = habits.completedCountForDate(_selectedDate);
    final totalScheduledAll = habits.habitsForDate(_selectedDate).length;
    final progress = totalScheduledAll == 0
        ? 0.0
        : (doneForDate / totalScheduledAll).clamp(0.0, 1.0);

    final canReorder = !_showArchived && habits.activeHabits.length > 1;
    final effectiveReordering = _isReordering && canReorder;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.habitsTitle),
        actions: [
          if (effectiveReordering)
            TextButton(
              onPressed: () => setState(() => _isReordering = false),
              child: Text(l10n.habitsReorderDone),
            )
          else ...[
            if (canReorder)
              IconButton(
                tooltip: l10n.habitsReorderTooltip,
                icon: const Icon(LucideIcons.arrowUpDown, size: 21),
                onPressed: () => setState(() => _isReordering = true),
              ),
            if (habits.archivedHabits.isNotEmpty || _showArchived)
              IconButton(
                tooltip: _showArchived
                    ? l10n.habitsShowActive
                    : l10n.habitsShowArchived,
                icon: Icon(
                  _showArchived
                      ? LucideIcons.package
                      : LucideIcons.archive,
                  size: 20,
                ),
                onPressed: () => setState(() {
                  _showArchived = !_showArchived;
                  _isReordering = false;
                }),
              ),
          ],
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: effectiveReordering
          ? null
          : FloatingActionButton(
              tooltip: l10n.habitNewTitle,
              onPressed: () => _openEditor(habits),
              child: const Icon(LucideIcons.plus, size: 24),
            ),
      body: effectiveReordering
          ? _buildReorderBody(habits)
          : ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 96,
              ),
              children: [
                if (!_showArchived) ...[
                  // 7-day interactive date strip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    decoration: shape.cardDecoration(palette),
                    child: Row(
                      children: [
                        for (final day in centeredDays)
                          Expanded(
                            child: Builder(
                              builder: (_) {
                                final selected =
                                    _isSameDay(day, _selectedDate);
                                final isDayToday = _isSameDay(day, today);
                                final isFuture = day.isAfter(today);
                                final scheduled = habits.habitsForDate(day);
                                final done = habits.completedCountForDate(day);
                                final allDone = scheduled.isNotEmpty &&
                                    done >= scheduled.length;
                                final label =
                                    DateFormat('E', locale).format(day);
                                final shortLabel = label.length > 2
                                    ? label.substring(0, 2)
                                    : label;

                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 2),
                                  child: InkWell(
                                    borderRadius:
                                        BorderRadius.circular(shape.chipRadius),
                                    onTap: () =>
                                        setState(() => _selectedDate = day),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: selected
                                            ? palette.accent
                                            : isDayToday
                                                ? palette.accent
                                                    .withValues(alpha: 0.12)
                                                : Colors.transparent,
                                        borderRadius: BorderRadius.circular(
                                          shape.chipRadius,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            shortLabel,
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w500,
                                              color: selected
                                                  ? palette.onAccent
                                                      .withValues(alpha: 0.85)
                                                  : palette.textMuted,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${day.day}',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight:
                                                  selected || isDayToday
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                              color: selected
                                                  ? palette.onAccent
                                                  : isFuture
                                                      ? palette.textMuted
                                                      : palette.textPrimary,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Container(
                                            width: 4,
                                            height: 4,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: allDone
                                                  ? (selected
                                                      ? palette.onAccent
                                                      : palette.success)
                                                  : done > 0
                                                      ? (selected
                                                          ? palette.onAccent
                                                              .withValues(
                                                                  alpha: 0.7)
                                                          : palette.accent)
                                                      : Colors.transparent,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: shape.cardDecoration(palette),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                isTodaySelected
                                    ? l10n.habitsTodayProgressTitle
                                    : l10n.habitsSelectedDayProgressTitle(
                                        DateFormat('EEE, d MMM', locale)
                                            .format(_selectedDate),
                                      ),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            if (!isTodaySelected) ...[
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () =>
                                    setState(() => _selectedDate = today),
                                child: Text(
                                  l10n.habitsBackToToday,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                            Text(
                              l10n.habitsProgressCount(
                                doneForDate,
                                totalScheduledAll,
                              ),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.accent,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: palette.surfaceSubtle,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(palette.accent),
                          ),
                        ),
                        if (habits.activeHabits.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _SummaryPill(
                                label: l10n.habitsSummary7d(
                                  (habits.globalCompletionRate(
                                            days: 7,
                                            referenceDate: _selectedDate,
                                          ) *
                                          100)
                                      .round(),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SummaryPill(
                                label: l10n.habitsSummary30d(
                                  (habits.globalCompletionRate(
                                            days: 30,
                                            referenceDate: _selectedDate,
                                          ) *
                                          100)
                                      .round(),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (categories.isNotEmpty) ...[
                    SizedBox(
                      height: 36,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ChoiceChip(
                            label: Text(
                              l10n.habitsCategoryAll,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: activeCategory == null,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = null),
                          ),
                          for (final cat in categories) ...[
                            const SizedBox(width: 8),
                            ChoiceChip(
                              label: Text(
                                cat,
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: activeCategory == cat,
                              onSelected: (sel) => setState(
                                () => _selectedCategory = sel ? cat : null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      l10n.habitsArchivedBanner,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
                if (_showArchived) ...[
                  if (habits.archivedHabits.isEmpty)
                    _buildEmptyState(habits, isArchived: true)
                  else
                    for (var i = 0; i < habits.archivedHabits.length; i++) ...[
                      if (i > 0) const SizedBox(height: 10),
                      _HabitCard(
                        habit: habits.archivedHabits[i],
                        controller: habits,
                        date: _selectedDate,
                        isArchivedView: true,
                        onEdit: () => HabitDetailScreen.open(
                          context,
                          habitId: habits.archivedHabits[i].id,
                          initialDate: _selectedDate,
                        ),
                      ),
                    ],
                ] else if (habits.activeHabits.isEmpty) ...[
                  _buildEmptyState(habits, isArchived: false),
                ] else ...[
                  if (_isSameDay(_selectedDate, today))
                    Builder(
                      builder: (_) {
                        final coachInsight = habits.coachReport.insights
                            .where(
                              (i) => !_dismissedCoachKeys.contains(
                                '${i.habit.id}_${i.kind.name}',
                              ),
                            )
                            .firstOrNull;
                        if (coachInsight == null) {
                          return const SizedBox.shrink();
                        }
                        final key =
                            '${coachInsight.habit.id}_${coachInsight.kind.name}';
                        return HabitCoachBanner(
                          insight: coachInsight,
                          onCheckIn: () => _handleSwipeComplete(
                            habits,
                            coachInsight.habit,
                            today,
                          ),
                          onStartFocus: () => FocusScreen.open(
                            context,
                            habitId: coachInsight.habit.id,
                            habitTitle: coachInsight.habit.title,
                            durationMinutes:
                                coachInsight.habit.focusDurationMinutes,
                          ),
                          onMoveSlot: (slot) async {
                            await habits.updateHabit(
                              coachInsight.habit.copyWith(timeOfDay: slot),
                            );
                            if (!context.mounted) return;
                            AppFeedback.showSuccess(
                              context,
                              l10n.coachHabitSlotMovedSnackbar(
                                coachInsight.habit.title,
                                _timeOfDayLabel(l10n, slot),
                              ),
                            );
                          },
                          onDismiss: () =>
                              setState(() => _dismissedCoachKeys.add(key)),
                        );
                      },
                    ),
                  ..._buildScheduledSectionWidgets(habits, scheduledForDate),
                  if (restDayForDate.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    InkWell(
                      borderRadius: BorderRadius.circular(shape.chipRadius),
                      onTap: () => setState(
                        () => _showRestDayHabits = !_showRestDayHabits,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.moon,
                              size: 15,
                              color: palette.textMuted,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n.habitsRestDaySectionTitle(
                                restDayForDate.length,
                              ),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: palette.textMuted,
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              _showRestDayHabits
                                  ? LucideIcons.chevronUp
                                  : LucideIcons.chevronDown,
                              size: 18,
                              color: palette.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_showRestDayHabits) ...[
                      const SizedBox(height: 6),
                      for (var i = 0; i < restDayForDate.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildSwipeableHabitCard(
                          habit: restDayForDate[i],
                          controller: habits,
                          date: _selectedDate,
                          isRestDay: true,
                        ),
                      ],
                    ],
                  ],
                ],
              ],
            ),
    );
  }

  Widget _buildEmptyState(
    HabitsController habits, {
    required bool isArchived,
  }) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
      decoration: shape.cardDecoration(palette),
      child: Column(
        children: [
          Icon(
            LucideIcons.repeat,
            size: 40,
            color: palette.textMuted,
          ),
          const SizedBox(height: 12),
          Text(
            isArchived ? l10n.habitsEmptyArchived : l10n.habitsEmptyTitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          if (!isArchived) ...[
            const SizedBox(height: 6),
            Text(
              l10n.habitsEmptySubtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => _openEditor(habits),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(l10n.habitNewTitle),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryPill extends StatelessWidget {
  const _SummaryPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.controller,
    required this.date,
    required this.isArchivedView,
    this.isRestDay = false,
    required this.onEdit,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime date;
  final bool isArchivedView;
  final bool isRestDay;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;
    final isDone = controller.isCompletedOn(habit.id, date);
    final isSkipped = controller.isSkippedOn(habit.id, date);
    final count = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final streak = controller.currentStreak(habit.id, referenceDate: date);
    final weeklyDone = habit.frequency == HabitFrequency.weeklyTarget
        ? controller.weeklyCompletedCount(habit.id, referenceDate: date)
        : 0;
    final last7 = controller.last7DaysCompletion(
      habit.id,
      referenceDate: date,
    );

    return Opacity(
      opacity: isRestDay && !isDone ? 0.68 : 1.0,
      child: Container(
        decoration: shape.cardDecoration(palette),
        child: Material(
          color: Colors.transparent,
          shape: shape.outlinedBorder(shape.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onEdit,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: habitColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(shape.chipRadius),
                        ),
                        child: Icon(habit.icon, size: 20, color: habitColor),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                if (streak > 0) ...[
                                  Icon(
                                    LucideIcons.flame,
                                    size: 13,
                                    color: habitColor,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    habit.frequency ==
                                            HabitFrequency.weeklyTarget
                                        ? l10n.habitsStreakWeeks(streak)
                                        : l10n.habitsStreakDays(streak),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: habitColor,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (habit.frequency ==
                                    HabitFrequency.weeklyTarget) ...[
                                  Text(
                                    '$weeklyDone/${habit.safeWeeklyTarget} wk',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (habit.reminderTime != null) ...[
                                  Icon(
                                    LucideIcons.alarmClock,
                                    size: 12,
                                    color: palette.textMuted,
                                  ),
                                  const SizedBox(width: 2),
                                  Text(
                                    habit.reminderTime!,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      color: palette.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (isRestDay && !isDone) ...[
                                  Text(
                                    l10n.habitsRestDayBadge,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.textMuted,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (isSkipped) ...[
                                  Text(
                                    l10n.habitSkippedBadge,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.warning,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (habit.isQuitHabit) ...[
                                  Text(
                                    l10n.habitQuitBadge,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.warning,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                if (target > 1)
                                  Text(
                                    habit.hasUnit
                                        ? '$count/${habit.formatValue(target)}'
                                        : '$count/$target',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      fontSize: 11.5,
                                      color: palette.textMuted,
                                    ),
                                  )
                                else if (habit.description.isNotEmpty)
                                  Expanded(
                                    child: Text(
                                      habit.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontSize: 11.5,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (!isArchivedView) ...[
                        if (habit.hasFocusTimer) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l10n.habitStartFocusTooltip(
                              habit.focusDurationMinutes,
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => FocusScreen.open(
                                context,
                                habitId: habit.id,
                                habitTitle: habit.title,
                                durationMinutes: habit.focusDurationMinutes,
                              ),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: palette.accent.withValues(alpha: 0.12),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.timer,
                                  size: 16,
                                  color: palette.accent,
                                ),
                              ),
                            ),
                          ),
                        ],
                        if (target > 1 && count > 0) ...[
                          const SizedBox(width: 6),
                          Tooltip(
                            message: l10n.habitsDecrementTooltip,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () =>
                                  controller.decrementHabit(habit.id, date),
                              child: Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: palette.surfaceSubtle,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: palette.hairline,
                                    width: 1.2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.minus,
                                  size: 16,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 8),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () async {
                            final wasDone =
                                controller.isCompletedOn(habit.id, date);
                            await controller.toggleOrIncrementHabit(
                              habit.id,
                              date,
                            );
                            if (!context.mounted) return;
                            final nowDone =
                                controller.isCompletedOn(habit.id, date);
                            if (!wasDone && nowDone) {
                              final milestone = controller.milestoneFor(
                                habit.id,
                                referenceDate: date,
                              );
                              if (milestone != null) {
                                await HabitMilestoneDialog.show(
                                  context,
                                  habit: habit,
                                  streak: milestone,
                                );
                              }
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: isDone
                                  ? habitColor
                                  : palette.surfaceSubtle,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDone ? habitColor : palette.hairline,
                                width: 1.5,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: isDone
                                ? const Icon(
                                    LucideIcons.check,
                                    size: 18,
                                    color: Colors.white,
                                  )
                                : target > 1 && count > 0
                                    ? Text(
                                        count >= 1000
                                            ? '${(count / 1000).toStringAsFixed(1)}k'
                                            : '$count',
                                        style: TextStyle(
                                          fontSize: count >= 100 ? 10 : 12,
                                          fontWeight: FontWeight.w700,
                                          color: habitColor,
                                        ),
                                      )
                                    : Icon(
                                        LucideIcons.plus,
                                        size: 18,
                                        color: palette.textSecondary,
                                      ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (var i = 0; i < last7.length; i++) ...[
                        if (i > 0) const SizedBox(width: 5),
                        Expanded(
                          child: Container(
                            height: 6,
                            decoration: BoxDecoration(
                              color: last7[i]
                                  ? habitColor
                                  : palette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
