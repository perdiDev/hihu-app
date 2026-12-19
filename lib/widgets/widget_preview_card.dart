import 'package:flutter/material.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/widget_config.dart';

/// Live in-app preview of the Android Home Screen Widget.
class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.listTitle,
    required this.tasks,
    required this.config,
  });

  final String listTitle;
  final List<TaskItemModel> tasks;
  final WidgetConfig config;

  @override
  Widget build(BuildContext context) {
    final systemIsDark =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final isDark = switch (config.themePreference) {
      WidgetThemePreference.dark => true,
      WidgetThemePreference.light => false,
      WidgetThemePreference.system => systemIsDark,
    };

    final bgBase = isDark ? const Color(0xFF141820) : const Color(0xFFFFFFFF);
    final bgColor = bgBase.withValues(alpha: config.backgroundOpacity);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final dividerColor =
        isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.08);
    final accent = config.accentColor;

    final visibleTasks = (config.showCompleted
            ? tasks
            : tasks.where((t) => !t.isCompleted).toList())
        .take(config.compactMode ? 5 : 4)
        .toList();

    final displayTasks = visibleTasks.isNotEmpty
        ? visibleTasks
        : const [
            TaskItemModel(
              id: 'preview_1',
              taskListId: 'preview',
              title: 'Review sprint backlog',
              priority: TaskPriority.high,
            ),
            TaskItemModel(
              id: 'preview_2',
              taskListId: 'preview',
              title: 'Pay electricity bill',
              priority: TaskPriority.medium,
            ),
            TaskItemModel(
              id: 'preview_3',
              taskListId: 'preview',
              title: 'Buy coffee beans',
              priority: TaskPriority.low,
            ),
          ];

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF2B3554), Color(0xFF1B2234)]
              : const [Color(0xFFDCE7FF), Color(0xFFF1F5F9)],
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: dividerColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: EdgeInsets.all(config.compactMode ? 12 : 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    listTitle,
                    style: TextStyle(
                      color: textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: config.compactMode ? 13 : 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(Icons.refresh_rounded, size: 17, color: textSecondary),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: dividerColor),
            const SizedBox(height: 6),
            for (final task in displayTasks)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: config.compactMode ? 3.5 : 6,
                ),
                child: Row(
                  children: [
                    Icon(
                      task.isCompleted
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: config.compactMode ? 16 : 19,
                      color: task.isCompleted ? accent : textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        task.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: task.isCompleted ? textSecondary : textPrimary,
                          fontSize: config.compactMode ? 12 : 13.5,
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                    ),
                    if (config.showPriority &&
                        task.priority != TaskPriority.none)
                      Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(left: 6),
                        decoration: BoxDecoration(
                          color: task.priority.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (config.showDueDate && task.due != null) ...[
                      const SizedBox(width: 6),
                      Text(
                        task.isDueToday ? 'Today' : '${task.due!.day}/${task.due!.month}',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: task.isOverdue
                              ? const Color(0xFFEF4444)
                              : textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
