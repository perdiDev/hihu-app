import '../services/haptic_service.dart';
import '../utils/date_format_cache.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import 'horizontal_scroll_edge_fade.dart';
import 'task_status_badge.dart';

/// Horizontal 4-column Kanban board (`To Do`, `In Progress`, `Blocked`, `Done`)
/// with long-press drag & drop between columns.
class TaskKanbanBoard extends StatelessWidget {
  const TaskKanbanBoard({
    super.key,
    required this.todoTasks,
    required this.inProgressTasks,
    required this.blockedTasks,
    required this.doneTasks,
    required this.onChangeStatus,
    required this.onToggleTask,
    required this.onEditTask,
    required this.onAddTaskWithStatus,
  });

  final List<TaskItemModel> todoTasks;
  final List<TaskItemModel> inProgressTasks;
  final List<TaskItemModel> blockedTasks;
  final List<TaskItemModel> doneTasks;
  final void Function(TaskItemModel task, TaskStatus newStatus) onChangeStatus;
  final ValueChanged<TaskItemModel> onToggleTask;
  final ValueChanged<TaskItemModel> onEditTask;
  final ValueChanged<TaskStatus> onAddTaskWithStatus;

  List<TaskItemModel> _tasksFor(TaskStatus status) {
    switch (status) {
      case TaskStatus.todo:
        return todoTasks;
      case TaskStatus.inProgress:
        return inProgressTasks;
      case TaskStatus.blocked:
        return blockedTasks;
      case TaskStatus.done:
        return doneTasks;
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final columnWidth = (screenWidth * 0.76).clamp(248.0, 304.0);

    return HorizontalScrollEdgeFade(
      fadeWidth: 24,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        itemCount: TaskStatus.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final status = TaskStatus.values[index];
          final tasks = _tasksFor(status);
          return SizedBox(
            width: columnWidth,
            child: _KanbanColumn(
              status: status,
              tasks: tasks,
              cardWidth: columnWidth - 20,
              onChangeStatus: onChangeStatus,
              onToggleTask: onToggleTask,
              onEditTask: onEditTask,
              onAddTask: () => onAddTaskWithStatus(status),
            ),
          );
        },
      ),
    );
  }
}

class _KanbanColumn extends StatelessWidget {
  const _KanbanColumn({
    required this.status,
    required this.tasks,
    required this.cardWidth,
    required this.onChangeStatus,
    required this.onToggleTask,
    required this.onEditTask,
    required this.onAddTask,
  });

  final TaskStatus status;
  final List<TaskItemModel> tasks;
  final double cardWidth;
  final void Function(TaskItemModel task, TaskStatus newStatus) onChangeStatus;
  final ValueChanged<TaskItemModel> onToggleTask;
  final ValueChanged<TaskItemModel> onEditTask;
  final VoidCallback onAddTask;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final accent = status.color;

    return DragTarget<TaskItemModel>(
      onWillAcceptWithDetails: (details) =>
          details.data.effectiveStatus != status,
      onAcceptWithDetails: (details) {
        HapticService.action();
        onChangeStatus(details.data, status);
      },
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: shape.cardDecoration(
            palette,
            radiusOverride: shape.cardRadius.clamp(8, 18),
            colorOverride: isHovered
                ? accent.withValues(alpha: 0.08)
                : palette.surfaceSubtle.withValues(alpha: 0.72),
            borderColorOverride: isHovered
                ? accent.withValues(alpha: 0.65)
                : palette.hairline,
            showShadow: false,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Column header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 6, 8),
                child: Row(
                  children: [
                    Icon(status.icon, size: 16, color: accent),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        status.localizedLabel(l10n),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${tasks.length}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (status != TaskStatus.done) ...[
                      const SizedBox(width: 2),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          tooltip: l10n.homeBoardAddInColumn(
                            status.localizedLabel(l10n),
                          ),
                          icon: Icon(
                            LucideIcons.plus,
                            size: 18,
                            color: palette.textSecondary,
                          ),
                          onPressed: onAddTask,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Divider(height: 1, color: palette.hairline),
              Expanded(
                child: tasks.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isHovered
                                    ? LucideIcons.inbox
                                    : status.icon,
                                size: 22,
                                color: isHovered
                                    ? accent
                                    : palette.textMuted.withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isHovered
                                    ? l10n.homeBoardDropHere
                                    : l10n.homeBoardEmptyColumn,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isHovered
                                      ? accent
                                      : palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(10),
                        itemCount: tasks.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, idx) {
                          final task = tasks[idx];
                          final card = _KanbanTaskCard(
                            task: task,
                            onTap: () => onEditTask(task),
                            onToggle: () {
                              task.isCompleted
                                  ? HapticService.selection()
                                  : HapticService.completion();
                              onToggleTask(task);
                            },
                            onChangeStatus: (next) =>
                                onChangeStatus(task, next),
                          );
                          return LongPressDraggable<TaskItemModel>(
                            key: ValueKey('kanban_${status.name}_${task.id}'),
                            data: task,
                            delay: const Duration(milliseconds: 220),
                            onDragStarted: () => HapticService.action(),
                            feedback: Material(
                              color: Colors.transparent,
                              child: SizedBox(
                                width: cardWidth,
                                child: Transform.rotate(
                                  angle: 0.014,
                                  child: Opacity(
                                    opacity: 0.96,
                                    child: card,
                                  ),
                                ),
                              ),
                            ),
                            childWhenDragging: Opacity(
                              opacity: 0.30,
                              child: card,
                            ),
                            child: card,
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KanbanTaskCard extends StatelessWidget {
  const _KanbanTaskCard({
    required this.task,
    required this.onTap,
    required this.onToggle,
    required this.onChangeStatus,
  });

  final TaskItemModel task;
  final VoidCallback onTap;
  final VoidCallback onToggle;
  final ValueChanged<TaskStatus> onChangeStatus;

  String _formatDue(TaskItemModel task, AppLocalizations l10n) {
    if (task.due == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(task.due!.year, task.due!.month, task.due!.day);
    final diff = dueDay.difference(today).inDays;
    final datePart = switch (diff) {
      0 => l10n.commonToday,
      1 => l10n.commonTomorrow,
      -1 => l10n.commonYesterday,
      _ => DateFormatCache.format('d MMM', task.due!),
    };
    return task.hasDueTime ? '$datePart · ${task.dueTime}' : datePart;
  }

  Future<void> _pickStatus(BuildContext context) async {
    final picked = await showTaskStatusPickerSheet(
      context,
      currentStatus: task.effectiveStatus,
    );
    if (picked != null && picked != task.effectiveStatus) {
      onChangeStatus(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final isDone = task.isCompleted || task.isRecurringCompletedToday();
    final cleanNotes = LinkAndTagUtils.stripLinks(task.notes).trim();
    final hasSubtasks = task.subtasks.isNotEmpty;

    return Container(
      decoration: shape.cardDecoration(
        palette,
        radiusOverride: shape.cardRadius.clamp(6, 14),
        recessed: isDone,
      ),
      child: Material(
        color: Colors.transparent,
        shape: shape.outlinedBorder(shape.cardRadius.clamp(6, 14)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (task.priority != TaskPriority.none) ...[
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(top: 5, right: 6),
                        decoration: BoxDecoration(
                          color: task.priority.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    if (task.isStarred) ...[
                      const Padding(
                        padding: EdgeInsets.only(top: 2, right: 5),
                        child: Icon(
                          LucideIcons.star,
                          size: 13,
                          color: Color(0xFFF59E0B),
                        ),
                      ),
                    ],
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                          height: 1.3,
                          decoration:
                              isDone ? TextDecoration.lineThrough : null,
                          color: isDone
                              ? palette.textMuted
                              : palette.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(6),
                      onTap: () => _pickStatus(context),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          LucideIcons.arrowLeftRight,
                          size: 16,
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (cleanNotes.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    cleanNotes,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      color: palette.textSecondary,
                    ),
                  ),
                ],
                if (task.due != null || hasSubtasks || task.hasRepeat) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (task.due != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              task.hasDueTime && !isDone
                                  ? LucideIcons.alarmClock
                                  : LucideIcons.calendar,
                              size: 12,
                              color: isDone
                                  ? palette.textMuted
                                  : task.isOverdue
                                      ? palette.danger
                                      : task.isDueToday
                                          ? palette.accent
                                          : palette.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              _formatDue(task, l10n),
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                color: isDone
                                    ? palette.textMuted
                                    : task.isOverdue
                                        ? palette.danger
                                        : task.isDueToday
                                            ? palette.accent
                                            : palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      if (hasSubtasks)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.listChecks,
                              size: 12,
                              color: palette.textMuted,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${task.completedSubtaskCount}/${task.subtasks.length}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 11,
                                color: palette.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      if (task.hasRepeat)
                        Icon(
                          LucideIcons.repeat,
                          size: 12,
                          color: palette.textMuted,
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
