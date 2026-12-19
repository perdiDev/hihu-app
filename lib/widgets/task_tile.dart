import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';

class TaskTile extends StatefulWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleSubtask,
    required this.onAddSubtask,
    required this.onDeleteSubtask,
    this.compact = false,
  });

  final TaskItemModel task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<TaskItemModel> onToggleSubtask;
  final ValueChanged<String> onAddSubtask;
  final ValueChanged<TaskItemModel> onDeleteSubtask;
  final bool compact;

  @override
  State<TaskTile> createState() => _TaskTileState();
}

class _TaskTileState extends State<TaskTile> {
  bool _expanded = false;
  bool _addingSubtask = false;
  final TextEditingController _subtaskController = TextEditingController();

  @override
  void dispose() {
    _subtaskController.dispose();
    super.dispose();
  }

  void _submitSubtask() {
    final text = _subtaskController.text.trim();
    if (text.isEmpty) return;
    widget.onAddSubtask(text);
    _subtaskController.clear();
    setState(() => _addingSubtask = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final task = widget.task;
    final hasSubtasks = task.subtasks.isNotEmpty;

    return Dismissible(
      key: ValueKey('task_${task.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      onDismissed: (_) => widget.onDelete(),
      child: Card(
        margin: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: widget.compact ? 2.5 : 4,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: widget.onEdit,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 8,
              vertical: widget.compact ? 4 : 8,
            ),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Priority accent bar
                    if (task.priority != TaskPriority.none)
                      Container(
                        width: 3,
                        height: 32,
                        margin: const EdgeInsets.only(top: 6, right: 2),
                        decoration: BoxDecoration(
                          color: task.priority.color,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    Checkbox(
                      value: task.isCompleted,
                      shape: const CircleBorder(),
                      activeColor: task.priority != TaskPriority.none
                          ? task.priority.color
                          : theme.colorScheme.primary,
                      onChanged: (_) => widget.onToggle(),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              task.title,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontSize: widget.compact ? 14 : 15,
                                fontWeight: FontWeight.w500,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: task.isCompleted
                                    ? theme.colorScheme.onSurfaceVariant
                                    : theme.colorScheme.onSurface,
                              ),
                            ),
                            if (!widget.compact && task.notes.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                task.notes,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            if (task.due != null ||
                                task.priority != TaskPriority.none ||
                                hasSubtasks) ...[
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  if (task.due != null)
                                    _MetaChip(
                                      icon: Icons.event_rounded,
                                      label: _formatDue(task),
                                      color: task.isOverdue
                                          ? theme.colorScheme.error
                                          : task.isDueToday
                                              ? theme.colorScheme.primary
                                              : theme
                                                  .colorScheme.onSurfaceVariant,
                                    ),
                                  if (task.priority != TaskPriority.none)
                                    _MetaChip(
                                      icon: Icons.flag_rounded,
                                      label: task.priority.label,
                                      color: task.priority.color,
                                    ),
                                  if (hasSubtasks)
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(
                                        () => _expanded = !_expanded,
                                      ),
                                      child: _MetaChip(
                                        icon: Icons.checklist_rounded,
                                        label:
                                            '${task.completedSubtaskCount}/${task.subtasks.length}',
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: _expanded ? 'Collapse subtasks' : 'Subtasks',
                      icon: Icon(
                        _expanded
                            ? Icons.expand_less_rounded
                            : hasSubtasks
                                ? Icons.expand_more_rounded
                                : Icons.subdirectory_arrow_right_rounded,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      onPressed: () {
                        setState(() {
                          _expanded = !_expanded;
                          if (_expanded && !hasSubtasks) {
                            _addingSubtask = true;
                          }
                        });
                      },
                    ),
                  ],
                ),
                if (_expanded) ...[
                  const SizedBox(height: 4),
                  Padding(
                    padding: const EdgeInsets.only(left: 42, right: 8),
                    child: Column(
                      children: [
                        for (final sub in task.subtasks)
                          Row(
                            children: [
                              Checkbox(
                                value: sub.isCompleted,
                                visualDensity: VisualDensity.compact,
                                onChanged: (_) => widget.onToggleSubtask(sub),
                              ),
                              Expanded(
                                child: Text(
                                  sub.title,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    decoration: sub.isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: sub.isCompleted
                                        ? theme.colorScheme.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                onPressed: () => widget.onDeleteSubtask(sub),
                              ),
                            ],
                          ),
                        if (_addingSubtask)
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _subtaskController,
                                    autofocus: true,
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      hintText: 'New subtask...',
                                      border: OutlineInputBorder(),
                                    ),
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submitSubtask(),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                IconButton.filledTonal(
                                  onPressed: _submitSubtask,
                                  icon: const Icon(Icons.check_rounded, size: 18),
                                ),
                              ],
                            ),
                          )
                        else
                          Align(
                            alignment: Alignment.centerLeft,
                            child: TextButton.icon(
                              onPressed: () =>
                                  setState(() => _addingSubtask = true),
                              icon: const Icon(Icons.add_rounded, size: 16),
                              label: const Text('Add subtask'),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDue(TaskItemModel task) {
    final due = task.due!;
    if (task.isDueToday) return 'Today';
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    if (due.year == tomorrow.year &&
        due.month == tomorrow.month &&
        due.day == tomorrow.day) {
      return 'Tomorrow';
    }
    return DateFormat('d MMM').format(due);
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
