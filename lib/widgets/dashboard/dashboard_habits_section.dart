import '../../services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/habit_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/habits_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../habit_editor_sheet.dart';
import 'dashboard_section_header.dart';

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
      startDate: result.startDate,
      endMode: result.endMode,
      endDate: result.endDate,
      endRepetitions: result.endRepetitions,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final habits = context.watch<HabitsController>();

    final scheduled = habits.habitsForDate(selectedDate);
    final doneCount = habits.completedCountForDate(selectedDate);
    final allDone = scheduled.isNotEmpty && doneCount == scheduled.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.repeat,
          title: l10n.navHabits,
          badgeText:
              scheduled.isNotEmpty ? '$doneCount/${scheduled.length}' : null,
          badgeHighlight: allDone,
          onAdd: () => _createHabit(context, habits),
          addTooltip: l10n.dashboardAddHabit,
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => MainShell.switchToTab(context, AppNavTab.habits),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: scheduled.isEmpty
              ? DashboardEmptyState(
                  icon: LucideIcons.repeat,
                  message: l10n.dashboardNoHabits,
                  actionLabel: l10n.dashboardAddHabit,
                  onAction: () => _createHabit(context, habits),
                )
              : Column(
                  children: [
                    for (var i = 0; i < scheduled.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 54,
                          endIndent: 14,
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
    final ratio = target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;

    return InkWell(
      onTap: () {
        HapticService.completion();
        controller.toggleOrIncrementHabit(habit.id, date);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: habitColor.withValues(alpha: 0.14),
                borderRadius:
                    BorderRadius.circular(shape.chipRadius.clamp(8, 12)),
              ),
              child: Icon(habit.icon, size: 17, color: habitColor),
            ),
            const SizedBox(width: 11),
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
                  if (streak > 0 || target > 1) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (streak > 0) ...[
                          Icon(
                            LucideIcons.flame,
                            size: 12.5,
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
                        if (target > 1) ...[
                          Text(
                            '$count/$target',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 44,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 4,
                                backgroundColor: palette.surfaceSubtle,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(habitColor),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 28,
              height: 28,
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
                      LucideIcons.check,
                      size: 16,
                      color: Colors.white,
                    )
                  : target > 1 && count > 0
                      ? Text(
                          '$count',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: habitColor,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                        )
                      : Icon(
                          LucideIcons.plus,
                          size: 16,
                          color: palette.textSecondary,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
