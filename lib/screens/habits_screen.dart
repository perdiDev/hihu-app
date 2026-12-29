import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../providers/habits_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/habit_editor_sheet.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  bool _showArchived = false;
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
          title: l10n.habitDeleteConfirmTitle,
          message: l10n.habitDeleteConfirmMessage(existing.title),
          confirmLabel: l10n.commonDelete,
          isDestructive: true,
        );
        if (confirmed) {
          await controller.deleteHabit(existing.id);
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
          frequency: result.frequency,
          targetDays: result.targetDays,
          targetCount: result.targetCount,
          weeklyTarget: result.weeklyTarget,
          reminderTime: result.reminderTime,
          clearReminderTime: result.reminderTime == null,
        ),
      );
      return;
    }

    await controller.createHabit(
      title: result.title,
      description: result.description,
      iconKey: result.iconKey,
      colorHex: result.colorHex,
      frequency: result.frequency,
      targetDays: result.targetDays,
      targetCount: result.targetCount,
      weeklyTarget: result.weeklyTarget,
      reminderTime: result.reminderTime,
    );
  }

  Future<void> _showHeatmapSheet(
    HabitsController controller,
    HabitModel habit,
    DateTime today,
  ) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final habitColor = habit.color;
    final firstOfMonth = DateTime(today.year, today.month, 1);
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1;
    final best = controller.bestStreak(habit.id);
    final current = controller.currentStreak(habit.id, referenceDate: today);
    final isSkippedToday = controller.isSkippedOn(habit.id, today);

    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(habit.icon, color: habitColor, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      habit.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _openEditor(controller, existing: habit);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(l10n.habitEditTitle),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 12,
                children: [
                  Text(
                    l10n.habitsStreakDays(current),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: habitColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    l10n.habitBestStreakLabel(best),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                ),
                itemCount: leadingBlanks + daysInMonth,
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox.shrink();
                  final dayNum = idx - leadingBlanks + 1;
                  final cellDate = DateTime(today.year, today.month, dayNum);
                  final done = controller.isCompletedOn(habit.id, cellDate);
                  final skipped = controller.isSkippedOn(habit.id, cellDate);
                  final isToday = dayNum == today.day;
                  return Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: done
                          ? habitColor
                          : skipped
                              ? palette.warning.withValues(alpha: 0.25)
                              : palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: isToday
                          ? Border.all(color: palette.textPrimary, width: 1.5)
                          : null,
                    ),
                    child: Text(
                      '$dayNum',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: done
                            ? Colors.white
                            : skipped
                                ? palette.warning
                                : palette.textSecondary,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await controller.toggleSkipDay(habit.id, today);
                    if (ctx.mounted) Navigator.of(ctx).pop();
                  },
                  icon: const Icon(Icons.ac_unit_rounded, size: 16),
                  label: Text(
                    isSkippedToday
                        ? l10n.habitUnskipToday
                        : l10n.habitSkipToday,
                  ),
                ),
              ),
            ],
          ),
        );
      },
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
    final last7Days = List<DateTime>.generate(
      7,
      (i) => DateTime(today.year, today.month, today.day - (6 - i)),
    );
    final activeHabitsForDate = habits.habitsForDate(_selectedDate);
    final doneForDate = habits.completedCountForDate(_selectedDate);
    final progress = activeHabitsForDate.isEmpty
        ? 0.0
        : (doneForDate / activeHabitsForDate.length).clamp(0.0, 1.0);

    final displayedHabits =
        _showArchived ? habits.archivedHabits : habits.activeHabits;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.habitsTitle),
        actions: [
          if (habits.archivedHabits.isNotEmpty || _showArchived)
            IconButton(
              tooltip:
                  _showArchived ? l10n.habitsShowActive : l10n.habitsShowArchived,
              icon: Icon(
                _showArchived
                    ? Icons.inventory_2_rounded
                    : Icons.archive_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _showArchived = !_showArchived),
            ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.habitNewTitle,
        onPressed: () => _openEditor(habits),
        child: const Icon(Icons.add_rounded, size: 24),
      ),
      body: ListView(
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
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: shape.cardDecoration(palette),
              child: Row(
                children: [
                  for (final day in last7Days)
                    Expanded(
                      child: Builder(
                        builder: (_) {
                          final selected = _isSameDay(day, _selectedDate);
                          final isDayToday = _isSameDay(day, today);
                          final scheduled = habits.habitsForDate(day);
                          final done = habits.completedCountForDate(day);
                          final allDone =
                              scheduled.isNotEmpty && done >= scheduled.length;
                          final label = DateFormat('E', locale).format(day);
                          final shortLabel = label.length > 2
                              ? label.substring(0, 2)
                              : label;

                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: InkWell(
                              borderRadius:
                                  BorderRadius.circular(shape.chipRadius),
                              onTap: () =>
                                  setState(() => _selectedDate = day),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 7),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.accent
                                      : isDayToday
                                          ? palette.accent
                                              .withValues(alpha: 0.12)
                                          : Colors.transparent,
                                  borderRadius:
                                      BorderRadius.circular(shape.chipRadius),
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
                                        fontWeight: selected || isDayToday
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: selected
                                            ? palette.onAccent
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
                                                        .withValues(alpha: 0.7)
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
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
                          activeHabitsForDate.length,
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
                      valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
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
          if (displayedHabits.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
              decoration: shape.cardDecoration(palette),
              child: Column(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    size: 40,
                    color: palette.textMuted,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _showArchived
                        ? l10n.habitsEmptyArchived
                        : l10n.habitsEmptyTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (!_showArchived) ...[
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
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(l10n.habitNewTitle),
                    ),
                  ],
                ],
              ),
            )
          else
            for (var i = 0; i < displayedHabits.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _HabitCard(
                habit: displayedHabits[i],
                controller: habits,
                date: _selectedDate,
                isArchivedView: _showArchived,
                onEdit: () => _showHeatmapSheet(
                  habits,
                  displayedHabits[i],
                  _selectedDate,
                ),
              ),
            ],
        ],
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
    required this.onEdit,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime date;
  final bool isArchivedView;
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

    return Container(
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
                                  Icons.local_fire_department_rounded,
                                  size: 13,
                                  color: habitColor,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  l10n.habitsStreakDays(streak),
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
                                  Icons.alarm_rounded,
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
                              if (target > 1)
                                Text(
                                  '$count/$target',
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
                                    style: theme.textTheme.bodySmall?.copyWith(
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
                      const SizedBox(width: 8),
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => controller.toggleOrIncrementHabit(
                          habit.id,
                          date,
                        ),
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
                                  Icons.check_rounded,
                                  size: 18,
                                  color: Colors.white,
                                )
                              : target > 1 && count > 0
                                  ? Text(
                                      '$count',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: habitColor,
                                      ),
                                    )
                                  : Icon(
                                      Icons.add_rounded,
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
    );
  }
}
