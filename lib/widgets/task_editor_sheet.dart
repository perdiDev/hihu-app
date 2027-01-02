import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import 'app_date_picker.dart';
import 'entity_links_bar.dart';
import 'modern_dropdown_field.dart';
import 'recurring_delete_dialog.dart';

enum TaskEditorAction { save, delete }

class TaskEditorResult {
  const TaskEditorResult({
    this.action = TaskEditorAction.save,
    required this.title,
    required this.notes,
    required this.priority,
    this.status = TaskStatus.todo,
    required this.taskListId,
    this.due,
    this.dueTime,
    this.repeatDays = const [],
    this.recurrence,
    this.isStarred = false,
    this.remindBeforeMinutes = 60,
    this.recurringDeleteScope,
    this.deleteAnchorDate,
  });

  const TaskEditorResult.deleted({
    this.recurringDeleteScope,
    this.deleteAnchorDate,
  })  : action = TaskEditorAction.delete,
        title = '',
        notes = '',
        priority = TaskPriority.none,
        status = TaskStatus.todo,
        taskListId = '',
        due = null,
        dueTime = null,
        repeatDays = const [],
        recurrence = null,
        isStarred = false,
        remindBeforeMinutes = 60;

  final TaskEditorAction action;
  final String title;
  final String notes;
  final TaskPriority priority;
  final TaskStatus status;
  final String taskListId;
  final DateTime? due;
  final String? dueTime;
  final List<int> repeatDays;
  final TaskRecurrence? recurrence;
  final bool isStarred;
  final int remindBeforeMinutes;
  final RecurringDeleteScope? recurringDeleteScope;
  final DateTime? deleteAnchorDate;

  bool get isDeleted => action == TaskEditorAction.delete;
}

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.taskLists,
    required this.initialListId,
    this.existingTask,
    this.initialTitle,
    this.initialNotes,
    this.initialPriority,
    this.initialStatus,
    this.initialDue,
    this.initialDueTime,
    this.initialIsStarred = false,
    this.startInEditMode = false,
    this.deleteAnchorDate,
    this.onAddSubtask,
    this.onToggleSubtask,
    this.onDeleteSubtask,
  });

  final List<TaskListModel> taskLists;
  final String initialListId;
  final TaskItemModel? existingTask;
  final String? initialTitle;
  final String? initialNotes;
  final TaskPriority? initialPriority;
  final TaskStatus? initialStatus;
  final DateTime? initialDue;
  final String? initialDueTime;
  final bool initialIsStarred;
  final bool startInEditMode;
  final DateTime? deleteAnchorDate;
  final ValueChanged<String>? onAddSubtask;
  final ValueChanged<TaskItemModel>? onToggleSubtask;
  final ValueChanged<TaskItemModel>? onDeleteSubtask;

  static Future<TaskEditorResult?> show(
    BuildContext context, {
    required List<TaskListModel> taskLists,
    required String initialListId,
    TaskItemModel? existingTask,
    String? initialTitle,
    String? initialNotes,
    TaskPriority? initialPriority,
    TaskStatus? initialStatus,
    DateTime? initialDue,
    String? initialDueTime,
    bool initialIsStarred = false,
    bool startInEditMode = false,
    DateTime? deleteAnchorDate,
    ValueChanged<String>? onAddSubtask,
    ValueChanged<TaskItemModel>? onToggleSubtask,
    ValueChanged<TaskItemModel>? onDeleteSubtask,
  }) {
    return showModalBottomSheet<TaskEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        taskLists: taskLists,
        initialListId: initialListId,
        existingTask: existingTask,
        initialTitle: initialTitle,
        initialNotes: initialNotes,
        initialPriority: initialPriority,
        initialStatus: initialStatus,
        initialDue: initialDue,
        initialDueTime: initialDueTime,
        initialIsStarred: initialIsStarred,
        startInEditMode: startInEditMode,
        deleteAnchorDate: deleteAnchorDate,
        onAddSubtask: onAddSubtask,
        onToggleSubtask: onToggleSubtask,
        onDeleteSubtask: onDeleteSubtask,
      ),
    );
  }

  /// Applies a [TaskEditorResult] (update, move, or delete) for an existing
  /// task on [controller] and shows consistent feedback snackbars.
  static Future<void> applyExistingResult(
    BuildContext context,
    TasksController controller, {
    required TaskItemModel existing,
    required TaskEditorResult result,
  }) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();

    if (result.isDeleted) {
      if (existing.hasRepeat && result.recurringDeleteScope != null) {
        final now = DateTime.now();
        final anchor = result.deleteAnchorDate ??
            (existing.due != null && !existing.isRecurringCompletedToday(now)
                ? existing.due!
                : DateTime(now.year, now.month, now.day));
        switch (result.recurringDeleteScope!) {
          case RecurringDeleteScope.thisOnly:
            await controller.deleteRecurringTask(
              existing,
              anchorDate: anchor,
              mode: 'thisOnly',
            );
            messenger?.showSnackBar(
              SnackBar(
                content: Text(
                  l10n.homeSkippedDate(
                    DateFormat('EEE, d MMM', localeTag).format(anchor),
                  ),
                ),
              ),
            );
            return;
          case RecurringDeleteScope.thisAndFollowing:
            await controller.deleteRecurringTask(
              existing,
              anchorDate: anchor,
              mode: 'thisAndFollowing',
            );
            messenger?.showSnackBar(
              SnackBar(content: Text(l10n.homeStoppedRepeating)),
            );
            return;
          case RecurringDeleteScope.allIncludingPrevious:
            await controller.deleteTask(existing);
            messenger?.showSnackBar(
              SnackBar(
                content: Text(l10n.trashMovedToTrashFeedback(existing.title)),
                action: SnackBarAction(
                  label: l10n.commonUndo,
                  onPressed: () => controller.restoreTrashedTask(existing.id),
                ),
              ),
            );
            return;
        }
      }

      await controller.deleteTask(existing);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(l10n.trashMovedToTrashFeedback(existing.title)),
          action: SnackBarAction(
            label: l10n.commonUndo,
            onPressed: () => controller.restoreTrashedTask(existing.id),
          ),
        ),
      );
      return;
    }

    final updated = existing.copyWith(
      title: result.title,
      notes: result.notes,
      priority: result.priority,
      status: result.status,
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
      final targetList = controller.taskLists
          .where((l) => l.id == result.taskListId)
          .firstOrNull;
      final moved = await controller.moveTaskToList(
        existing,
        targetListId: result.taskListId,
        updatedValues: updated,
      );
      if (moved != null && targetList != null) {
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.homeMovedToList(targetList.title))),
        );
      }
    } else {
      await controller.updateTask(updated);
    }
  }

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  final TextEditingController _subtaskController = TextEditingController();
  late final FocusNode _titleFocus;
  late final FocusNode _notesFocus;
  List<TaskItemModel> _subtasks = const [];
  bool _addingSubtask = false;
  late TaskPriority _priority;
  late TaskStatus _status;
  late String _selectedListId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  late List<int> _repeatDays;
  RecurrenceFrequency? _repeatFrequency;
  int _repeatInterval = 1;
  int _repeatDayOfMonth = 1;
  DateTime? _repeatStartDate;
  RecurrenceEndType _repeatEndType = RecurrenceEndType.never;
  DateTime? _repeatEndDate;
  int _repeatMaxOccurrences = 10;
  int _repeatCompletedCount = 0;
  late bool _isStarred;
  late int _remindBeforeMinutes;
  late bool _isViewMode;

  static const _weekdayButtons = [
    (day: 1, label: 'M'),
    (day: 2, label: 'T'),
    (day: 3, label: 'W'),
    (day: 4, label: 'T'),
    (day: 5, label: 'F'),
    (day: 6, label: 'S'),
    (day: 7, label: 'S'),
  ];

  static const _windowPresets = [
    (minutes: 15, label: '15m'),
    (minutes: 30, label: '30m'),
    (minutes: 60, label: '1h'),
    (minutes: 120, label: '2h'),
    (minutes: 0, label: 'Always'),
  ];

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _notesController = TextEditingController();
    _titleFocus = FocusNode()..addListener(_handleFieldFocusChange);
    _notesFocus = FocusNode()..addListener(_handleFieldFocusChange);
    _isViewMode = widget.existingTask != null && !widget.startInEditMode;
    _initFieldsFromTask();
  }

  void _handleFieldFocusChange() {
    if (mounted) setState(() {});
  }

  void _initFieldsFromTask() {
    final task = widget.existingTask;
    _titleController.text = task?.title ?? widget.initialTitle ?? '';
    _notesController.text = task?.notes ?? widget.initialNotes ?? '';
    _priority = task?.priority ?? widget.initialPriority ?? TaskPriority.none;
    _status = task?.effectiveStatus ?? widget.initialStatus ?? TaskStatus.todo;
    _selectedListId = task?.taskListId ?? widget.initialListId;
    _dueDate = task?.due ?? widget.initialDue;
    _dueTime = _parseTimeOfDay(task?.dueTime ?? widget.initialDueTime);
    final existingRec = task?.effectiveRecurrence;
    if (existingRec != null) {
      _repeatFrequency = existingRec.frequency;
      _repeatInterval = existingRec.safeInterval;
      _repeatDays = List<int>.from(existingRec.normalizedDays);
      _repeatDayOfMonth =
          existingRec.dayOfMonth ?? (task?.due?.day ?? DateTime.now().day);
      _repeatStartDate = existingRec.startDate ?? task?.due;
      _repeatEndType = existingRec.endType;
      _repeatEndDate = existingRec.endDate;
      _repeatMaxOccurrences = existingRec.maxOccurrences ?? 10;
      _repeatCompletedCount = existingRec.safeCompletedCount;
    } else {
      _repeatFrequency = null;
      _repeatDays = const [];
      _repeatDayOfMonth = (task?.due ?? widget.initialDue ?? DateTime.now()).day;
      _repeatStartDate = null;
      _repeatEndType = RecurrenceEndType.never;
      _repeatEndDate = null;
      _repeatMaxOccurrences = 10;
      _repeatCompletedCount = 0;
    }
    _isStarred = task?.isStarred ?? widget.initialIsStarred;
    _remindBeforeMinutes = task?.remindBeforeMinutes ?? 60;
    _subtasks = List<TaskItemModel>.from(task?.subtasks ?? const []);
  }

  void _enterEditMode() {
    setState(() => _isViewMode = false);
  }

  void _exitEditMode() {
    FocusScope.of(context).unfocus();
    setState(() {
      _initFieldsFromTask();
      _isViewMode = true;
    });
  }

  Future<void> _handleDelete() async {
    final task = widget.existingTask;
    if (task == null) return;

    if (task.hasRepeat) {
      final now = DateTime.now();
      final anchor = widget.deleteAnchorDate ??
          (task.due != null && !task.isRecurringCompletedToday(now)
              ? task.due!
              : DateTime(now.year, now.month, now.day));
      final scope = await showRecurringDeleteDialog(
        context,
        taskTitle: task.title,
        anchorDate: anchor,
      );
      if (scope == null || !mounted) return;
      Navigator.of(context).pop(
        TaskEditorResult.deleted(
          recurringDeleteScope: scope,
          deleteAnchorDate: anchor,
        ),
      );
      return;
    }

    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.taskViewDeleteTitle),
        content: Text(l10n.taskViewDeleteMessage(task.title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.of(context).pop(const TaskEditorResult.deleted());
    }
  }

  TaskRecurrence? _buildRecurrence() {
    final freq = _repeatFrequency;
    if (freq == null) return null;
    final start = _repeatStartDate ?? _dueDate;
    return TaskRecurrence(
      frequency: freq,
      interval: _repeatInterval < 1 ? 1 : _repeatInterval,
      daysOfWeek: freq == RecurrenceFrequency.week
          ? TaskRecurrence.normalizeWeekdays(_repeatDays)
          : const [],
      dayOfMonth: freq == RecurrenceFrequency.month ? _repeatDayOfMonth : null,
      startDate: start,
      endType: _repeatEndType,
      endDate:
          _repeatEndType == RecurrenceEndType.onDate ? _repeatEndDate : null,
      maxOccurrences: _repeatEndType == RecurrenceEndType.afterCount
          ? _repeatMaxOccurrences
          : null,
      completedCount: _repeatCompletedCount,
    );
  }

  void _selectFrequency(RecurrenceFrequency? freq) {
    setState(() {
      _repeatFrequency = freq;
      if (freq != null) {
        final anchor = _dueDate ?? DateTime.now();
        _dueDate ??= anchor;
        _repeatStartDate ??= DateTime(anchor.year, anchor.month, anchor.day);
        if (freq == RecurrenceFrequency.week && _repeatDays.isEmpty) {
          _repeatDays = [anchor.weekday];
        } else if (freq == RecurrenceFrequency.month) {
          _repeatDayOfMonth = anchor.day;
        }
      }
    });
  }

  void _toggleRepeatDay(int day) {
    setState(() {
      _repeatFrequency = RecurrenceFrequency.week;
      if (_repeatDays.contains(day)) {
        _repeatDays.remove(day);
        if (_repeatDays.isEmpty) {
          _repeatFrequency = null;
        }
      } else {
        _repeatDays.add(day);
        _repeatDays.sort();
      }
      if (_repeatFrequency != null && _dueDate == null) {
        final now = DateTime.now();
        _dueDate = now;
        _repeatStartDate ??= DateTime(now.year, now.month, now.day);
      }
    });
  }

  Future<void> _pickRepeatStartDate() async {
    final now = DateTime.now();
    final initial = _repeatStartDate ?? _dueDate ?? now;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() {
        _repeatStartDate = picked;
        _dueDate ??= picked;
        if (_repeatEndDate != null && _repeatEndDate!.isBefore(picked)) {
          _repeatEndDate = picked;
        }
      });
    }
  }

  Future<void> _pickRepeatEndDate() async {
    final now = DateTime.now();
    final start = _repeatStartDate ?? _dueDate ?? now;
    final initial = (_repeatEndDate != null && !_repeatEndDate!.isBefore(start))
        ? _repeatEndDate!
        : start.add(const Duration(days: 30));
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: start,
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() {
        _repeatEndType = RecurrenceEndType.onDate;
        _repeatEndDate = picked;
      });
    }
  }

  TimeOfDay? _parseTimeOfDay(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    final parts = raw.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  String? _formatTimeOfDay(TimeOfDay? time) {
    if (time == null) return null;
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  void dispose() {
    _titleFocus.removeListener(_handleFieldFocusChange);
    _notesFocus.removeListener(_handleFieldFocusChange);
    _titleFocus.dispose();
    _notesFocus.dispose();
    _titleController.dispose();
    _notesController.dispose();
    _subtaskController.dispose();
    super.dispose();
  }

  void _submitSubtask() {
    final text = _subtaskController.text.trim();
    final parent = widget.existingTask;
    if (text.isEmpty || parent == null || widget.onAddSubtask == null) return;
    widget.onAddSubtask!(text);
    setState(() {
      _subtasks = [
        ..._subtasks,
        TaskItemModel(
          id: 'temp_${DateTime.now().microsecondsSinceEpoch}',
          taskListId: parent.taskListId,
          parent: parent.id,
          title: text,
        ),
      ];
      _subtaskController.clear();
      _addingSubtask = false;
    });
  }

  void _handleToggleSubtask(int index) {
    final sub = _subtasks[index];
    widget.onToggleSubtask?.call(sub);
    setState(() {
      final updated = List<TaskItemModel>.from(_subtasks);
      updated[index] = sub.copyWith(isCompleted: !sub.isCompleted);
      _subtasks = updated;
    });
  }

  void _handleDeleteSubtask(int index) {
    final sub = _subtasks[index];
    widget.onDeleteSubtask?.call(sub);
    setState(() {
      final updated = List<TaskItemModel>.from(_subtasks)..removeAt(index);
      _subtasks = updated;
    });
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );
    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _pickDueTime() async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? now,
    );
    if (picked != null) {
      setState(() {
        _dueDate ??= DateTime.now();
        _dueTime = picked;
      });
    }
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final recurrence = _buildRecurrence();
    Navigator.of(context).pop(
      TaskEditorResult(
        title: title,
        notes: _notesController.text.trim(),
        priority: _priority,
        status: _status,
        taskListId: _selectedListId,
        due: _dueDate,
        dueTime: _dueDate != null ? _formatTimeOfDay(_dueTime) : null,
        repeatDays: recurrence?.legacyRepeatDays ?? const [],
        recurrence: recurrence,
        isStarred: _isStarred,
        remindBeforeMinutes: _remindBeforeMinutes,
      ),
    );
  }

  String _windowLabel(int minutes, AppLocalizations l10n) {
    if (minutes <= 0) return l10n.taskEditorWindowAlways;
    for (final preset in _windowPresets) {
      if (preset.minutes == minutes) return preset.label;
    }
    return '${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: _isViewMode && widget.existingTask != null
          ? _buildViewMode(
              context,
              theme,
              palette,
              l10n,
              widget.existingTask!,
            )
          : _buildEditMode(context, theme, palette, l10n, bottomInset),
    );
  }

  Widget _buildViewMode(
    BuildContext context,
    ThemeData theme,
    AppPalette palette,
    AppLocalizations l10n,
    TaskItemModel task,
  ) {
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final isVisuallyCompleted =
        task.isCompleted || task.isRecurringCompletedToday();
    final cleanNotes = LinkAndTagUtils.stripLinks(task.notes);
    final hasLinks = LinkAndTagUtils.extractLinks(task.notes).isNotEmpty ||
        LinkAndTagUtils.extractUrls(task.notes).isNotEmpty;
    final tags = LinkAndTagUtils.extractTags('${task.title} ${task.notes}');
    final matchingList = widget.taskLists
        .where((l) => l.id == task.taskListId)
        .firstOrNull;

    final detailRows = <Widget>[];
    if (matchingList != null && widget.taskLists.length > 1) {
      detailRows.add(
        _ViewDetailRow(
          icon: LucideIcons.folder,
          label: l10n.taskEditorListLabel,
          value: matchingList.title,
        ),
      );
    }
    if (task.due != null) {
      final dateText = DateFormat('EEE, d MMM yyyy', localeTag).format(
        task.due!,
      );
      final dueDisplay =
          task.hasDueTime ? '$dateText · ${task.dueTime}' : dateText;
      final reminderHint = task.hasDueTime
          ? l10n.taskEditorReminderSet(task.dueTime!)
          : l10n.taskEditorReminderDefault;
      detailRows.add(
        _ViewDetailRow(
          icon: LucideIcons.calendar,
          iconColor: task.isOverdue ? palette.danger : palette.accent,
          label: l10n.taskViewDueLabel,
          value: dueDisplay,
          valueColor: task.isOverdue ? palette.danger : null,
          subtitle: reminderHint,
        ),
      );
    }
    if (task.hasRepeat) {
      detailRows.add(
        _ViewDetailRow(
          icon: LucideIcons.repeat,
          iconColor: palette.accent,
          label: l10n.taskViewRepeatLabel,
          value: task.repeatLabel,
        ),
      );
    }
    if (task.isStarred) {
      detailRows.add(
        _ViewDetailRow(
          icon: LucideIcons.star,
          iconColor: const Color(0xFFF59E0B),
          label: l10n.taskViewFocusPinLabel,
          value: _windowLabel(task.remindBeforeMinutes, l10n),
          subtitle: l10n.taskEditorStarredSubtitle,
        ),
      );
    }

    return Column(
      key: const ValueKey('task_view_mode'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Center(
          child: Container(
            width: 34,
            height: 4,
            decoration: BoxDecoration(
              color: palette.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              _ViewBadge(
                icon: task.effectiveStatus.icon,
                label: task.effectiveStatus.localizedLabel(l10n),
                color: task.effectiveStatus.color,
              ),
              if (!isVisuallyCompleted && task.isOverdue)
                _ViewBadge(
                  icon: LucideIcons.clock,
                  label: l10n.taskViewStatusOverdue,
                  color: palette.danger,
                ),
              if (task.priority != TaskPriority.none)
                _ViewBadge(
                  dotColor: task.priority.color,
                  label: task.priority.label,
                  color: task.priority.color,
                ),
              if (task.isStarred)
                _ViewBadge(
                  icon: LucideIcons.star,
                  label: l10n.homeStarredChip,
                  color: const Color(0xFFF59E0B),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            task.title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              height: 1.25,
              decoration:
                  isVisuallyCompleted ? TextDecoration.lineThrough : null,
              color: isVisuallyCompleted
                  ? palette.textSecondary
                  : palette.textPrimary,
            ),
          ),
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Text(
                        '#$tag',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (cleanNotes.isNotEmpty || hasLinks) ...[
            const SizedBox(height: 16),
            Text(
              l10n.taskViewNotesLabel.toUpperCase(),
              style: theme.textTheme.labelSmall?.copyWith(
                letterSpacing: 0.6,
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: context.shape.cardDecoration(
                palette,
                radiusOverride: context.shape.cardRadius.clamp(6, 16),
                colorOverride: palette.surfaceSubtle,
                showShadow: false,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (cleanNotes.isNotEmpty)
                    SelectableText(
                      cleanNotes,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                        color: palette.textPrimary,
                      ),
                    ),
                  if (cleanNotes.isNotEmpty && hasLinks)
                    const SizedBox(height: 10),
                  if (hasLinks) EntityLinksBar(text: task.notes),
                ],
              ),
            ),
          ],
          if (detailRows.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              decoration: context.shape.cardDecoration(
                palette,
                radiusOverride: context.shape.cardRadius.clamp(6, 16),
                colorOverride: palette.surfaceSubtle,
                showShadow: false,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < detailRows.length; i++) ...[
                    detailRows[i],
                    if (i < detailRows.length - 1)
                      Divider(
                        height: 1,
                        indent: 44,
                        endIndent: 14,
                        color: palette.hairline,
                      ),
                  ],
                ],
              ),
            ),
          ],
          if (_subtasks.isNotEmpty || widget.onAddSubtask != null) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  l10n.taskTileSubtasksTooltip.toUpperCase(),
                  style: theme.textTheme.labelSmall?.copyWith(
                    letterSpacing: 0.6,
                    color: palette.textMuted,
                  ),
                ),
                if (_subtasks.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: palette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${_subtasks.where((s) => s.isCompleted).length}/${_subtasks.length}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: context.shape.cardDecoration(
                palette,
                radiusOverride: context.shape.cardRadius.clamp(6, 16),
                colorOverride: palette.surfaceSubtle,
                showShadow: false,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < _subtasks.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: widget.onToggleSubtask != null
                                ? () => _handleToggleSubtask(i)
                                : null,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                _subtasks[i].isCompleted
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.circle,
                                size: 17,
                                color: _subtasks[i].isCompleted
                                    ? palette.success
                                    : palette.textMuted,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _subtasks[i].title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                decoration: _subtasks[i].isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: _subtasks[i].isCompleted
                                    ? palette.textMuted
                                    : palette.textPrimary,
                              ),
                            ),
                          ),
                          if (widget.onDeleteSubtask != null)
                            SizedBox(
                              width: 28,
                              height: 28,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  LucideIcons.x,
                                  size: 14,
                                  color: palette.textMuted,
                                ),
                                onPressed: () => _handleDeleteSubtask(i),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (i < _subtasks.length - 1 || widget.onAddSubtask != null)
                      Divider(height: 1, color: palette.hairline),
                  ],
                  if (widget.onAddSubtask != null)
                    _addingSubtask
                        ? Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Icon(
                                  LucideIcons.plus,
                                  size: 16,
                                  color: palette.accent,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _subtaskController,
                                    autofocus: true,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submitSubtask(),
                                    style: theme.textTheme.bodyMedium,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        vertical: 6,
                                      ),
                                      hintText: l10n.taskTileAddSubtaskHint,
                                      hintStyle: TextStyle(
                                        color: palette.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    LucideIcons.check,
                                    size: 16,
                                    color: palette.accent,
                                  ),
                                  onPressed: _submitSubtask,
                                ),
                                IconButton(
                                  visualDensity: VisualDensity.compact,
                                  icon: Icon(
                                    LucideIcons.x,
                                    size: 15,
                                    color: palette.textMuted,
                                  ),
                                  onPressed: () {
                                    _subtaskController.clear();
                                    setState(() => _addingSubtask = false);
                                  },
                                ),
                              ],
                            ),
                          )
                        : InkWell(
                            borderRadius: BorderRadius.circular(8),
                            onTap: () => setState(() => _addingSubtask = true),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    LucideIcons.plus,
                                    size: 16,
                                    color: palette.accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    l10n.taskTileAddSubtaskButton,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      color: palette.accent,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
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
        Divider(height: 1, color: palette.hairline),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: _buildViewActionTabs(context, theme, palette, l10n),
        ),
      ],
    );
  }

  Widget _buildViewActionTabs(
    BuildContext context,
    ThemeData theme,
    AppPalette palette,
    AppLocalizations l10n,
  ) {
    final outerRadius = context.shape.inputRadius.clamp(8.0, 16.0);
    final innerRadius = (outerRadius - 3.0).clamp(6.0, 13.0);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: context.shape.borderRadiusOf(outerRadius),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        children: [
          _ViewActionTab(
            key: const ValueKey('task_view_tab_delete'),
            icon: LucideIcons.trash2,
            tooltip: l10n.commonDelete,
            color: palette.danger,
            highlighted: false,
            radius: innerRadius,
            onTap: _handleDelete,
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ViewActionTab(
              key: const ValueKey('task_view_tab_edit'),
              icon: LucideIcons.pencil,
              label: l10n.taskViewEdit,
              color: palette.accent,
              highlighted: true,
              radius: innerRadius,
              onTap: _enterEditMode,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ViewActionTab(
              key: const ValueKey('task_view_tab_close'),
              icon: LucideIcons.x,
              label: l10n.commonClose,
              color: palette.textSecondary,
              highlighted: false,
              radius: innerRadius,
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditMode(
    BuildContext context,
    ThemeData theme,
    AppPalette palette,
    AppLocalizations l10n,
    double bottomInset,
  ) {
    return SingleChildScrollView(
      key: const ValueKey('task_edit_mode'),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 34,
              height: 4,
              decoration: BoxDecoration(
                color: palette.hairline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (_isEditing && !widget.startInEditMode) ...[
                IconButton(
                  key: const ValueKey('task_edit_back_to_view'),
                  tooltip: l10n.commonCancel,
                  onPressed: _exitEditMode,
                  style: IconButton.styleFrom(
                    backgroundColor: palette.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: palette.hairline),
                    ),
                    padding: const EdgeInsets.all(6),
                    minimumSize: const Size(34, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  _isEditing
                      ? l10n.taskEditorEditTitle
                      : l10n.taskEditorNewTitle,
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: context.shape.borderRadiusOf(
                context.shape.inputRadius,
              ),
              border: Border.all(
                color: (_titleFocus.hasFocus || _notesFocus.hasFocus)
                    ? palette.accent
                    : palette.hairline,
                width: (_titleFocus.hasFocus || _notesFocus.hasFocus) ? 1.4 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  key: const ValueKey('task_editor_title_field'),
                  controller: _titleController,
                  focusNode: _titleFocus,
                  autofocus: !_isEditing,
                  minLines: 1,
                  maxLines: 2,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => _notesFocus.requestFocus(),
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.taskEditorTitleHint,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                  ),
                ),
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: 14,
                  endIndent: 14,
                  color: palette.hairline,
                ),
                TextField(
                  key: const ValueKey('task_editor_notes_field'),
                  controller: _notesController,
                  focusNode: _notesFocus,
                  minLines: 1,
                  maxLines: 5,
                  keyboardType: TextInputType.multiline,
                  textInputAction: TextInputAction.newline,
                  textCapitalization: TextCapitalization.sentences,
                  style: theme.textTheme.bodyMedium,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: l10n.taskEditorNotesHint,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isDense: true,
                    contentPadding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          EntityLinksBar(
            text: _notesController.text,
            onRemoveLink: (link) {
              setState(() {
                _notesController.text =
                    LinkAndTagUtils.removeLink(_notesController.text, link);
              });
            },
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () async {
                final picked = await showEntityLinkPicker(
                  context,
                  excludeTaskId: widget.existingTask?.id,
                );
                if (picked == null || !mounted) return;
                setState(() {
                  _notesController.text =
                      LinkAndTagUtils.appendLink(_notesController.text, picked);
                });
              },
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(LucideIcons.link, size: 16),
              label: Text(l10n.taskEditorLinkAction),
            ),
          ),
          const SizedBox(height: 12),
          if (widget.taskLists.length > 1) ...[
            Text(l10n.taskEditorListSection, style: theme.textTheme.labelSmall),
            const SizedBox(height: 8),
            ModernDropdownField<String>(
              sheetTitle: l10n.taskEditorListLabel,
              value: _selectedListId,
              options: widget.taskLists
                  .map(
                    (list) => AppDropdownOption<String>(
                      value: list.id,
                      label: list.title,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                setState(() => _selectedListId = value);
              },
            ),
            const SizedBox(height: 16),
          ],
          Text(l10n.taskEditorStatusSection, style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: context.shape.borderRadiusOf(
                context.shape.inputRadius.clamp(4, 14),
              ),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: TaskStatus.values.map((status) {
                final selected = _status == status;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _status = status),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 2,
                      ),
                      decoration: BoxDecoration(
                        color: selected ? palette.surface : Colors.transparent,
                        borderRadius: context.shape.borderRadiusOf(
                          (context.shape.inputRadius.clamp(4.0, 14.0) - 3.0)
                              .clamp(2.0, 11.0),
                        ),
                        border: selected
                            ? Border.all(
                                color: status.color.withValues(alpha: 0.45),
                              )
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            status.icon,
                            size: 13,
                            color: selected
                                ? status.color
                                : palette.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              status.localizedLabel(l10n),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontSize: 11.5,
                                color: selected
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.taskEditorPrioritySection, style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: context.shape.borderRadiusOf(
                context.shape.inputRadius.clamp(4, 14),
              ),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: TaskPriority.values.map((priority) {
                final selected = _priority == priority;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _priority = priority),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: selected ? palette.surface : Colors.transparent,
                        borderRadius: context.shape.borderRadiusOf(
                          (context.shape.inputRadius.clamp(4.0, 14.0) - 3.0)
                              .clamp(2.0, 11.0),
                        ),
                        border: selected
                            ? Border.all(color: palette.hairline)
                            : null,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (priority != TaskPriority.none) ...[
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: priority.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                          ],
                          Text(
                            priority.label,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontSize: 12,
                              color: selected
                                  ? palette.textPrimary
                                  : palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.taskEditorDateTimeSection, style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    backgroundColor: palette.surfaceSubtle,
                    side: BorderSide(color: palette.hairline),
                  ),
                  onPressed: _pickDueDate,
                  icon: Icon(
                    LucideIcons.calendar,
                    size: 16,
                    color: _dueDate == null
                        ? palette.textMuted
                        : palette.accent,
                  ),
                  label: Text(
                    _dueDate == null
                        ? l10n.taskEditorNoDate
                        : DateFormat(
                            'EEE, d MMM',
                            Localizations.localeOf(context).toLanguageTag(),
                          ).format(_dueDate!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _dueDate == null
                          ? palette.textSecondary
                          : palette.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    backgroundColor: palette.surfaceSubtle,
                    side: BorderSide(color: palette.hairline),
                  ),
                  onPressed: _pickDueTime,
                  icon: Icon(
                    LucideIcons.clock,
                    size: 16,
                    color: _dueTime == null
                        ? palette.textMuted
                        : palette.accent,
                  ),
                  label: Text(
                    _dueTime == null ? l10n.taskEditorTime : _formatTimeOfDay(_dueTime)!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _dueTime == null
                          ? palette.textSecondary
                          : palette.textPrimary,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              if (_dueDate != null || _dueTime != null) ...[
                const SizedBox(width: 6),
                IconButton(
                  tooltip: _dueTime != null
                      ? l10n.taskEditorClearTimeTooltip
                      : l10n.taskEditorClearDateTooltip,
                  style: IconButton.styleFrom(
                    backgroundColor: palette.surfaceSubtle,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                      side: BorderSide(color: palette.hairline),
                    ),
                  ),
                  onPressed: () => setState(() {
                    if (_dueTime != null) {
                      _dueTime = null;
                    } else {
                      _dueDate = null;
                    }
                  }),
                  icon: Icon(
                    LucideIcons.x,
                    size: 18,
                    color: palette.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          if (_dueDate != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  LucideIcons.alarmClock,
                  size: 13,
                  color: palette.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  _dueTime != null
                      ? l10n.taskEditorReminderSet(_formatTimeOfDay(_dueTime)!)
                      : l10n.taskEditorReminderDefault,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: palette.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          _buildRepeatSection(theme, palette, l10n),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            decoration: context.shape.cardDecoration(
              palette,
              radiusOverride: context.shape.cardRadius.clamp(4, 16),
              colorOverride: palette.surfaceSubtle,
              borderColorOverride: _isStarred
                  ? const Color(0xFFD97706).withValues(alpha: 0.55)
                  : palette.hairline,
              showShadow: false,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      _isStarred
                          ? LucideIcons.star
                          : LucideIcons.star,
                      size: 18,
                      color: _isStarred
                          ? const Color(0xFFF59E0B)
                          : palette.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.taskEditorStarredTitle,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            l10n.taskEditorStarredSubtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _isStarred,
                      onChanged: (value) => setState(() {
                        _isStarred = value;
                        if (value && _dueDate == null) {
                          _dueDate = DateTime.now();
                        }
                      }),
                    ),
                  ],
                ),
                if (_isStarred) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.taskEditorCountdownLabel,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: _windowPresets.map((preset) {
                      final selected = _remindBeforeMinutes == preset.minutes;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: preset.minutes == 0 ? 0 : 5,
                          ),
                          child: GestureDetector(
                            onTap: () => setState(
                              () => _remindBeforeMinutes = preset.minutes,
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: const EdgeInsets.symmetric(vertical: 7),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.surface
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: selected
                                      ? const Color(0xFFF59E0B)
                                      : palette.hairline,
                                ),
                              ),
                              child: Text(
                                preset.minutes == 0
                                    ? l10n.taskEditorWindowAlways
                                    : preset.label,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: selected
                                      ? palette.textPrimary
                                      : palette.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _save,
              child: Text(
                _isEditing
                    ? l10n.taskEditorSaveChanges
                    : l10n.taskEditorAddTask,
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildRepeatSection(
    ThemeData theme,
    AppPalette palette,
    AppLocalizations l10n,
  ) {
    final activeRec = _buildRecurrence();
    final isMonFri = _repeatFrequency == RecurrenceFrequency.week &&
        _repeatInterval == 1 &&
        _repeatDays.length == 5 &&
        _repeatDays.first == 1 &&
        _repeatDays.last == 5;

    String freqLabel(RecurrenceFrequency freq) {
      switch (freq) {
        case RecurrenceFrequency.day:
          return l10n.taskEditorRepeatFreqDay;
        case RecurrenceFrequency.week:
          return l10n.taskEditorRepeatFreqWeek;
        case RecurrenceFrequency.month:
          return l10n.taskEditorRepeatFreqMonth;
        case RecurrenceFrequency.year:
          return l10n.taskEditorRepeatFreqYear;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(l10n.taskEditorRepeatSection, style: theme.textTheme.labelSmall),
            const Spacer(),
            _QuickChip(
              label: l10n.taskEditorRepeatDaily,
              selected: _repeatFrequency == RecurrenceFrequency.day &&
                  _repeatInterval == 1,
              palette: palette,
              onTap: () {
                if (_repeatFrequency == RecurrenceFrequency.day &&
                    _repeatInterval == 1) {
                  _selectFrequency(null);
                } else {
                  setState(() {
                    _repeatInterval = 1;
                    _repeatDays = const [];
                  });
                  _selectFrequency(RecurrenceFrequency.day);
                }
              },
            ),
            const SizedBox(width: 6),
            _QuickChip(
              label: l10n.taskEditorRepeatMonFri,
              selected: isMonFri,
              palette: palette,
              onTap: () {
                if (isMonFri) {
                  _selectFrequency(null);
                } else {
                  setState(() {
                    _repeatInterval = 1;
                    _repeatDays = [1, 2, 3, 4, 5];
                  });
                  _selectFrequency(RecurrenceFrequency.week);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _QuickChip(
              label: l10n.taskEditorRepeatOff,
              selected: _repeatFrequency == null,
              palette: palette,
              onTap: () => _selectFrequency(null),
            ),
            for (final freq in RecurrenceFrequency.values)
              _QuickChip(
                label: freqLabel(freq),
                selected: _repeatFrequency == freq,
                palette: palette,
                onTap: () => _selectFrequency(freq),
              ),
          ],
        ),
        if (_repeatFrequency != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: context.shape.cardDecoration(
              palette,
              radiusOverride: context.shape.cardRadius.clamp(4, 16),
              colorOverride: palette.surfaceSubtle,
              showShadow: false,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.taskEditorRepeatEvery,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StepperPill(
                      value: _repeatInterval,
                      min: 1,
                      max: 365,
                      palette: palette,
                      onChanged: (v) => setState(() => _repeatInterval = v),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _repeatInterval == 1
                          ? _repeatFrequency!.singularLabel()
                          : _repeatFrequency!.pluralLabel(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (_repeatFrequency == RecurrenceFrequency.week) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: _weekdayButtons.map((entry) {
                      final selected = _repeatDays.contains(entry.day);
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                            right: entry.day == 7 ? 0 : 6,
                          ),
                          child: GestureDetector(
                            onTap: () => _toggleRepeatDay(entry.day),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              curve: Curves.easeOutCubic,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: selected
                                    ? palette.accent.withValues(alpha: 0.16)
                                    : Colors.transparent,
                                borderRadius: context.shape.borderRadiusOf(
                                  context.shape.chipRadius.clamp(2, 12),
                                ),
                                border: Border.all(
                                  color: selected
                                      ? palette.accent
                                      : palette.hairline,
                                ),
                              ),
                              child: Text(
                                entry.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? palette.accent
                                      : palette.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                if (_repeatFrequency == RecurrenceFrequency.month) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        l10n.taskEditorRepeatOnDay,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StepperPill(
                        value: _repeatDayOfMonth,
                        min: 1,
                        max: 31,
                        palette: palette,
                        onChanged: (v) => setState(() => _repeatDayOfMonth = v),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        l10n.taskEditorRepeatOfMonth,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      l10n.taskEditorRepeatStart,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      onPressed: _pickRepeatStartDate,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        side: BorderSide(color: palette.hairline),
                      ),
                      icon: const Icon(LucideIcons.calendar, size: 15),
                      label: Text(
                        _repeatStartDate != null
                            ? DateFormat(
                                'MMM d, y',
                                Localizations.localeOf(context).toLanguageTag(),
                              ).format(_repeatStartDate!)
                            : (_dueDate != null
                                ? DateFormat(
                                    'MMM d, y',
                                    Localizations.localeOf(context)
                                        .toLanguageTag(),
                                  ).format(_dueDate!)
                                : l10n.taskEditorRepeatSetStart),
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      l10n.taskEditorRepeatEnds,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    _QuickChip(
                      label: l10n.taskEditorRepeatNever,
                      selected: _repeatEndType == RecurrenceEndType.never,
                      palette: palette,
                      onTap: () => setState(() {
                        _repeatEndType = RecurrenceEndType.never;
                      }),
                    ),
                    const SizedBox(width: 6),
                    _QuickChip(
                      label: l10n.taskEditorRepeatOnDate,
                      selected: _repeatEndType == RecurrenceEndType.onDate,
                      palette: palette,
                      onTap: () {
                        setState(() {
                          _repeatEndType = RecurrenceEndType.onDate;
                          _repeatEndDate ??=
                              (_repeatStartDate ?? _dueDate ?? DateTime.now())
                                  .add(const Duration(days: 30));
                        });
                      },
                    ),
                    const SizedBox(width: 6),
                    _QuickChip(
                      label: l10n.taskEditorRepeatAfter,
                      selected: _repeatEndType == RecurrenceEndType.afterCount,
                      palette: palette,
                      onTap: () => setState(() {
                        _repeatEndType = RecurrenceEndType.afterCount;
                      }),
                    ),
                  ],
                ),
                if (_repeatEndType == RecurrenceEndType.onDate) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: OutlinedButton.icon(
                      onPressed: _pickRepeatEndDate,
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        side: BorderSide(color: palette.hairline),
                      ),
                      icon: const Icon(LucideIcons.calendarX, size: 15),
                      label: Text(
                        _repeatEndDate != null
                            ? DateFormat(
                                'MMM d, y',
                                Localizations.localeOf(context).toLanguageTag(),
                              ).format(_repeatEndDate!)
                            : l10n.taskEditorRepeatPickEndDate,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ],
                if (_repeatEndType == RecurrenceEndType.afterCount) ...[
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      _StepperPill(
                        value: _repeatMaxOccurrences,
                        min: 1,
                        max: 999,
                        palette: palette,
                        onChanged: (v) =>
                            setState(() => _repeatMaxOccurrences = v),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _repeatMaxOccurrences == 1
                            ? l10n.taskEditorRepeatOccurrenceOne
                            : l10n.taskEditorRepeatOccurrenceMany,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
                if (activeRec != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    activeRec.fullDescription,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: palette.accent,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperPill extends StatelessWidget {
  const _StepperPill({
    required this.value,
    required this.min,
    required this.max,
    required this.palette,
    required this.onChanged,
  });

  final int value;
  final int min;
  final int max;
  final AppPalette palette;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: context.shape.borderRadiusOf(
          context.shape.buttonRadius.clamp(2, 12),
        ),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(9)),
            onTap: value > min ? () => onChanged(value - 1) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Icon(
                LucideIcons.minus,
                size: 16,
                color: value > min ? palette.textPrimary : palette.textMuted,
              ),
            ),
          ),
          Container(
            constraints: const BoxConstraints(minWidth: 28),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          InkWell(
            borderRadius:
                const BorderRadius.horizontal(right: Radius.circular(9)),
            onTap: value < max ? () => onChanged(value + 1) : null,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Icon(
                LucideIcons.plus,
                size: 16,
                color: value < max ? palette.textPrimary : palette.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({
    required this.label,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: selected
              ? palette.accent.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? palette.accent : palette.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? palette.accent : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ViewBadge extends StatelessWidget {
  const _ViewBadge({
    this.icon,
    this.dotColor,
    required this.label,
    required this.color,
  });

  final IconData? icon;
  final Color? dotColor;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.16 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: palette.isDark ? 0.32 : 0.24),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 5),
          ] else if (dotColor != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewDetailRow extends StatelessWidget {
  const _ViewDetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.subtitle,
    this.iconColor,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? subtitle;
  final Color? iconColor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon,
              size: 18,
              color: iconColor ?? palette.textSecondary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.textMuted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewActionTab extends StatelessWidget {
  const _ViewActionTab({
    super.key,
    required this.icon,
    this.label,
    this.tooltip,
    required this.color,
    required this.highlighted,
    required this.radius,
    required this.onTap,
  });

  final IconData icon;
  final String? label;
  final String? tooltip;
  final Color color;
  final bool highlighted;
  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderRadius = context.shape.borderRadiusOf(radius);
    final isIconOnly = label == null;

    Widget content = Material(
      color: highlighted ? palette.surface : Colors.transparent,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: 10,
            horizontal: isIconOnly ? 14 : 6,
          ),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: highlighted ? Border.all(color: palette.hairline) : null,
          ),
          child: isIconOnly
              ? Icon(icon, size: 16, color: color)
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        label!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: highlighted
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    if (tooltip != null) {
      content = Tooltip(message: tooltip!, child: content);
    }

    return content;
  }
}
