import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/habits_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../habit_editor_sheet.dart';

/// Displays scheduled Habits for [selectedDate] on Beranda (stacked below Todos).
class DashboardHabitsSection extends StatelessWidget {
  const DashboardHabitsSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  Future<void> _createHabit(
    BuildContext context,
    HabitsController controller,
  ) async {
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habits = context.watch<HabitsController>();

    final scheduled = habits.habitsForDate(selectedDate);
    final doneCount = habits.completedCountForDate(selectedDate);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.navHabits,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            if (scheduled.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$doneCount/${scheduled.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
              ),
            ],
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () => MainShell.switchToTab(context, AppNavTab.habits),
              child: Text(
                l10n.dashboardSeeAll,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: scheduled.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.repeat_rounded,
                        size: 20,
                        color: palette.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.dashboardNoHabits,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _createHabit(context, habits),
                        child: Text(
                          l10n.dashboardAddHabit,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < scheduled.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 52,
                          color: palette.hairline,
                        ),
                      _CompactHabitRow(
                        habit: scheduled[i],
                        controller: habits,
                        date: selectedDate,
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _CompactHabitRow extends StatelessWidget {
  const _CompactHabitRow({
    required this.habit,
    required this.controller,
    required this.date,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;
    final isDone = controller.isCompletedOn(habit.id, date);
    final count = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final streak = controller.currentStreak(habit.id, referenceDate: date);

    return InkWell(
      onTap: () => controller.toggleOrIncrementHabit(habit.id, date),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: habitColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(shape.chipRadius),
              ),
              child: Icon(habit.icon, size: 16, color: habitColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    habit.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: isDone ? palette.textMuted : palette.textPrimary,
                      decoration: isDone ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  if (streak > 0 || target > 1)
                    Row(
                      children: [
                        if (streak > 0) ...[
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 12,
                            color: habitColor,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            habit.frequency == HabitFrequency.weeklyTarget
                                ? l10n.habitsStreakWeeks(streak)
                                : l10n.habitsStreakDays(streak),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: habitColor,
                            ),
                          ),
                        ],
                        if (streak > 0 && target > 1) const SizedBox(width: 8),
                        if (target > 1)
                          Text(
                            '$count/$target',
                            style: TextStyle(
                              fontSize: 11,
                              color: palette.textMuted,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: isDone ? habitColor : palette.surfaceSubtle,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDone ? habitColor : palette.hairline,
                  width: 1.4,
                ),
              ),
              alignment: Alignment.center,
              child: isDone
                  ? const Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    )
                  : target > 1 && count > 0
                      ? Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: habitColor,
                          ),
                        )
                      : Icon(
                          Icons.add_rounded,
                          size: 15,
                          color: palette.textSecondary,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
