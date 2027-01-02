import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import 'entity_links_bar.dart';
import 'task_status_badge.dart';
import 'theme_shape_art.dart';
import 'themed_checkmark.dart';

class TaskTile extends StatefulWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
    this.confirmDelete,
    required this.onToggleSubtask,
    required this.onAddSubtask,
    required this.onDeleteSubtask,
    this.onStatusChanged,
    this.compact = false,
    this.dragIndex,
    this.listLabel,
    this.showDates = true,
  });

  final TaskItemModel task;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final Future<bool> Function()? confirmDelete;
  final ValueChanged<TaskItemModel> onToggleSubtask;
  final ValueChanged<String> onAddSubtask;
  final ValueChanged<TaskItemModel> onDeleteSubtask;
  final ValueChanged<TaskStatus>? onStatusChanged;
  final bool compact;

  /// When non-null, renders a subtle drag handle wired to
  /// [ReorderableDragStartListener] so the user can reorder this task.
  final int? dragIndex;

  /// Optional task list title shown in metadata when viewing tasks across lists.
  final String? listLabel;

  /// Controls whether due date and completion date metadata chips are shown.
  final bool showDates;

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

  Future<void> _pickStatus() async {
    final onStatusChanged = widget.onStatusChanged;
    if (onStatusChanged == null) return;
    final picked = await showTaskStatusPickerSheet(
      context,
      currentStatus: widget.task.effectiveStatus,
    );
    if (picked != null && picked != widget.task.effectiveStatus) {
      onStatusChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final task = widget.task;
    final isCompletedToday = task.isRecurringCompletedToday();
    final isVisuallyCompleted = task.isCompleted || isCompletedToday;
    final hasSubtasks = task.subtasks.isNotEmpty;

    final ringColor = task.priority != TaskPriority.none
        ? task.priority.color
        : palette.textMuted.withValues(alpha: 0.7);

    return Dismissible(
      key: ValueKey('task_${task.id}'),
      direction: DismissDirection.horizontal,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: EdgeInsets.only(bottom: widget.compact ? 6 : 8),
        decoration: shape.cardDecoration(
          palette,
          colorOverride: palette.success.withValues(alpha: 0.14),
          borderColorOverride: palette.success.withValues(alpha: 0.30),
          showShadow: false,
        ),
        child: Icon(
          isVisuallyCompleted
              ? LucideIcons.rotateCcw
              : LucideIcons.circleCheck,
          size: 20,
          color: palette.success,
        ),
      ),
      secondaryBackground: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        margin: EdgeInsets.only(bottom: widget.compact ? 6 : 8),
        decoration: shape.cardDecoration(
          palette,
          colorOverride: palette.dangerSurface,
          borderColorOverride: palette.danger.withValues(alpha: 0.25),
          showShadow: false,
        ),
        child: Icon(
          LucideIcons.trash2,
          size: 20,
          color: palette.danger,
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          isVisuallyCompleted
              ? HapticService.selection()
              : HapticService.completion();
          widget.onToggle();
          return false;
        }
        if (widget.confirmDelete != null) {
          return widget.confirmDelete!();
        }
        return true;
      },
      onDismissed: (_) => widget.onDelete(),
      child: Container(
        margin: EdgeInsets.only(bottom: widget.compact ? 6 : 8),
        decoration: shape.cardDecoration(
          palette,
          recessed: isVisuallyCompleted,
        ),
        foregroundDecoration: null,
        child: CustomPaint(
          foregroundPainter: shape.cardStyle == AppCardStyle.frosted
              ? SpecularBorderPainter(
                  radius: shape.cardRadius,
                  strokeWidth: 1.0,
                  highlightColor: palette.isDark
                      ? Colors.white.withValues(alpha: 0.30)
                      : Colors.white.withValues(alpha: 0.90),
                  shadowEdgeColor: palette.hairline.withValues(
                    alpha: palette.isDark ? 0.16 : 0.25,
                  ),
                )
              : null,
          child: Material(
          color: Colors.transparent,
          shape: shape.outlinedBorder(shape.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onEdit,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                10,
                widget.compact ? 8 : 11,
                8,
                widget.compact ? 8 : 11,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _CheckCircle(
                        checked: isVisuallyCompleted,
                        ringColor: ringColor,
                        fillColor: task.priority != TaskPriority.none
                            ? task.priority.color
                            : palette.accent,
                        onTap: () {
                          isVisuallyCompleted
                              ? HapticService.selection()
                              : HapticService.completion();
                          widget.onToggle();
                        },
                        size: widget.compact ? 18 : 20,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (task.isStarred) ...[
                                    const Padding(
                                      padding: EdgeInsets.only(top: 2, right: 5),
                                      child: Icon(
                                        LucideIcons.star,
                                        size: 14,
                                        color: Color(0xFFF59E0B),
                                      ),
                                    ),
                                  ],
                                  Expanded(
                                    child: Text(
                                      task.title,
                                      style: theme.textTheme.bodyLarge?.copyWith(
                                        fontSize: widget.compact ? 13.5 : 14.5,
                                        fontWeight: FontWeight.w500,
                                        height: 1.35,
                                        decoration: isVisuallyCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                        decorationColor: palette.textMuted,
                                        color: isVisuallyCompleted
                                            ? palette.textMuted
                                            : palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (!widget.compact && task.notes.isNotEmpty) ...[
                                if (LinkAndTagUtils.stripLinks(task.notes)
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    LinkAndTagUtils.stripLinks(task.notes),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                                if (LinkAndTagUtils.extractLinks(task.notes)
                                        .isNotEmpty ||
                                    LinkAndTagUtils.extractUrls(task.notes)
                                        .isNotEmpty) ...[
                                  const SizedBox(height: 5),
                                  EntityLinksBar(
                                    text: task.notes,
                                    compact: true,
                                  ),
                                ],
                              ],
                              if ((widget.showDates &&
                                      (task.due != null ||
                                          (isVisuallyCompleted &&
                                              task.completedAt != null))) ||
                                  task.hasRepeat ||
                                  hasSubtasks ||
                                  widget.listLabel != null ||
                                  task.effectiveStatus == TaskStatus.inProgress ||
                                  task.effectiveStatus == TaskStatus.blocked) ...[
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (widget.listLabel != null &&
                                        widget.listLabel!.isNotEmpty)
                                      _MetaLabel(
                                        icon: LucideIcons.folder,
                                        label: widget.listLabel!,
                                        color: palette.textMuted,
                                      ),
                                    if (task.effectiveStatus ==
                                            TaskStatus.inProgress ||
                                        task.effectiveStatus ==
                                            TaskStatus.blocked)
                                      TaskStatusBadge(
                                        status: task.effectiveStatus,
                                        compact: true,
                                        onTap: widget.onStatusChanged != null
                                            ? _pickStatus
                                            : null,
                                      ),
                                    if (widget.showDates && task.due != null)
                                      _MetaLabel(
                                        icon: task.hasDueTime &&
                                                !isVisuallyCompleted
                                            ? LucideIcons.alarmClock
                                            : LucideIcons.calendar,
                                        label: isCompletedToday
                                            ? l10n.taskTileNextDue(_formatDue(task, l10n))
                                            : _formatDue(task, l10n),
                                        color: isCompletedToday
                                            ? palette.textMuted
                                            : task.isOverdue
                                                ? palette.danger
                                                : task.isDueToday
                                                    ? palette.accent
                                                    : palette.textMuted,
                                      ),
                                    if (widget.showDates &&
                                        isVisuallyCompleted &&
                                        task.completedAt != null)
                                      _MetaLabel(
                                        icon: LucideIcons.circleCheck,
                                        label: l10n.taskTileCompletedOn(
                                          _formatCompletedAt(
                                            task.completedAt!,
                                            l10n,
                                          ),
                                        ),
                                        color: palette.success,
                                      ),
                                    if (task.hasRepeat)
                                      _MetaLabel(
                                        icon: LucideIcons.repeat,
                                        label: task.repeatLabel,
                                        color: palette.textMuted,
                                      ),
                                    if (hasSubtasks)
                                      InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () => setState(
                                          () => _expanded = !_expanded,
                                        ),
                                        child: _MetaLabel(
                                          icon: LucideIcons.listChecks,
                                          label:
                                              '${task.completedSubtaskCount}/${task.subtasks.length}',
                                          color: palette.textMuted,
                                          tabular: true,
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (widget.onStatusChanged != null &&
                          !isVisuallyCompleted)
                        SizedBox(
                          width: 28,
                          height: 26,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: l10n.taskStatusChangeTooltip,
                            icon: Icon(
                              task.effectiveStatus == TaskStatus.todo
                                  ? LucideIcons.circlePlay
                                  : task.effectiveStatus.icon,
                              size: 17,
                              color: task.effectiveStatus == TaskStatus.todo
                                  ? palette.textMuted.withValues(alpha: 0.75)
                                  : task.effectiveStatus.color,
                            ),
                            onPressed: _pickStatus,
                          ),
                        ),
                      if (hasSubtasks)
                        SizedBox(
                          width: 30,
                          height: 26,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: _expanded
                                ? l10n.taskTileCollapseSubtasks
                                : l10n.taskTileSubtasksTooltip,
                            icon: AnimatedRotation(
                              turns: _expanded ? 0.5 : 0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                LucideIcons.chevronDown,
                                size: 18,
                                color: palette.textMuted,
                              ),
                            ),
                            onPressed: () {
                              setState(() {
                                _expanded = !_expanded;
                              });
                            },
                          ),
                        ),
                      if (widget.dragIndex != null)
                        ReorderableDragStartListener(
                          index: widget.dragIndex!,
                          child: SizedBox(
                            width: 24,
                            height: 26,
                            child: Center(
                              child: Icon(
                                LucideIcons.gripVertical,
                                size: 17,
                                color: palette.textMuted.withValues(alpha: 0.65),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _expanded
                        ? Padding(
                            padding: const EdgeInsets.only(
                              left: 34,
                              right: 2,
                              top: 10,
                            ),
                            child: Column(
                              children: [
                                Divider(color: palette.hairline),
                                const SizedBox(height: 6),
                                for (final sub in task.subtasks)
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Row(
                                      children: [
                                        _CheckCircle(
                                          checked: sub.isCompleted,
                                          ringColor: palette.textMuted,
                                          fillColor: palette.accent,
                                          onTap: () {
                                            sub.isCompleted
                                                ? HapticService.selection()
                                                : HapticService.completion();
                                            widget.onToggleSubtask(sub);
                                          },
                                          size: 16,
                                          padding: 4,
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            sub.title,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontSize: 13,
                                              decoration: sub.isCompleted
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              color: sub.isCompleted
                                                  ? palette.textMuted
                                                  : palette.textPrimary,
                                            ),
                                          ),
                                        ),
                                        SizedBox(
                                          width: 28,
                                          height: 28,
                                          child: IconButton(
                                            padding: EdgeInsets.zero,
                                            icon: Icon(
                                              LucideIcons.x,
                                              size: 15,
                                              color: palette.textMuted,
                                            ),
                                            onPressed: () =>
                                                widget.onDeleteSubtask(sub),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (_addingSubtask)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _subtaskController,
                                            autofocus: true,
                                            textCapitalization:
                                                TextCapitalization.sentences,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(fontSize: 13),
                                            decoration: InputDecoration(
                                              isDense: true,
                                              hintText: l10n.taskTileAddSubtaskHint,
                                              contentPadding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                                vertical: 9,
                                              ),
                                            ),
                                            textInputAction:
                                                TextInputAction.done,
                                            onSubmitted: (_) =>
                                                _submitSubtask(),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        SizedBox(
                                          width: 34,
                                          height: 34,
                                          child: IconButton(
                                            padding: EdgeInsets.zero,
                                            style: IconButton.styleFrom(
                                              backgroundColor:
                                                  palette.surfaceSubtle,
                                              foregroundColor:
                                                  palette.textPrimary,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            onPressed: _submitSubtask,
                                            icon: const Icon(
                                              LucideIcons.check,
                                              size: 17,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                else
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: TextButton.icon(
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 4,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        foregroundColor: palette.textSecondary,
                                      ),
                                      onPressed: () =>
                                          setState(() => _addingSubtask = true),
                                      icon: const Icon(
                                        LucideIcons.plus,
                                        size: 15,
                                      ),
                                      label: Text(
                                        l10n.taskTileAddSubtaskButton,
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  String _formatDue(TaskItemModel task, AppLocalizations l10n) {
    final due = task.due!;
    final String datePart;
    if (task.isDueToday) {
      datePart = l10n.dateToday;
    } else {
      final now = DateTime.now();
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      if (due.year == tomorrow.year &&
          due.month == tomorrow.month &&
          due.day == tomorrow.day) {
        datePart = l10n.dateTomorrow;
      } else {
        datePart = DateFormat('d MMM').format(due);
      }
    }
    return task.hasDueTime ? '$datePart · ${task.dueTime}' : datePart;
  }

  String _formatCompletedAt(DateTime raw, AppLocalizations l10n) {
    final local = raw.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final completedDay = DateTime(local.year, local.month, local.day);
    final timePart = DateFormat('HH:mm').format(local);
    if (completedDay == today) {
      return '${l10n.dateToday} · $timePart';
    }
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    if (completedDay == yesterday) {
      return '${l10n.dateYesterday} · $timePart';
    }
    if (local.year == now.year) {
      return '${DateFormat('d MMM').format(local)} · $timePart';
    }
    return DateFormat('d MMM yyyy').format(local);
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({
    required this.checked,
    required this.ringColor,
    required this.fillColor,
    required this.onTap,
    this.size = 20,
    this.padding = 4,
  });

  final bool checked;
  final Color ringColor;
  final Color fillColor;
  final VoidCallback onTap;
  final double size;
  final double padding;

  @override
  Widget build(BuildContext context) {
    final shape = context.shape;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: ThemedCheckmark(
          checked: checked,
          checkShape: shape.checkShape,
          ringColor: ringColor,
          fillColor: fillColor,
          size: size,
        ),
      ),
    );
  }
}

class _MetaLabel extends StatelessWidget {
  const _MetaLabel({
    required this.icon,
    required this.label,
    required this.color,
    this.tabular = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool tabular;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: color,
            fontFeatures:
                tabular ? const [FontFeature.tabularFigures()] : null,
          ),
        ),
      ],
    );
  }
}
