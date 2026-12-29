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

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      context.read<HabitsController>().initializeIfNeeded(userId: uid);
    });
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habits = context.watch<HabitsController>();

    final today = DateTime.now();
    final todayHabits = habits.habitsForDate(today);
    final todayDone = habits.completedCountForDate(today);
    final progress = todayHabits.isEmpty
        ? 0.0
        : (todayDone / todayHabits.length).clamp(0.0, 1.0);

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
                          l10n.habitsTodayProgressTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      Text(
                        l10n.habitsProgressCount(todayDone, todayHabits.length),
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
                date: today,
                isArchivedView: _showArchived,
                onEdit: () => _openEditor(habits, existing: displayedHabits[i]),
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
    final count = controller.completedCountFor(habit.id, date);
    final target = habit.safeTargetCount;
    final streak = controller.currentStreak(habit.id, referenceDate: date);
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
