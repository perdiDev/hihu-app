import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../providers/tasks_controller.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_tile.dart';
import 'widget_settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _quickAddController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  bool _searching = false;
  bool _showCompletedSection = false;

  @override
  void dispose() {
    _quickAddController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _submitQuickAdd(TasksController controller) async {
    final text = _quickAddController.text.trim();
    if (text.isEmpty) return;
    _quickAddController.clear();
    await controller.addTask(title: text);
  }

  Future<void> _openEditor(
    TasksController controller, {
    TaskItemModel? existing,
  }) async {
    final activeId = controller.activeListId;
    if (activeId == null) return;

    final result = await TaskEditorSheet.show(
      context,
      taskLists: controller.taskLists,
      initialListId: activeId,
      existingTask: existing,
    );
    if (result == null) return;

    if (existing != null) {
      await controller.updateTask(
        existing.copyWith(
          title: result.title,
          notes: result.notes,
          priority: result.priority,
          due: result.due,
          clearDue: result.due == null,
        ),
      );
    } else {
      await controller.addTask(
        title: result.title,
        taskListId: result.taskListId,
        notes: result.notes,
        priority: result.priority,
        due: result.due,
      );
    }
  }

  Future<void> _showListNameDialog(
    TasksController controller, {
    TaskListModel? existing,
  }) async {
    final textController = TextEditingController(text: existing?.title ?? '');
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'New Task List' : 'Rename List'),
        content: TextField(
          controller: textController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Work, Personal, Groceries',
            border: OutlineInputBorder(),
          ),
          textInputAction: TextInputAction.done,
          onSubmitted: (val) => Navigator.of(ctx).pop(val.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textController.text.trim()),
            child: Text(existing == null ? 'Create' : 'Save'),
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

  Future<void> _confirmDeleteList(
    TasksController controller,
    TaskListModel list,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task List?'),
        content: Text('All tasks inside "${list.title}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteTaskList(list.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.watch<TasksController>();
    final pending = controller.pendingTasks;
    final completed = controller.completedTasks;
    final activeList = controller.activeList;

    return Scaffold(
      appBar: AppBar(
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search tasks...',
                  border: InputBorder.none,
                ),
                onChanged: controller.setSearchQuery,
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(activeList?.title ?? 'GTask Widget'),
                  if (controller.lastSyncedAt != null)
                    Text(
                      'Synced ${DateFormat('HH:mm').format(controller.lastSyncedAt!)}',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search',
            icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded),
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
            tooltip: 'Sync now',
            icon: controller.isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync_rounded),
            onPressed: controller.isSyncing ? null : controller.refreshAll,
          ),
          IconButton(
            tooltip: 'Widget customization',
            icon: const Icon(Icons.widgets_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const WidgetSettingsScreen(),
                ),
              );
            },
          ),
          if (activeList != null)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'rename') {
                  _showListNameDialog(controller, existing: activeList);
                } else if (value == 'delete') {
                  _confirmDeleteList(controller, activeList);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'rename',
                  child: ListTile(
                    leading: Icon(Icons.edit_outlined),
                    title: Text('Rename list'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline_rounded),
                    title: Text('Delete list'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: Column(
        children: [
          // Task Lists horizontal chips
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final list in controller.taskLists)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(list.title),
                      selected: list.id == activeList?.id,
                      onSelected: (_) => controller.selectTaskList(list.id),
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New List'),
                  onPressed: () => _showListNameDialog(controller),
                ),
              ],
            ),
          ),
          if (controller.errorMessage != null)
            MaterialBanner(
              content: Text(controller.errorMessage!),
              backgroundColor: theme.colorScheme.errorContainer,
              actions: [
                TextButton(
                  onPressed: controller.clearError,
                  child: const Text('Dismiss'),
                ),
              ],
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: controller.refreshAll,
              child: pending.isEmpty && completed.isEmpty
                  ? ListView(
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.45,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.task_alt_rounded,
                                  size: 54,
                                  color: theme.colorScheme.outline,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  _searching
                                      ? 'No matching tasks'
                                      : 'All clear! Add a task below.',
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.only(top: 6, bottom: 96),
                      children: [
                        for (final task in pending)
                          TaskTile(
                            task: task,
                            compact: controller.widgetConfig.compactMode,
                            onToggle: () =>
                                controller.toggleTaskCompletion(task),
                            onEdit: () => _openEditor(controller, existing: task),
                            onDelete: () async {
                              final deleted = await controller.deleteTask(task);
                              if (!context.mounted || deleted == null) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Deleted "${deleted.title}"'),
                                  action: SnackBarAction(
                                    label: 'Undo',
                                    onPressed: () {
                                      controller.addTask(
                                        title: deleted.title,
                                        taskListId: deleted.taskListId,
                                        notes: deleted.notes,
                                        priority: deleted.priority,
                                        due: deleted.due,
                                      );
                                    },
                                  ),
                                ),
                              );
                            },
                            onToggleSubtask: (sub) =>
                                controller.toggleTaskCompletion(sub),
                            onAddSubtask: (title) => controller.addTask(
                              title: title,
                              taskListId: task.taskListId,
                              parentId: task.id,
                            ),
                            onDeleteSubtask: (sub) => controller.deleteTask(sub),
                          ),
                        if (completed.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(10),
                              onTap: () => setState(
                                () => _showCompletedSection =
                                    !_showCompletedSection,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 10,
                                ),
                                child: Row(
                                  children: [
                                    Text(
                                      'Completed (${completed.length})',
                                      style:
                                          theme.textTheme.titleSmall?.copyWith(
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const Spacer(),
                                    Icon(
                                      _showCompletedSection
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (_showCompletedSection)
                            for (final task in completed)
                              TaskTile(
                                task: task,
                                compact: true,
                                onToggle: () =>
                                    controller.toggleTaskCompletion(task),
                                onEdit: () =>
                                    _openEditor(controller, existing: task),
                                onDelete: () => controller.deleteTask(task),
                                onToggleSubtask: (sub) =>
                                    controller.toggleTaskCompletion(sub),
                                onAddSubtask: (title) => controller.addTask(
                                  title: title,
                                  taskListId: task.taskListId,
                                  parentId: task.id,
                                ),
                                onDeleteSubtask: (sub) =>
                                    controller.deleteTask(sub),
                              ),
                        ],
                      ],
                    ),
            ),
          ),
          // Quick-add bar at the bottom
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                border: Border(
                  top: BorderSide(
                    color:
                        theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _quickAddController,
                      decoration: const InputDecoration(
                        hintText: 'Quick add task...',
                        border: OutlineInputBorder(),
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submitQuickAdd(controller),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: 'Add with details',
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => _openEditor(controller),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filled(
                    tooltip: 'Add task',
                    icon: const Icon(Icons.add_rounded),
                    onPressed: () => _submitQuickAdd(controller),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
