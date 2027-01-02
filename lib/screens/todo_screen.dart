import 'package:material_ui/material_ui.dart';
import '../services/connectivity_service.dart';
import '../services/haptic_service.dart';
import '../utils/date_format_cache.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../models/task_filter.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/dashboard/dashboard_section_header.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import '../widgets/misa_mascot.dart';
import '../utils/smart_quick_add_parser.dart';
import '../widgets/recurring_delete_dialog.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_filter_sheet.dart';
import '../widgets/task_kanban_board.dart';
import '../widgets/task_list_icons.dart';
import '../widgets/task_lists_drawer_sheet.dart';
import '../widgets/task_tile.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final TextEditingController _quickAddController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _taskListScrollController = ScrollController();
  bool _searching = false;
  bool _isBoardView = false;
  TaskStatus? _statusFilter;
  TaskFilter _filter = TaskFilter.empty;
  bool _showInProgressSection = true;
  bool _showTodoSection = true;
  bool _showBlockedSection = true;
  bool _showCompletedSection = false;
  bool _showUpcomingSection = false;

  @override
  void dispose() {
    _quickAddController.dispose();
    _searchController.dispose();
    _taskListScrollController.dispose();
    super.dispose();
  }

  void _scrollToBottomAfterAdd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_taskListScrollController.hasClients) return;
      final maxExtent = _taskListScrollController.position.maxScrollExtent;
      if (maxExtent <= 0) return;
      _taskListScrollController.animateTo(
        maxExtent,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _submitQuickAdd(TasksController controller) async {
    final text = _quickAddController.text.trim();
    if (text.isEmpty) return;
    final parsed = SmartQuickAddParser.parse(text);
    _quickAddController.clear();
    setState(() {});
    await controller.addTask(
      title: parsed.title,
      notes: parsed.notes,
      priority: parsed.priority,
      status: parsed.status != TaskStatus.todo
          ? parsed.status
          : (_statusFilter != null && _statusFilter != TaskStatus.done
              ? _statusFilter!
              : TaskStatus.todo),
      due: parsed.due,
      dueTime: parsed.dueTime,
      isStarred: parsed.isStarred,
    );
    _scrollToBottomAfterAdd();
  }

  void _insertQuickToken(String token) {
    final current = _quickAddController.text;
    final trimmedRight = current.trimRight();
    final updated = trimmedRight.isEmpty ? '$token ' : '$trimmedRight $token ';
    _quickAddController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(offset: updated.length),
    );
    setState(() {});
  }

  Future<void> _openEditor(
    TasksController controller, {
    TaskItemModel? existing,
    ParsedQuickAdd? prefill,
    TaskStatus? initialStatus,
  }) async {
    final activeId = controller.activeListId;
    if (activeId == null) return;

    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: activeId,
      existingTask: existing,
      initialTitle: prefill?.title,
      initialNotes: prefill?.notes,
      initialPriority: prefill?.priority,
      initialStatus: initialStatus ?? prefill?.status,
      initialDue: prefill?.due,
      initialDueTime: prefill?.dueTime,
      initialIsStarred: prefill?.isStarred ?? false,
      onAddSubtask: existing != null
          ? (title) => controller.addTask(
                title: title,
                taskListId: existing.taskListId,
                parentId: existing.id,
              )
          : null,
      onToggleSubtask:
          existing != null ? (sub) => controller.toggleTaskCompletion(sub) : null,
      onDeleteSubtask:
          existing != null ? (sub) => controller.deleteTask(sub) : null,
    );
    if (result == null) return;

    if (prefill != null && mounted) {
      _quickAddController.clear();
      setState(() {});
    }

    if (existing != null) {
      if (!mounted) return;
      await TaskEditorSheet.applyExistingResult(
        context,
        controller,
        existing: existing,
        result: result,
      );
    } else {
      await controller.addTask(
        title: result.title,
        taskListId: result.taskListId,
        notes: result.notes,
        priority: result.priority,
        status: result.status,
        due: result.due,
        dueTime: result.dueTime,
        repeatDays: result.repeatDays,
        recurrence: result.recurrence,
        isStarred: result.isStarred,
        remindBeforeMinutes: result.remindBeforeMinutes,
      );
      _scrollToBottomAfterAdd();
    }
  }

  Future<void> _showListNameDialog(
    TasksController controller, {
    TaskListModel? existing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final result = await showDialog<({String name, String? icon})>(
      context: context,
      builder: (ctx) => _ListNameDialog(
        title: existing == null ? l10n.homeNewList : l10n.homeRenameList,
        initialText: existing?.title ?? '',
        initialIcon: existing?.icon,
        hintText: l10n.homeListHint,
        cancelLabel: l10n.commonCancel,
        confirmLabel: existing == null ? l10n.commonCreate : l10n.commonSave,
      ),
    );
    if (result == null || result.name.isEmpty) return;
    if (existing == null) {
      await controller.createTaskList(result.name, icon: result.icon);
    } else {
      await controller.renameTaskList(
        existing.id,
        result.name,
        icon: result.icon,
      );
    }
  }

  Future<bool> _confirmOrHandleDelete(
    TasksController controller,
    TaskItemModel task,
  ) async {
    if (!task.hasRepeat) return true;
    final now = DateTime.now();
    final anchor = task.due != null && !task.isRecurringCompletedToday(now)
        ? task.due!
        : DateTime(now.year, now.month, now.day);
    final scope = await showRecurringDeleteDialog(
      context,
      taskTitle: task.title,
      anchorDate: anchor,
    );
    if (scope == null || !mounted) return false;
    switch (scope) {
      case RecurringDeleteScope.thisOnly:
        await controller.deleteRecurringTask(
          task,
          anchorDate: anchor,
          mode: 'thisOnly',
        );
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                l10n.homeSkippedDate(
                  DateFormatCache.format('EEE, d MMM', anchor),
                ),
              ),
            ),
          );
        }
        return false;
      case RecurringDeleteScope.thisAndFollowing:
        await controller.deleteRecurringTask(
          task,
          anchorDate: anchor,
          mode: 'thisAndFollowing',
        );
        if (mounted) {
          final l10n = AppLocalizations.of(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.homeStoppedRepeating),
            ),
          );
        }
        return false;
      case RecurringDeleteScope.allIncludingPrevious:
        return true;
    }
  }

  Future<void> _confirmDeleteList(
    TasksController controller,
    TaskListModel list,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await AppFeedback.confirm(
      context,
      title: l10n.homeDeleteListTitle,
      message: l10n.homeDeleteListMessage(list.title),
      confirmLabel: l10n.commonDelete,
      isDestructive: true,
    );
    if (confirmed) {
      await controller.deleteTaskList(list.id);
    }
  }

  Future<void> _openTaskListsDrawer(TasksController controller) async {
    await TaskListsDrawerSheet.show(
      context,
      onCreateList: (ctrl) => _showListNameDialog(ctrl),
      onRenameList: (ctrl, list) => _showListNameDialog(ctrl, existing: list),
      onDeleteList: (ctrl, list) => _confirmDeleteList(ctrl, list),
    );
  }

  Widget _buildReorderProxy(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return Material(
      color: Colors.transparent,
      elevation: 0,
      child: ScaleTransition(
        scale: animation.drive(
          Tween<double>(begin: 1.0, end: 1.02).chain(
            CurveTween(curve: Curves.easeOutCubic),
          ),
        ),
        child: child,
      ),
    );
  }

  Future<void> _handleToggleTask(
    TasksController controller,
    TaskItemModel task,
  ) async {
    final previous = task;
    final nextDue = await controller.toggleTaskCompletion(task);
    if (!mounted || nextDue == null) return;
    final l10n = AppLocalizations.of(context);
    final label = DateFormatCache.format('EEE, d MMM', nextDue);
    AppFeedback.showUndo(
      context,
      message: l10n.homeDoneNext(label),
      actionLabel: l10n.commonUndo,
      icon: LucideIcons.circleCheck,
      iconColor: context.palette.success,
      onAction: () {
        controller.updateTask(previous);
      },
    );
  }

  Future<void> _handleStatusChange(
    TasksController controller,
    TaskItemModel task,
    TaskStatus newStatus,
  ) async {
    final previous = task;
    final nextDue = await controller.setTaskStatus(task, newStatus);
    if (!mounted || nextDue == null) return;
    final l10n = AppLocalizations.of(context);
    final label = DateFormatCache.format('EEE, d MMM', nextDue);
    AppFeedback.showUndo(
      context,
      message: l10n.homeDoneNext(label),
      actionLabel: l10n.commonUndo,
      icon: LucideIcons.circleCheck,
      iconColor: context.palette.success,
      onAction: () {
        controller.updateTask(previous);
      },
    );
  }

  Future<void> _openFilterSheet() async {
    final result = await TaskFilterSheet.show(
      context,
      initialFilter: _filter,
    );
    if (result == null || !mounted) return;
    setState(() => _filter = result);
  }

  Widget _buildActiveFilterStrip(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final chips = <Widget>[];

    void addChip({
      required String label,
      IconData? icon,
      VoidCallback? onRemove,
    }) {
      chips.add(
        InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onRemove ?? _openFilterSheet,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: palette.isDark ? 0.2 : 0.12),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 12, color: palette.accent),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                if (onRemove != null) ...[
                  const SizedBox(width: 4),
                  Icon(LucideIcons.x, size: 12, color: palette.textSecondary),
                ],
              ],
            ),
          ),
        ),
      );
    }

    if (_filter.dateMode != TaskDateFilterMode.all) {
      final dateLabel = switch (_filter.dateMode) {
        TaskDateFilterMode.all => l10n.todoFilterDateAll,
        TaskDateFilterMode.today => l10n.dateToday,
        TaskDateFilterMode.yesterday => l10n.dateYesterday,
        TaskDateFilterMode.last7Days => l10n.todoFilterDateLast7Days,
        TaskDateFilterMode.thisMonth => l10n.todoFilterDateThisMonth,
        TaskDateFilterMode.overdue => l10n.todoFilterDateOverdue,
        TaskDateFilterMode.noDate => l10n.todoFilterDateNoDate,
        TaskDateFilterMode.specificDate => _filter.specificDate != null
            ? DateFormatCache.format('d MMM yyyy', _filter.specificDate!)
            : l10n.todoFilterDatePick,
        TaskDateFilterMode.dateRange =>
          (_filter.dateRangeStart != null && _filter.dateRangeEnd != null)
              ? '${DateFormatCache.format('d MMM', _filter.dateRangeStart!)} – ${DateFormatCache.format('d MMM', _filter.dateRangeEnd!)}'
              : l10n.todoFilterDateRange,
      };
      final basisSuffix = switch (_filter.dateBasis) {
        TaskDateBasis.any => '',
        TaskDateBasis.due => ' · ${l10n.todoFilterDateBasisDue}',
        TaskDateBasis.completed => ' · ${l10n.todoFilterDateBasisCompleted}',
      };
      addChip(
        icon: LucideIcons.calendar,
        label: '$dateLabel$basisSuffix',
        onRemove: () => setState(
          () => _filter = _filter.copyWith(
            dateMode: TaskDateFilterMode.all,
            dateBasis: TaskDateBasis.any,
            clearSpecificDate: true,
            clearDateRange: true,
          ),
        ),
      );
    }

    for (final status in _filter.statuses) {
      addChip(
        icon: status.icon,
        label: status.localizedLabel(l10n),
        onRemove: () {
          final next = Set<TaskStatus>.from(_filter.statuses)..remove(status);
          setState(() => _filter = _filter.copyWith(statuses: next));
        },
      );
    }

    for (final priority in _filter.priorities) {
      addChip(
        icon: LucideIcons.flag,
        label: priority.label,
        onRemove: () {
          final next = Set<TaskPriority>.from(_filter.priorities)
            ..remove(priority);
          setState(() => _filter = _filter.copyWith(priorities: next));
        },
      );
    }

    if (_filter.starredOnly) {
      addChip(
        icon: LucideIcons.star,
        label: l10n.homeStarredChip,
        onRemove: () =>
            setState(() => _filter = _filter.copyWith(starredOnly: false)),
      );
    }
    if (_filter.recurringOnly) {
      addChip(
        icon: LucideIcons.repeat,
        label: l10n.todoFilterRecurring,
        onRemove: () =>
            setState(() => _filter = _filter.copyWith(recurringOnly: false)),
      );
    }
    if (_filter.hasSubtasksOnly) {
      addChip(
        icon: LucideIcons.listChecks,
        label: l10n.todoFilterHasSubtasks,
        onRemove: () => setState(
          () => _filter = _filter.copyWith(hasSubtasksOnly: false),
        ),
      );
    }
    if (_filter.sort != TaskSortOption.defaultOrder) {
      final sortLabel = switch (_filter.sort) {
        TaskSortOption.defaultOrder => l10n.todoFilterSortDefault,
        TaskSortOption.dueSoonest => l10n.todoFilterSortDueSoonest,
        TaskSortOption.priorityHighFirst => l10n.todoFilterSortPriority,
        TaskSortOption.completedNewest => l10n.todoFilterSortCompletedNewest,
        TaskSortOption.completedOldest => l10n.todoFilterSortCompletedOldest,
        TaskSortOption.titleAZ => l10n.todoFilterSortTitleAZ,
      };
      addChip(
        icon: LucideIcons.arrowUpDown,
        label: sortLabel,
        onRemove: () => setState(
          () => _filter = _filter.copyWith(sort: TaskSortOption.defaultOrder),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
      child: HorizontalScrollEdgeFade(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final chip in chips) ...[
                chip,
                const SizedBox(width: 6),
              ],
              TextButton(
                onPressed: () {
                  HapticService.selection();
                  setState(() => _filter = _filter.resetCriteria());
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(
                  l10n.todoFilterReset,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: palette.danger,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskTile(
    TasksController controller,
    TaskItemModel task, {
    bool? compact,
    int? dragIndex,
  }) {
    final l10n = AppLocalizations.of(context);
    final listLabel = controller.isShowingAllLists
        ? controller.taskLists
            .where((l) => l.id == task.taskListId)
            .firstOrNull
            ?.title
        : null;
    return TaskTile(
      task: task,
      compact: compact ?? controller.widgetConfig.compactMode,
      dragIndex: dragIndex,
      listLabel: listLabel,
      showDates: _filter.showDates,
      onToggle: () => _handleToggleTask(controller, task),
      onStatusChanged: (nextStatus) =>
          _handleStatusChange(controller, task, nextStatus),
      onEdit: () => _openEditor(controller, existing: task),
      confirmDelete: task.hasRepeat
          ? () => _confirmOrHandleDelete(controller, task)
          : null,
      onDelete: () async {
        final deleted = await controller.deleteTask(task);
        if (!mounted || deleted == null) return;
        AppFeedback.showUndo(
          context,
          message: l10n.homeDeletedTask(deleted.title),
          actionLabel: l10n.commonUndo,
          icon: LucideIcons.trash2,
          iconColor: context.palette.danger,
          onAction: () {
            controller.addTask(
              title: deleted.title,
              taskListId: deleted.taskListId,
              notes: deleted.notes,
              priority: deleted.priority,
              status: deleted.status,
              due: deleted.due,
              dueTime: deleted.dueTime,
              repeatDays: deleted.repeatDays,
              recurrence: deleted.effectiveRecurrence,
              isStarred: deleted.isStarred,
              remindBeforeMinutes: deleted.remindBeforeMinutes,
            );
          },
        );
      },
      onToggleSubtask: (sub) => controller.toggleTaskCompletion(sub),
      onAddSubtask: (title) => controller.addTask(
        title: title,
        taskListId: task.taskListId,
        parentId: task.id,
      ),
      onDeleteSubtask: (sub) => controller.deleteTask(sub),
    );
  }

  Widget _buildCollapsibleCountPill(
    BuildContext context, {
    required int count,
    required bool expanded,
    Color? accentColor,
  }) {
    final palette = context.palette;
    final bgColor = accentColor != null
        ? accentColor.withValues(alpha: palette.isDark ? 0.16 : 0.1)
        : palette.surfaceSubtle;
    final fgColor = accentColor ?? palette.textSecondary;
    final iconColor = accentColor ?? palette.textMuted;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 3, 5, 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$count',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fgColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 3),
          AnimatedRotation(
            turns: expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            child: Icon(
              LucideIcons.chevronDown,
              size: 14,
              color: iconColor,
            ),
          ),
        ],
      ),
    );
  }

  String _toTitleCase(String text) {
    if (text.isEmpty) return text;
    return '${text[0].toUpperCase()}${text.substring(1).toLowerCase()}';
  }

  Widget _buildStatusGroupSection(
    BuildContext context,
    TasksController controller, {
    required TaskStatus status,
    required List<TaskItemModel> tasks,
    required bool expanded,
    required VoidCallback onToggleExpanded,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CompactSectionHeader(
          icon: status.icon,
          title: status.localizedLabel(l10n),
          accentColor: status.color,
          onTap: onToggleExpanded,
          trailing: _buildCollapsibleCountPill(
            context,
            count: tasks.length,
            expanded: expanded,
            accentColor: status.color,
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: expanded
              ? Column(
                  children: [
                    for (final task in tasks) _buildTaskTile(controller, task),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _buildCompletedSection(
    BuildContext context,
    TasksController controller,
    List<TaskItemModel> completed,
  ) {
    final palette = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 14),
        CompactSectionHeader(
          icon: LucideIcons.circleCheck,
          title: _toTitleCase(
            AppLocalizations.of(context).homeCompletedSection,
          ),
          accentColor: palette.textMuted,
          showDivider: true,
          onTap: () => setState(
            () => _showCompletedSection = !_showCompletedSection,
          ),
          trailing: _buildCollapsibleCountPill(
            context,
            count: completed.length,
            expanded: _showCompletedSection,
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _showCompletedSection
              ? Column(
                  children: [
                    for (final task in completed)
                      _buildTaskTile(controller, task, compact: true),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildUpcomingSection(
    BuildContext context,
    TasksController controller,
    List<TaskItemModel> upcoming,
  ) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        CompactSectionHeader(
          icon: LucideIcons.calendarClock,
          title: _toTitleCase(
            AppLocalizations.of(context).homeUpcomingSection,
          ),
          accentColor: palette.textMuted,
          onTap: () => setState(
            () => _showUpcomingSection = !_showUpcomingSection,
          ),
          trailing: _buildCollapsibleCountPill(
            context,
            count: upcoming.length,
            expanded: _showUpcomingSection,
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _showUpcomingSection
              ? Column(
                  children: [
                    for (final task in upcoming)
                      TaskTile(
                        task: task,
                        compact: true,
                        showDates: _filter.showDates,
                        onToggle: () => controller.toggleTaskCompletion(task),
                        onEdit: () => _openEditor(
                          controller,
                          existing: task,
                        ),
                        confirmDelete: task.hasRepeat
                            ? () => _confirmOrHandleDelete(controller, task)
                            : null,
                        onDelete: () => controller.deleteTask(task),
                        onToggleSubtask: (sub) =>
                            controller.toggleTaskCompletion(sub),
                        onAddSubtask: (title) => controller.addTask(
                          title: title,
                          taskListId: task.taskListId,
                          parentId: task.id,
                        ),
                        onDeleteSubtask: (sub) => controller.deleteTask(sub),
                      ),
                  ],
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final controller = context.watch<TasksController>();
    final pending = controller.pendingTasks;
    final inProgress = controller.inProgressTasks;
    final todo = controller.todoTasks;
    final blocked = controller.blockedTasks;
    final completed = controller.completedTasks;
    final upcoming = controller.upcomingTasks;
    final activeList = controller.activeList;
    final hasProgressGroups = inProgress.isNotEmpty || blocked.isNotEmpty;
    final filteredCombined = _filter.hasActiveFilters
        ? _filter.apply([...pending, ...completed, ...upcoming])
        : const <TaskItemModel>[];
    final boardTodo =
        _filter.hasActiveFilters ? _filter.apply(todo) : todo;
    final boardInProgress =
        _filter.hasActiveFilters ? _filter.apply(inProgress) : inProgress;
    final boardBlocked =
        _filter.hasActiveFilters ? _filter.apply(blocked) : blocked;
    final boardCompleted =
        _filter.hasActiveFilters ? _filter.apply(completed) : completed;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: theme.textTheme.bodyLarge,
                decoration: InputDecoration(
                  hintText: l10n.homeSearchTasksHint,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintStyle: TextStyle(color: palette.textMuted),
                ),
                onChanged: controller.setSearchQuery,
              )
            : Text(
                'To Do',
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge,
              ),
        actions: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              IconButton(
                tooltip: l10n.todoFilterTooltip,
                icon: Icon(
                  LucideIcons.slidersHorizontal,
                  color: _filter.hasActiveFilters ? palette.accent : null,
                ),
                onPressed: _openFilterSheet,
              ),
              if (_filter.activeFilterCount > 0)
                Positioned(
                  right: 6,
                  top: 6,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${_filter.activeFilterCount}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: palette.onAccent,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            tooltip: _searching ? l10n.homeCloseSearchTooltip : l10n.commonSearch,
            icon: Icon(
              _searching ? LucideIcons.x : LucideIcons.search,
            ),
            onPressed: () {
              setState(() {
                _searching = !_searching;
                if (!_searching) {
                  _searchController.clear();
                  controller.setSearchQuery('');
                }
              });
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // Horizontal task list switcher (long-press a list chip to reorder)
          SizedBox(
            height: 44,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 6, bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: palette.hairline),
                    ),
                    child: _ViewModeButton(
                      icon: LucideIcons.kanban,
                      tooltip: l10n.homeViewBoardTooltip,
                      selected: _isBoardView,
                      onTap: () {
                        HapticService.selection();
                        setState(() => _isBoardView = !_isBoardView);
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: HorizontalScrollEdgeFade(
                    child: ReorderableListView.builder(
                      scrollDirection: Axis.horizontal,
                      buildDefaultDragHandles: false,
                      padding: const EdgeInsets.fromLTRB(6, 6, 16, 6),
                      header: Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: _ListTabChip(
                          label: l10n.homeFilterAll,
                          icon: LucideIcons.layers,
                          selected: controller.isShowingAllLists,
                          onTap: () => controller.selectAllLists(),
                        ),
                      ),
                      itemCount: controller.taskLists.length,
                      proxyDecorator: _buildReorderProxy,
                      onReorderStart: (_) => HapticService.action(),
                      onReorderItem: (oldIndex, newIndex) =>
                          controller.reorderTaskLists(
                        oldIndex,
                        newIndex,
                        adjustNewIndex: false,
                      ),
                      footer: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: _ViewModeButton(
                          icon: LucideIcons.layoutList,
                          tooltip: l10n.homeManageListsTooltip,
                          selected: false,
                          onTap: () => _openTaskListsDrawer(controller),
                        ),
                      ),
                      itemBuilder: (context, index) {
                        final list = controller.taskLists[index];
                        return ReorderableDelayedDragStartListener(
                          key: ValueKey('tab_list_${list.id}'),
                          index: index,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: _ListTabChip(
                              label: list.title,
                              icon: list.icon != null && list.icon!.isNotEmpty
                                  ? taskListIconForKey(list.icon)
                                  : null,
                              selected: !controller.isShowingAllLists &&
                                  list.id == activeList?.id,
                              onTap: () => controller.selectTaskList(list.id),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_filter.hasActiveFilters) _buildActiveFilterStrip(context),
          if (_isBoardView)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.gripVertical,
                    size: 14,
                    color: palette.textMuted,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      l10n.homeBoardDragHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Divider(color: palette.hairline),
          if (controller.errorMessage != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: shape.cardDecoration(
                palette,
                radiusOverride: shape.cardRadius.clamp(4, 14),
                colorOverride: palette.dangerSurface,
                borderColorOverride: palette.danger.withValues(alpha: 0.25),
                showShadow: false,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      controller.errorMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.danger,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.clearError,
                    style: TextButton.styleFrom(
                      foregroundColor: palette.danger,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l10n.commonDismiss),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _isBoardView
                ? TaskKanbanBoard(
                    todoTasks: boardTodo,
                    inProgressTasks: boardInProgress,
                    blockedTasks: boardBlocked,
                    doneTasks: boardCompleted,
                    onChangeStatus: (task, nextStatus) =>
                        _handleStatusChange(controller, task, nextStatus),
                    onToggleTask: (task) =>
                        _handleToggleTask(controller, task),
                    onEditTask: (task) =>
                        _openEditor(controller, existing: task),
                    onAddTaskWithStatus: (status) =>
                        _openEditor(controller, initialStatus: status),
                  )
                : RefreshIndicator(
                    color: palette.accent,
                    backgroundColor: palette.surface,
                    onRefresh: () async {
                      if (ConnectivityService.instance.isOffline) {
                        AppFeedback.showInfo(
                          context,
                          l10n.offlineShowingLocal,
                        );
                        return;
                      }
                      await controller.refreshAll();
                    },
                    child: _filter.hasActiveFilters
                        ? (filteredCombined.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: MediaQuery.of(context).size.height *
                                        0.38,
                                    child: Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 32,
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              LucideIcons.filterX,
                                              size: 32,
                                              color: palette.textMuted,
                                            ),
                                            const SizedBox(height: 10),
                                            Text(
                                              l10n.todoFilterEmptyTitle,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                color: palette.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              l10n.todoFilterEmptySubtitle,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: palette.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            OutlinedButton(
                                              onPressed: () => setState(
                                                () => _filter =
                                                    _filter.resetCriteria(),
                                              ),
                                              child: Text(l10n.todoFilterReset),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  16,
                                  24,
                                ),
                                children: [
                                  for (final task in filteredCombined)
                                    _buildTaskTile(controller, task),
                                ],
                              ))
                        : pending.isEmpty &&
                            completed.isEmpty &&
                            upcoming.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              SizedBox(
                                height:
                                    MediaQuery.of(context).size.height * 0.44,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (shape.showsMisa)
                                          MisaMascot(
                                            size: _searching ? 124 : 132,
                                            pose: MisaPose.sitting,
                                            expression: _searching
                                                ? MisaExpression.thinking
                                                : MisaExpression.happy,
                                            animation: _searching
                                                ? MisaAnimation.sway
                                                : MisaAnimation.idle,
                                          )
                                        else
                                          Container(
                                            width: 56,
                                            height: 56,
                                            decoration: BoxDecoration(
                                              color: palette.accent
                                                  .withValues(alpha: 0.1),
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              _searching
                                                  ? LucideIcons.searchX
                                                  : LucideIcons.circleCheck,
                                              size: 26,
                                              color: palette.accent,
                                            ),
                                          ),
                                        const SizedBox(height: 10),
                                        Text(
                                          _searching
                                              ? l10n.homeEmptySearchTitle
                                              : l10n.homeEmptyTasksTitle,
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            color: palette.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _searching
                                              ? l10n.homeEmptySearchSubtitle
                                              : l10n.homeEmptyTasksSubtitle,
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: palette.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          )
                        : _statusFilter != null
                            ? Builder(
                                builder: (context) {
                                  final filtered = switch (_statusFilter!) {
                                    TaskStatus.todo => todo,
                                    TaskStatus.inProgress => inProgress,
                                    TaskStatus.blocked => blocked,
                                    TaskStatus.done => completed,
                                  };
                                  if (filtered.isEmpty) {
                                    return ListView(
                                      physics:
                                          const AlwaysScrollableScrollPhysics(),
                                      children: [
                                        SizedBox(
                                          height: MediaQuery.of(context)
                                                  .size
                                                  .height *
                                              0.38,
                                          child: Center(
                                            child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  _statusFilter!.icon,
                                                  size: 28,
                                                  color: _statusFilter!.color
                                                      .withValues(alpha: 0.7),
                                                ),
                                                const SizedBox(height: 10),
                                                Text(
                                                  l10n.homeEmptyStatusFilter(
                                                    _statusFilter!
                                                        .localizedLabel(l10n),
                                                  ),
                                                  style: theme
                                                      .textTheme.bodyMedium
                                                      ?.copyWith(
                                                    color: palette.textMuted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    );
                                  }
                                  return ListView(
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      24,
                                    ),
                                    children: [
                                      for (final task in filtered)
                                        _buildTaskTile(
                                          controller,
                                          task,
                                          compact:
                                              _statusFilter == TaskStatus.done
                                                  ? true
                                                  : null,
                                        ),
                                    ],
                                  );
                                },
                              )
                            : (_searching ||
                                    hasProgressGroups ||
                                    controller.isShowingAllLists)
                                ? ListView(
                                    controller: _taskListScrollController,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      24,
                                    ),
                                    children: [
                                      if (hasProgressGroups) ...[
                                        _buildStatusGroupSection(
                                          context,
                                          controller,
                                          status: TaskStatus.inProgress,
                                          tasks: inProgress,
                                          expanded: _showInProgressSection,
                                          onToggleExpanded: () => setState(
                                            () => _showInProgressSection =
                                                !_showInProgressSection,
                                          ),
                                        ),
                                        _buildStatusGroupSection(
                                          context,
                                          controller,
                                          status: TaskStatus.todo,
                                          tasks: todo,
                                          expanded: _showTodoSection,
                                          onToggleExpanded: () => setState(
                                            () => _showTodoSection =
                                                !_showTodoSection,
                                          ),
                                        ),
                                        _buildStatusGroupSection(
                                          context,
                                          controller,
                                          status: TaskStatus.blocked,
                                          tasks: blocked,
                                          expanded: _showBlockedSection,
                                          onToggleExpanded: () => setState(
                                            () => _showBlockedSection =
                                                !_showBlockedSection,
                                          ),
                                        ),
                                      ] else ...[
                                        if (pending.isEmpty &&
                                            completed.isNotEmpty &&
                                            !_searching &&
                                            shape.showsMisa)
                                          const Padding(
                                            padding: EdgeInsets.only(
                                              bottom: 12,
                                            ),
                                            child: Center(
                                              child: MisaMascot(
                                                size: 120,
                                                pose: MisaPose.cheering,
                                                expression:
                                                    MisaExpression.celebrating,
                                                animation: MisaAnimation.jump,
                                              ),
                                            ),
                                          ),
                                        _buildStatusGroupSection(
                                          context,
                                          controller,
                                          status: TaskStatus.todo,
                                          tasks: pending,
                                          expanded: _showTodoSection,
                                          onToggleExpanded: () => setState(
                                            () => _showTodoSection =
                                                !_showTodoSection,
                                          ),
                                        ),
                                      ],
                                      if (completed.isNotEmpty)
                                        _buildCompletedSection(
                                          context,
                                          controller,
                                          completed,
                                        ),
                                      if (upcoming.isNotEmpty)
                                        _buildUpcomingSection(
                                          context,
                                          controller,
                                          upcoming,
                                        ),
                                    ],
                                  )
                                : ReorderableListView.builder(
                                    scrollController: _taskListScrollController,
                                    physics:
                                        const AlwaysScrollableScrollPhysics(),
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      12,
                                      16,
                                      24,
                                    ),
                                    buildDefaultDragHandles: false,
                                    header: pending.isNotEmpty
                                        ? CompactSectionHeader(
                                            icon: TaskStatus.todo.icon,
                                            title: TaskStatus.todo
                                                .localizedLabel(l10n),
                                            accentColor: TaskStatus.todo.color,
                                            onTap: () => setState(
                                              () => _showTodoSection =
                                                  !_showTodoSection,
                                            ),
                                            trailing:
                                                _buildCollapsibleCountPill(
                                              context,
                                              count: pending.length,
                                              expanded: _showTodoSection,
                                              accentColor:
                                                  TaskStatus.todo.color,
                                            ),
                                          )
                                        : null,
                                    itemCount:
                                        _showTodoSection ? pending.length : 0,
                                    proxyDecorator: _buildReorderProxy,
                                    onReorderStart: (_) =>
                                        HapticService.action(),
                                    onReorderItem: (oldIndex, newIndex) =>
                                        controller.reorderPendingTasks(
                                      oldIndex,
                                      newIndex,
                                      adjustNewIndex: false,
                                    ),
                                    footer: (completed.isNotEmpty ||
                                            upcoming.isNotEmpty)
                                        ? Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              if (completed.isNotEmpty)
                                                _buildCompletedSection(
                                                  context,
                                                  controller,
                                                  completed,
                                                ),
                                              if (upcoming.isNotEmpty)
                                                _buildUpcomingSection(
                                                  context,
                                                  controller,
                                                  upcoming,
                                                ),
                                            ],
                                          )
                                        : null,
                                    itemBuilder: (context, index) {
                                      final task = pending[index];
                                      return ReorderableDelayedDragStartListener(
                                        key: ValueKey('reorder_task_${task.id}'),
                                        index: index,
                                        child: _buildTaskTile(
                                          controller,
                                          task,
                                          dragIndex: pending.length > 1
                                              ? index
                                              : null,
                                        ),
                                      );
                                    },
                                  ),
                  ),
          ),
          // Quick-add composer bar (with live Smart Quick Add preview)
          Builder(
            builder: (context) {
              final preview =
                  SmartQuickAddParser.parse(_quickAddController.text);
              final mq = MediaQuery.of(context);
              final isFloatingNav =
                  shape.navStyle == AppNavStyle.floatingPill &&
                      mq.viewInsets.bottom == 0;
              return SafeArea(
                top: false,
                child: Container(
                  padding: isFloatingNav
                      ? const EdgeInsets.fromLTRB(16, 8, 16, 8)
                      : const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  decoration: isFloatingNav
                      ? null
                      : BoxDecoration(
                          color: palette.canvas,
                          border: Border(
                            top: BorderSide(color: palette.hairline),
                          ),
                        ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_quickAddController.text.trim().isEmpty ||
                          !preview.hasMetadata) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: HorizontalScrollEdgeFade(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final token in <String>[
                                    l10n.homeQuickChipToday,
                                    l10n.homeQuickChipTomorrow,
                                    '14:00',
                                    '!doing',
                                    '!p1',
                                    '!p2',
                                    '!star',
                                    l10n.homeQuickChipTag,
                                  ]) ...[
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => _insertQuickToken(token),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: palette.surfaceSubtle,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                            color: palette.hairline,
                                          ),
                                        ),
                                        child: Text(
                                          token,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: palette.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (preview.hasMetadata) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              if (preview.due != null)
                                _QuickAddChip(
                                  icon: LucideIcons.calendar,
                                  label: DateFormatCache.format(
                                    'EEE, d MMM',
                                    preview.due!,
                                  ),
                                  color: palette.accent,
                                ),
                              if (preview.dueTime != null)
                                _QuickAddChip(
                                  icon: LucideIcons.alarmClock,
                                  label: preview.dueTime!,
                                  color: palette.accent,
                                ),
                              if (preview.priority != TaskPriority.none)
                                _QuickAddChip(
                                  icon: LucideIcons.flag,
                                  label: preview.priority.label,
                                  color: preview.priority.color,
                                ),
                              if (preview.status != TaskStatus.todo)
                                _QuickAddChip(
                                  icon: preview.status.icon,
                                  label: preview.status.localizedLabel(l10n),
                                  color: preview.status.color,
                                ),
                              if (preview.isStarred)
                                _QuickAddChip(
                                  icon: LucideIcons.star,
                                  label: l10n.homeStarredChip,
                                  color: const Color(0xFFF59E0B),
                                ),
                              for (final tag in preview.tags)
                                _QuickAddChip(
                                  icon: LucideIcons.tag,
                                  label: tag,
                                  color: palette.textSecondary,
                                ),
                            ],
                          ),
                        ),
                      ],
                      Container(
                        padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                        decoration: shape.cardDecoration(
                          palette,
                          radiusOverride: shape.inputRadius.clamp(4, 22),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _quickAddController,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                style: theme.textTheme.bodyMedium,
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText: l10n.homeQuickAddHint,
                                  filled: false,
                                  isDense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  hintStyle:
                                      TextStyle(color: palette.textMuted),
                                ),
                                textInputAction: TextInputAction.done,
                                onSubmitted: (_) => _submitQuickAdd(controller),
                              ),
                            ),
                            IconButton(
                              tooltip: l10n.homeAddWithDetailsTooltip,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                LucideIcons.slidersHorizontal,
                                size: 19,
                                color: palette.textSecondary,
                              ),
                              onPressed: () {
                                final raw = _quickAddController.text.trim();
                                final prefill = raw.isEmpty
                                    ? null
                                    : SmartQuickAddParser.parse(raw);
                                _openEditor(controller, prefill: prefill);
                              },
                            ),
                            const SizedBox(width: 2),
                            SizedBox(
                              width: 34,
                              height: 34,
                              child: IconButton(
                                tooltip: l10n.homeAddTaskTooltip,
                                padding: EdgeInsets.zero,
                                style: IconButton.styleFrom(
                                  backgroundColor: palette.accent,
                                  foregroundColor: palette.onAccent,
                                  shape: shape.outlinedBorder(
                                    shape.buttonRadius.clamp(4, 12),
                                  ),
                                ),
                                icon: const Icon(
                                  LucideIcons.arrowUp,
                                  size: 18,
                                ),
                                onPressed: () => _submitQuickAdd(controller),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuickAddChip extends StatelessWidget {
  const _QuickAddChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.16 : 0.10),
        borderRadius: shape.borderRadiusOf(shape.chipRadius.clamp(2, 10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ListTabChip extends StatelessWidget {
  const _ListTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final chipRadius = shape.borderRadiusOf(shape.chipRadius.clamp(2, 12));
    final bgColor = selected ? palette.textPrimary : Colors.transparent;
    final fgColor = selected ? palette.surface : palette.textSecondary;

    return InkWell(
      borderRadius: chipRadius,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: chipRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13.5, color: fgColor),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 12.5,
                    color: fgColor,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewModeButton extends StatelessWidget {
  const _ViewModeButton({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? palette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: selected ? Border.all(color: palette.hairline) : null,
          ),
          child: Icon(
            icon,
            size: 16,
            color: selected ? palette.textPrimary : palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _ListNameDialog extends StatefulWidget {
  const _ListNameDialog({
    required this.title,
    required this.initialText,
    required this.hintText,
    required this.cancelLabel,
    required this.confirmLabel,
    this.initialIcon,
  });

  final String title;
  final String initialText;
  final String hintText;
  final String cancelLabel;
  final String confirmLabel;
  final String? initialIcon;

  @override
  State<_ListNameDialog> createState() => _ListNameDialogState();
}

class _ListNameDialogState extends State<_ListNameDialog> {
  late final TextEditingController _textController;
  String? _selectedIcon;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialText);
    _selectedIcon = widget.initialIcon ?? kTaskListIcons.first.key;
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _submit() {
    final trimmed = _textController.text.trim();
    if (trimmed.isEmpty) return;
    Navigator.of(context).pop((name: trimmed, icon: _selectedIcon));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _textController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: widget.hintText,
            ),
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in kTaskListIcons)
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => setState(() => _selectedIcon = option.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: _selectedIcon == option.key
                          ? palette.accent.withValues(alpha: 0.16)
                          : palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _selectedIcon == option.key
                            ? palette.accent
                            : palette.hairline,
                        width: _selectedIcon == option.key ? 1.5 : 1,
                      ),
                    ),
                    child: Icon(
                      option.icon,
                      size: 18,
                      color: _selectedIcon == option.key
                          ? palette.accent
                          : palette.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
