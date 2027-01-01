import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../models/task_list_model.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import 'app_feedback.dart';
import 'misa_mascot.dart';
import 'task_list_icons.dart';

/// Modal bottom drawer for managing active and archived task lists.
class TaskListsDrawerSheet extends StatefulWidget {
  const TaskListsDrawerSheet({
    super.key,
    required this.onCreateList,
    required this.onRenameList,
    required this.onDeleteList,
    this.initialTab = 0,
  });

  final Future<void> Function(TasksController controller) onCreateList;
  final Future<void> Function(TasksController controller, TaskListModel list)
      onRenameList;
  final Future<void> Function(TasksController controller, TaskListModel list)
      onDeleteList;
  final int initialTab;

  static Future<void> show(
    BuildContext context, {
    required Future<void> Function(TasksController controller) onCreateList,
    required Future<void> Function(
      TasksController controller,
      TaskListModel list,
    ) onRenameList,
    required Future<void> Function(
      TasksController controller,
      TaskListModel list,
    ) onDeleteList,
    int initialTab = 0,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TaskListsDrawerSheet(
        onCreateList: onCreateList,
        onRenameList: onRenameList,
        onDeleteList: onDeleteList,
        initialTab: initialTab,
      ),
    );
  }

  @override
  State<TaskListsDrawerSheet> createState() => _TaskListsDrawerSheetState();
}

class _TaskListsDrawerSheetState extends State<TaskListsDrawerSheet> {
  late int _selectedTab;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab;
  }

  Future<void> _handleArchive(
    TasksController controller,
    TaskListModel list,
  ) async {
    final l10n = AppLocalizations.of(context);
    await controller.setTaskListArchived(list.id, true);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    AppFeedback.showUndo(
      context,
      message: l10n.homeArchivedListToast(list.title),
      actionLabel: l10n.commonUndo,
      icon: LucideIcons.archive,
      iconColor: context.palette.accent,
      onAction: () => controller.setTaskListArchived(list.id, false),
    );
  }

  Future<void> _handleRestore(
    TasksController controller,
    TaskListModel list,
  ) async {
    final l10n = AppLocalizations.of(context);
    await controller.setTaskListArchived(list.id, false);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    AppFeedback.showUndo(
      context,
      message: l10n.homeRestoredListToast(list.title),
      actionLabel: l10n.commonUndo,
      icon: LucideIcons.archiveRestore,
      iconColor: context.palette.success,
      onAction: () => controller.setTaskListArchived(list.id, true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<TasksController>();
    final activeLists = controller.taskLists;
    final archivedLists = controller.archivedTaskLists;
    final maxHeight = MediaQuery.of(context).size.height * 0.78;
    final minHeight = MediaQuery.of(context).size.height * 0.42;

    return Container(
      constraints: BoxConstraints(
        maxHeight: maxHeight,
        minHeight: minHeight,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: palette.hairline),
          left: BorderSide(color: palette.hairline),
          right: BorderSide(color: palette.hairline),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.textMuted.withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      LucideIcons.layoutList,
                      size: 18,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.homeTaskListsDrawerTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => widget.onCreateList(controller),
                    style: FilledButton.styleFrom(
                      backgroundColor: palette.accent,
                      foregroundColor: palette.onAccent,
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: shape.outlinedBorder(
                        shape.buttonRadius.clamp(6, 12),
                      ),
                    ),
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: Text(l10n.homeNewList),
                  ),
                ],
              ),
            ),
            // Segmented tab switcher (Active / Archived)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.hairline),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _DrawerTabButton(
                        icon: LucideIcons.list,
                        label: l10n.homeActiveListsTab,
                        count: activeLists.length,
                        selected: _selectedTab == 0,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTab = 0);
                        },
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: _DrawerTabButton(
                        icon: LucideIcons.archive,
                        label: l10n.homeArchivedListsTab,
                        count: archivedLists.length,
                        selected: _selectedTab == 1,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedTab = 1);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Divider(color: palette.hairline, height: 1),
            // Content
            Flexible(
              child: _selectedTab == 0
                  ? _buildActiveTab(context, controller, activeLists)
                  : _buildArchivedTab(context, controller, archivedLists),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTab(
    BuildContext context,
    TasksController controller,
    List<TaskListModel> lists,
  ) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    if (lists.isEmpty) {
      return _DrawerEmptyState(
        icon: LucideIcons.layoutList,
        misaPose: MisaPose.sitting,
        misaExpression: MisaExpression.thinking,
        title: l10n.homeEmptyActiveListsTitle,
        subtitle: l10n.homeEmptyActiveListsSubtitle,
        actionLabel: l10n.homeCreateListCta,
        actionIcon: LucideIcons.plus,
        onAction: () => widget.onCreateList(controller),
      );
    }

    return ReorderableListView.builder(
      shrinkWrap: true,
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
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
      onReorderItem: (oldIndex, newIndex) => controller.reorderTaskLists(
        oldIndex,
        newIndex,
        adjustNewIndex: false,
      ),
      itemBuilder: (context, index) {
        final list = lists[index];
        final isActive = list.id == controller.activeList?.id;
        final canDelete = lists.length > 1;

        return ReorderableDelayedDragStartListener(
          key: ValueKey('drawer_active_list_${list.id}'),
          index: index,
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.cardRadius.clamp(8, 16),
              colorOverride: isActive
                  ? palette.accent.withValues(alpha: palette.isDark ? 0.14 : 0.07)
                  : palette.canvas,
              borderColorOverride: isActive
                  ? palette.accent.withValues(alpha: 0.45)
                  : palette.hairline,
              showShadow: false,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(shape.cardRadius.clamp(8, 16)),
              onTap: () {
                controller.selectTaskList(list.id);
                Navigator.of(context).pop();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                child: Row(
                  children: [
                    if (lists.length > 1)
                      ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Icon(
                            LucideIcons.gripVertical,
                            size: 18,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: isActive
                            ? palette.accent.withValues(alpha: 0.16)
                            : palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        taskListIconForKey(list.icon),
                        size: 15,
                        color: isActive ? palette.accent : palette.textMuted,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        list.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive
                              ? palette.accent
                              : palette.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.homeRenameList,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.squarePen,
                        size: 16,
                        color: palette.textSecondary,
                      ),
                      onPressed: () => widget.onRenameList(controller, list),
                    ),
                    IconButton(
                      tooltip: l10n.homeArchiveList,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.archive,
                        size: 16,
                        color: palette.textSecondary,
                      ),
                      onPressed: () => _handleArchive(controller, list),
                    ),
                    IconButton(
                      tooltip: l10n.homeDeleteList,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        LucideIcons.trash2,
                        size: 16,
                        color: canDelete
                            ? palette.danger
                            : palette.textMuted.withValues(alpha: 0.35),
                      ),
                      onPressed: canDelete
                          ? () => widget.onDeleteList(controller, list)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildArchivedTab(
    BuildContext context,
    TasksController controller,
    List<TaskListModel> lists,
  ) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    if (lists.isEmpty) {
      return _DrawerEmptyState(
        icon: LucideIcons.archive,
        misaPose: MisaPose.sitting,
        misaExpression: MisaExpression.happy,
        title: l10n.homeEmptyArchivedListsTitle,
        subtitle: l10n.homeEmptyArchivedListsSubtitle,
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: lists.length,
      itemBuilder: (context, index) {
        final list = lists[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
          decoration: shape.cardDecoration(
            palette,
            radiusOverride: shape.cardRadius.clamp(8, 16),
            colorOverride: palette.canvas,
            borderColorOverride: palette.hairline,
            showShadow: false,
          ),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  taskListIconForKey(list.icon),
                  size: 15,
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  list.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.homeUnarchiveList,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  LucideIcons.archiveRestore,
                  size: 17,
                  color: palette.accent,
                ),
                onPressed: () => _handleRestore(controller, list),
              ),
              IconButton(
                tooltip: l10n.homeDeleteList,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  LucideIcons.trash2,
                  size: 16,
                  color: palette.danger,
                ),
                onPressed: () => widget.onDeleteList(controller, list),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _DrawerTabButton extends StatelessWidget {
  const _DrawerTabButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: selected ? Border.all(color: palette.hairline) : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? palette.textPrimary : palette.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? palette.textPrimary : palette.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: selected
                    ? palette.accent.withValues(alpha: 0.14)
                    : palette.canvas,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? palette.accent : palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerEmptyState extends StatelessWidget {
  const _DrawerEmptyState({
    required this.icon,
    required this.misaPose,
    required this.misaExpression,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  final IconData icon;
  final MisaPose misaPose;
  final MisaExpression misaExpression;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 28, 28, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (shape.showsMisa)
              MisaMascot(
                size: 112,
                pose: misaPose,
                expression: misaExpression,
                animation: MisaAnimation.idle,
              )
            else
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: palette.accent,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: palette.accent,
                  foregroundColor: palette.onAccent,
                  shape: shape.outlinedBorder(
                    shape.buttonRadius.clamp(6, 12),
                  ),
                ),
                icon: Icon(actionIcon ?? LucideIcons.plus, size: 16),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
