import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_status.dart';
import '../models/trash_item_model.dart';
import '../providers/tasks_controller.dart';
import '../services/offline_sync_queue.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../utils/smart_quick_add_parser.dart';
import '../widgets/dino_character_art.dart';
import '../widgets/neko_cat_art.dart';
import '../widgets/recurring_delete_dialog.dart';
import '../widgets/sync_status_badge.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_kanban_board.dart';
import '../widgets/task_tile.dart';
import 'global_search_screen.dart';
import 'trash_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _quickAddController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _taskListScrollController = ScrollController();
  bool _searching = false;
  bool _isBoardView = false;
  TaskStatus? _statusFilter;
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
    final textController = TextEditingController(text: existing?.title ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? l10n.homeNewList : l10n.homeRenameList),
        content: TextField(
          controller: textController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: l10n.homeListHint,
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textController.text.trim()),
            child: Text(existing == null ? l10n.commonCreate : l10n.commonSave),
          ),
        ],
      ),
    );
    textController.dispose();
    if (name == null || name.isEmpty) return;
    if (existing == null) {
      await controller.createTaskList(name);
    } else {
      await controller.renameTaskList(existing.id, name);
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
                l10n.homeSkippedDate(DateFormat('EEE, d MMM').format(anchor)),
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

  Future<void> _showReorderListsSheet(TasksController controller) async {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return SafeArea(
          child: Consumer<TasksController>(
            builder: (context, ctrl, _) {
              final lists = ctrl.taskLists;
              final maxHeight = MediaQuery.of(ctx).size.height * 0.6;
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: palette.textMuted.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Text(
                            AppLocalizations.of(ctx).homeReorderLists,
                            style: theme.textTheme.titleMedium,
                          ),
                          const Spacer(),
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: Text(AppLocalizations.of(ctx).commonDone),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxHeight: maxHeight),
                      child: ReorderableListView.builder(
                        shrinkWrap: true,
                        buildDefaultDragHandles: false,
                        itemCount: lists.length,
                        proxyDecorator: (child, index, animation) {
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
                        },
                        onReorderStart: (_) => HapticFeedback.lightImpact(),
                        onReorderItem: (oldIndex, newIndex) =>
                            ctrl.reorderTaskLists(
                          oldIndex,
                          newIndex,
                          adjustNewIndex: false,
                        ),
                        itemBuilder: (context, index) {
                          final list = lists[index];
                          final isActive = list.id == ctrl.activeList?.id;
                          return ReorderableDelayedDragStartListener(
                            key: ValueKey('sheet_list_${list.id}'),
                            index: index,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: shape.cardDecoration(
                                palette,
                                radiusOverride: shape.cardRadius.clamp(4, 14),
                                colorOverride: palette.canvas,
                                borderColorOverride: isActive
                                    ? palette.accent.withValues(alpha: 0.45)
                                    : palette.hairline,
                                showShadow: false,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.list_rounded,
                                    size: 18,
                                    color: isActive
                                        ? palette.accent
                                        : palette.textMuted,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      list.title,
                                      style: theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: isActive
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: palette.textPrimary,
                                      ),
                                    ),
                                  ),
                                  ReorderableDragStartListener(
                                    index: index,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: Icon(
                                        Icons.drag_indicator_rounded,
                                        size: 20,
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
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
    final label = DateFormat('EEE, d MMM').format(nextDue);
    AppFeedback.showUndo(
      context,
      message: l10n.homeDoneNext(label),
      actionLabel: l10n.commonUndo,
      icon: Icons.check_circle_rounded,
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
    final label = DateFormat('EEE, d MMM').format(nextDue);
    AppFeedback.showUndo(
      context,
      message: l10n.homeDoneNext(label),
      actionLabel: l10n.commonUndo,
      icon: Icons.check_circle_rounded,
      iconColor: context.palette.success,
      onAction: () {
        controller.updateTask(previous);
      },
    );
  }

  Widget _buildTaskTile(
    TasksController controller,
    TaskItemModel task, {
    bool? compact,
    int? dragIndex,
  }) {
    final l10n = AppLocalizations.of(context);
    return TaskTile(
      task: task,
      compact: compact ?? controller.widgetConfig.compactMode,
      dragIndex: dragIndex,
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
          icon: Icons.delete_outline_rounded,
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

  Widget _buildStatusGroupSection(
    BuildContext context,
    TasksController controller, {
    required TaskStatus status,
    required List<TaskItemModel> tasks,
    required bool expanded,
    required VoidCallback onToggleExpanded,
  }) {
    if (tasks.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onToggleExpanded,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                Icon(status.icon, size: 14, color: status.color),
                const SizedBox(width: 6),
                Text(
                  status.localizedLabel(l10n),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: status.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: status.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${tasks.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      color: status.color,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: expanded ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 18,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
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
    final theme = Theme.of(context);
    final palette = context.palette;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(
            () => _showCompletedSection = !_showCompletedSection,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 4,
              vertical: 8,
            ),
            child: Row(
              children: [
                Text(
                  AppLocalizations.of(context).homeCompletedSection,
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(width: 6),
                Text(
                  '${completed.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: _showCompletedSection ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 18,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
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
    final theme = Theme.of(context);
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => setState(
            () => _showUpcomingSection = !_showUpcomingSection,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            child: Row(
              children: [
                Text(
                  AppLocalizations.of(context).homeUpcomingSection,
                  style: theme.textTheme.labelSmall,
                ),
                const SizedBox(width: 6),
                Text(
                  '${upcoming.length}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.textSecondary,
                    fontFeatures: const [
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
                const Spacer(),
                AnimatedRotation(
                  turns: _showUpcomingSection ? 0.5 : 0,
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.expand_more_rounded,
                    size: 18,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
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
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          activeList?.title ?? l10n.homeTasksFallback,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      if (context.shape.showsDino) ...[
                        const SizedBox(width: 6),
                        const DinoPeekingArt(
                          width: 28,
                          showHands: false,
                          expression: DinoExpression.happy,
                        ),
                      ],
                      if (context.shape.preset.hasCat) ...[
                        const SizedBox(width: 6),
                        NekoPeekingCat(
                          width: 28,
                          furColor: palette.surface,
                          outlineColor: palette.textPrimary,
                          accentColor: palette.accent,
                          showPaws: false,
                        ),
                      ],
                      if (pending.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${pending.length}',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 11,
                              color: palette.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  if (controller.lastSyncedAt != null ||
                      controller.isSyncing ||
                      controller.errorMessage != null ||
                      controller.pendingSyncCount > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Tooltip(
                        message: controller.errorMessage ?? '',
                        child: SyncStatusBadge(
                          isSyncing: controller.isSyncing,
                          lastSyncedAt: controller.lastSyncedAt,
                          hasError: controller.errorMessage != null,
                          isOffline: controller.errorMessage == null ||
                              OfflineSyncQueue.isRetryableNetworkError(
                                controller.errorMessage!,
                              ),
                          pendingCount: controller.pendingSyncCount,
                          onTap: controller.isSyncing
                              ? null
                              : controller.refreshAll,
                        ),
                      ),
                    ),
                ],
              ),
        actions: [
          IconButton(
            tooltip: l10n.trashTitle,
            icon: Badge(
              isLabelVisible: controller.trashedCount > 0,
              label: Text('${controller.trashedCount}'),
              child: const Icon(Icons.delete_outline_rounded, size: 20),
            ),
            onPressed: () => TrashScreen.open(
              context,
              initialCategory: TrashCategory.todo,
            ),
          ),
          IconButton(
            tooltip: l10n.homeSmartViewsTooltip,
            icon: const Icon(Icons.grid_view_rounded, size: 20),
            onPressed: () => GlobalSearchScreen.open(
              context,
              initialFilter: SmartViewFilter.today,
              autofocusSearch: false,
            ),
          ),
          IconButton(
            tooltip: _searching ? l10n.homeCloseSearchTooltip : l10n.commonSearch,
            icon: Icon(
              _searching ? Icons.close_rounded : Icons.search_rounded,
              size: 21,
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
          IconButton(
            tooltip: l10n.homeSyncNowTooltip,
            icon: controller.isSyncing
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.textSecondary,
                    ),
                  )
                : const Icon(Icons.sync_rounded, size: 20),
            onPressed: controller.isSyncing ? null : controller.refreshAll,
          ),
          if (activeList != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_horiz_rounded, size: 22),
              onSelected: (value) {
                if (value == 'rename') {
                  _showListNameDialog(controller, existing: activeList);
                } else if (value == 'reorder') {
                  _showReorderListsSheet(controller);
                } else if (value == 'delete') {
                  _confirmDeleteList(controller, activeList);
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'rename',
                  child: Row(
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: palette.textSecondary,
                      ),
                      const SizedBox(width: 12),
                      Text(l10n.homeRenameList),
                    ],
                  ),
                ),
                if (controller.taskLists.length > 1)
                  PopupMenuItem(
                    value: 'reorder',
                    child: Row(
                      children: [
                        Icon(
                          Icons.swap_vert_rounded,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                        const SizedBox(width: 12),
                        Text(l10n.homeReorderLists),
                      ],
                    ),
                  ),
                PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: palette.danger,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        l10n.homeDeleteList,
                        style: TextStyle(color: palette.danger),
                      ),
                    ],
                  ),
                ),
              ],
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
                Expanded(
                  child: ReorderableListView.builder(
                    scrollDirection: Axis.horizontal,
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(left: 16, top: 6, bottom: 6),
                    itemCount: controller.taskLists.length,
                    proxyDecorator: _buildReorderProxy,
                    onReorderStart: (_) => HapticFeedback.lightImpact(),
                    onReorderItem: (oldIndex, newIndex) =>
                        controller.reorderTaskLists(
                      oldIndex,
                      newIndex,
                      adjustNewIndex: false,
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
                            selected: list.id == activeList?.id,
                            onTap: () => controller.selectTaskList(list.id),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 6, 16, 6),
                  child: _ListTabChip(
                    label: l10n.homeNewList,
                    icon: Icons.add_rounded,
                    selected: false,
                    isAction: true,
                    onTap: () => _showListNameDialog(controller),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          // Status filter chips + List / Board view toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: _isBoardView
                      ? Row(
                          children: [
                            Icon(
                              Icons.drag_indicator_rounded,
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
                        )
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _StatusFilterChip(
                                label: l10n.homeFilterAll,
                                count: pending.length + completed.length,
                                selected: _statusFilter == null,
                                color: palette.accent,
                                onTap: () =>
                                    setState(() => _statusFilter = null),
                              ),
                              const SizedBox(width: 6),
                              _StatusFilterChip(
                                label: TaskStatus.inProgress
                                    .localizedLabel(l10n),
                                count: inProgress.length,
                                selected:
                                    _statusFilter == TaskStatus.inProgress,
                                color: TaskStatus.inProgress.color,
                                onTap: () => setState(
                                  () => _statusFilter =
                                      _statusFilter == TaskStatus.inProgress
                                          ? null
                                          : TaskStatus.inProgress,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StatusFilterChip(
                                label: TaskStatus.todo.localizedLabel(l10n),
                                count: todo.length,
                                selected: _statusFilter == TaskStatus.todo,
                                color: TaskStatus.todo.color,
                                onTap: () => setState(
                                  () => _statusFilter =
                                      _statusFilter == TaskStatus.todo
                                          ? null
                                          : TaskStatus.todo,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StatusFilterChip(
                                label: TaskStatus.blocked.localizedLabel(l10n),
                                count: blocked.length,
                                selected: _statusFilter == TaskStatus.blocked,
                                color: TaskStatus.blocked.color,
                                onTap: () => setState(
                                  () => _statusFilter =
                                      _statusFilter == TaskStatus.blocked
                                          ? null
                                          : TaskStatus.blocked,
                                ),
                              ),
                              const SizedBox(width: 6),
                              _StatusFilterChip(
                                label: TaskStatus.done.localizedLabel(l10n),
                                count: completed.length,
                                selected: _statusFilter == TaskStatus.done,
                                color: TaskStatus.done.color,
                                onTap: () => setState(
                                  () => _statusFilter =
                                      _statusFilter == TaskStatus.done
                                          ? null
                                          : TaskStatus.done,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: palette.hairline),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ViewModeButton(
                        icon: Icons.view_agenda_outlined,
                        tooltip: l10n.homeViewListTooltip,
                        selected: !_isBoardView,
                        onTap: () {
                          if (_isBoardView) {
                            HapticFeedback.selectionClick();
                            setState(() => _isBoardView = false);
                          }
                        },
                      ),
                      _ViewModeButton(
                        icon: Icons.view_kanban_outlined,
                        tooltip: l10n.homeViewBoardTooltip,
                        selected: _isBoardView,
                        onTap: () {
                          if (!_isBoardView) {
                            HapticFeedback.selectionClick();
                            setState(() => _isBoardView = true);
                          }
                        },
                      ),
                    ],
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
                    todoTasks: todo,
                    inProgressTasks: inProgress,
                    blockedTasks: blocked,
                    doneTasks: completed,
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
                    onRefresh: controller.refreshAll,
                    child: pending.isEmpty &&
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
                                        Container(
                                          width: 44,
                                          height: 44,
                                          decoration: shape.cardDecoration(
                                            palette,
                                            radiusOverride:
                                                shape.cardRadius.clamp(4, 16),
                                            showShadow: false,
                                          ),
                                          child: Icon(
                                            _searching
                                                ? Icons.search_off_rounded
                                                : Icons.check_rounded,
                                            size: 20,
                                            color: palette.textMuted,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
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
                            : (_searching || hasProgressGroups)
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
                                        for (final task in pending)
                                          _buildTaskTile(controller, task),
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
                                    itemCount: pending.length,
                                    proxyDecorator: _buildReorderProxy,
                                    onReorderStart: (_) =>
                                        HapticFeedback.lightImpact(),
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
                                        borderRadius: BorderRadius.circular(8),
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
                                  icon: Icons.calendar_today_outlined,
                                  label: DateFormat('EEE, d MMM')
                                      .format(preview.due!),
                                  color: palette.accent,
                                ),
                              if (preview.dueTime != null)
                                _QuickAddChip(
                                  icon: Icons.alarm_rounded,
                                  label: preview.dueTime!,
                                  color: palette.accent,
                                ),
                              if (preview.priority != TaskPriority.none)
                                _QuickAddChip(
                                  icon: Icons.flag_rounded,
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
                                  icon: Icons.star_rounded,
                                  label: l10n.homeStarredChip,
                                  color: const Color(0xFFF59E0B),
                                ),
                              for (final tag in preview.tags)
                                _QuickAddChip(
                                  icon: Icons.tag_rounded,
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
                                Icons.tune_rounded,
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
                                  Icons.arrow_upward_rounded,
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
    this.isAction = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final bool isAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final chipRadius = shape.borderRadiusOf(shape.chipRadius.clamp(2, 12));
    final bgColor = selected ? palette.textPrimary : Colors.transparent;
    final fgColor = selected
        ? palette.surface
        : isAction
            ? palette.textMuted
            : palette.textSecondary;

    return InkWell(
      borderRadius: chipRadius,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isAction ? 10 : 12,
          vertical: 6,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: chipRadius,
          border: isAction
              ? Border.all(color: palette.hairline)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fgColor),
              const SizedBox(width: 4),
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

class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? color.withValues(alpha: 0.45)
                : palette.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: selected ? color : color.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected ? color : palette.textSecondary,
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  color: selected ? color : palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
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
