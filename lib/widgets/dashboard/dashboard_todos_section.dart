import '../../services/haptic_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../models/task_item_model.dart';
import '../../models/task_priority.dart';
import '../../providers/tasks_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../task_editor_sheet.dart';
import '../themed_checkmark.dart';
import 'dashboard_section_header.dart';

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

  Future<void> _createTask(
    BuildContext context,
    TasksController controller,
  ) async {
    final activeId = controller.activeListId;
    if (activeId == null || controller.taskLists.isEmpty) return;

    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: activeId,
      initialDue: selectedDate,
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
      deleteAnchorDate: selectedDate,
    );
    if (result == null || !context.mounted) return;
    await TaskEditorSheet.applyExistingResult(
      context,
      controller,
      existing: existing,
      result: result,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final tasks = context.watch<TasksController>();

    final dayTasks = _tasksForDay(tasks.allTasks, selectedDate);
    final pendingCount = dayTasks.where((t) => !t.isCompleted).length;
    final allDone = dayTasks.isNotEmpty && pendingCount == 0;
    final shown = dayTasks.take(_maxVisible).toList();
    final remaining = dayTasks.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.circleCheck,
          title: l10n.navTodo,
          badgeText: dayTasks.isNotEmpty
              ? (allDone ? '${dayTasks.length}/${dayTasks.length}' : '$pendingCount')
              : null,
          badgeHighlight: allDone,
          onAdd: tasks.taskLists.isNotEmpty
              ? () => _createTask(context, tasks)
              : null,
          addTooltip: l10n.dashboardNewTodoTooltip,
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => MainShell.switchToTab(context, AppNavTab.todo),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: shown.isEmpty
              ? DashboardEmptyState(
                  icon: LucideIcons.circleCheck,
                  message: l10n.dashboardNoTodos,
                  actionLabel: tasks.taskLists.isNotEmpty
                      ? l10n.dashboardNewTodoTooltip
                      : null,
                  onAction: tasks.taskLists.isNotEmpty
                      ? () => _createTask(context, tasks)
                      : null,
                )
              : Column(
                  children: [
                    for (var i = 0; i < shown.length; i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 46,
                          endIndent: 14,
                          color: palette.hairline,
                        ),
                      _CompactTodoRow(
                        task: shown[i],
                        onToggle: () {
                          HapticService.completion();
                          tasks.toggleTaskCompletion(shown[i]);
                        },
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
    final shape = context.shape;
    final theme = Theme.of(context);
    final isDone = task.isCompleted;
    final hasPriority = !isDone && task.priority != TaskPriority.none;
    final isOverdue = !isDone && task.isOverdue;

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
                  checkShape: shape.checkShape,
                  ringColor: hasPriority ? task.priority.color : palette.textMuted,
                  fillColor: palette.accent,
                ),
              ),
            ),
            Expanded(
              child: Row(
                children: [
                  if (task.isStarred && !isDone) ...[
                    Icon(
                      LucideIcons.star,
                      size: 14,
                      color: palette.warning,
                    ),
                    const SizedBox(width: 5),
                  ],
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
                ],
              ),
            ),
            if (task.dueTime != null && task.dueTime!.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: isOverdue
                      ? palette.dangerSurface
                      : palette.surfaceSubtle,
                  borderRadius:
                      BorderRadius.circular(shape.chipRadius.clamp(6, 10)),
                ),
                child: Text(
                  task.dueTime!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOverdue ? palette.danger : palette.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ] else if (isOverdue) ...[
              const SizedBox(width: 8),
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.danger,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
