import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../models/task_item_model.dart';
import '../../providers/tasks_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../task_editor_sheet.dart';
import '../themed_checkmark.dart';

/// Displays Todos scheduled for [selectedDate] on Beranda (stacked above Habits).
class DashboardTodosSection extends StatelessWidget {
  const DashboardTodosSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  static const int _maxVisible = 5;

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<TaskItemModel> _tasksForDay(List<TaskItemModel> all, DateTime day) {
    final today = DateTime.now();
    final isToday = _isSameDay(day, today);
    final matching = all.where((t) => t.isVisibleOnDate(day)).toList();

    final usedFallback = matching.isEmpty && isToday;
    final result = usedFallback
        ? all.where((t) => !t.isCompleted && t.due == null).toList()
        : matching;

    result.sort((a, b) {
      if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
      if (isToday && a.isOverdue != b.isOverdue) return a.isOverdue ? -1 : 1;
      return b.priority.index.compareTo(a.priority.index);
    });
    return result;
  }

  Future<void> _editTask(
    BuildContext context,
    TasksController controller,
    TaskItemModel existing,
  ) async {
    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: existing.taskListId,
      existingTask: existing,
    );
    if (result == null) return;
    final updated = existing.copyWith(
      title: result.title,
      notes: result.notes,
      priority: result.priority,
      due: result.due,
      clearDue: result.due == null,
      dueTime: result.dueTime,
      clearDueTime: result.due == null || result.dueTime == null,
      repeatDays: result.repeatDays,
      recurrence: result.recurrence,
      clearRecurrence: result.recurrence == null,
      isStarred: result.isStarred,
      remindBeforeMinutes: result.remindBeforeMinutes,
    );
    if (result.taskListId != existing.taskListId) {
      await controller.moveTaskToList(
        existing,
        targetListId: result.taskListId,
        updatedValues: updated,
      );
    } else {
      await controller.updateTask(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final tasks = context.watch<TasksController>();

    final dayTasks = _tasksForDay(tasks.allTasks, selectedDate);
    final pendingCount = dayTasks.where((t) => !t.isCompleted).length;
    final shown = dayTasks.take(_maxVisible).toList();
    final remaining = dayTasks.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.navTodo,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            if (pendingCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$pendingCount',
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
              onPressed: () => MainShell.switchToTab(context, AppNavTab.todo),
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
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 20,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline_rounded,
                        size: 20,
                        color: palette.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.dashboardNoTodos,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 46,
                          color: palette.hairline,
                        ),
                      _CompactTodoRow(
                        task: shown[i],
                        onToggle: () => tasks.toggleTaskCompletion(shown[i]),
                        onTap: () => _editTask(context, tasks, shown[i]),
                      ),
                    ],
                    if (remaining > 0) ...[
                      Divider(height: 1, color: palette.hairline),
                      InkWell(
                        onTap: () =>
                            MainShell.switchToTab(context, AppNavTab.todo),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Center(
                            child: Text(
                              l10n.dashboardMoreItems(remaining),
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: palette.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _CompactTodoRow extends StatelessWidget {
  const _CompactTodoRow({
    required this.task,
    required this.onToggle,
    required this.onTap,
  });

  final TaskItemModel task;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final isDone = task.isCompleted;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        child: Row(
          children: [
            GestureDetector(
              onTap: onToggle,
              behavior: HitTestBehavior.opaque,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ThemedCheckmark(
                  checked: isDone,
                  checkShape: context.shape.checkShape,
                  ringColor: palette.textMuted,
                  fillColor: palette.accent,
                ),
              ),
            ),
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isDone ? palette.textMuted : palette.textPrimary,
                  decoration: isDone ? TextDecoration.lineThrough : null,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (task.dueTime != null && task.dueTime!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                task.dueTime!,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: task.isOverdue && !isDone
                      ? theme.colorScheme.error
                      : palette.textMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
