import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../theme/app_theme.dart';

class TaskEditorResult {
  const TaskEditorResult({
    required this.title,
    required this.notes,
    required this.priority,
    required this.taskListId,
    this.due,
    this.dueTime,
    this.repeatDays = const [],
    this.isStarred = false,
    this.remindBeforeMinutes = 60,
  });

  final String title;
  final String notes;
  final TaskPriority priority;
  final String taskListId;
  final DateTime? due;
  final String? dueTime;
  final List<int> repeatDays;
  final bool isStarred;
  final int remindBeforeMinutes;
}

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.taskLists,
    required this.initialListId,
    this.existingTask,
    this.initialPriority,
  });

  final List<TaskListModel> taskLists;
  final String initialListId;
  final TaskItemModel? existingTask;
  final TaskPriority? initialPriority;

  static Future<TaskEditorResult?> show(
    BuildContext context, {
    required List<TaskListModel> taskLists,
    required String initialListId,
    TaskItemModel? existingTask,
    TaskPriority? initialPriority,
  }) {
    return showModalBottomSheet<TaskEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TaskEditorSheet(
        taskLists: taskLists,
        initialListId: initialListId,
        existingTask: existingTask,
        initialPriority: initialPriority,
      ),
    );
  }

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late TaskPriority _priority;
  late String _selectedListId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  late List<int> _repeatDays;
  late bool _isStarred;
  late int _remindBeforeMinutes;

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
    final task = widget.existingTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _priority = task?.priority ?? widget.initialPriority ?? TaskPriority.none;
    _selectedListId = task?.taskListId ?? widget.initialListId;
    _dueDate = task?.due;
    _dueTime = _parseTimeOfDay(task?.dueTime);
    _repeatDays = List<int>.from(task?.repeatDays ?? const []);
    _isStarred = task?.isStarred ?? false;
    _remindBeforeMinutes = task?.remindBeforeMinutes ?? 60;
  }

  void _toggleRepeatDay(int day) {
    setState(() {
      if (_repeatDays.contains(day)) {
        _repeatDays.remove(day);
      } else {
        _repeatDays.add(day);
        _repeatDays.sort();
      }
      if (_repeatDays.isNotEmpty && _dueDate == null) {
        _dueDate = DateTime.now();
      }
    });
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
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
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
    Navigator.of(context).pop(
      TaskEditorResult(
        title: title,
        notes: _notesController.text.trim(),
        priority: _priority,
        taskListId: _selectedListId,
        due: _dueDate,
        dueTime: _dueDate != null ? _formatTimeOfDay(_dueTime) : null,
        repeatDays: List<int>.unmodifiable(_repeatDays),
        isStarred: _isStarred,
        remindBeforeMinutes: _remindBeforeMinutes,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SingleChildScrollView(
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
          Text(
            _isEditing ? 'Edit task' : 'New task',
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            autofocus: !_isEditing,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            decoration: const InputDecoration(
              hintText: 'What needs to be done?',
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesController,
            maxLines: 3,
            minLines: 1,
            style: theme.textTheme.bodyMedium,
            decoration: const InputDecoration(
              hintText: 'Notes (optional)',
            ),
          ),
          const SizedBox(height: 16),
          if (!_isEditing && widget.taskLists.length > 1) ...[
            Text('LIST', style: theme.textTheme.labelSmall),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedListId,
              items: widget.taskLists
                  .map(
                    (list) => DropdownMenuItem(
                      value: list.id,
                      child: Text(list.title),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _selectedListId = value);
              },
            ),
            const SizedBox(height: 16),
          ],
          Text('PRIORITY', style: theme.textTheme.labelSmall),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(12),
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
                        borderRadius: BorderRadius.circular(9),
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
          Text('DATE & TIME', style: theme.textTheme.labelSmall),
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
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: _dueDate == null
                        ? palette.textMuted
                        : palette.accent,
                  ),
                  label: Text(
                    _dueDate == null
                        ? 'No date'
                        : DateFormat('EEE, d MMM').format(_dueDate!),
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
                    Icons.schedule_rounded,
                    size: 16,
                    color: _dueTime == null
                        ? palette.textMuted
                        : palette.accent,
                  ),
                  label: Text(
                    _dueTime == null ? 'Time' : _formatTimeOfDay(_dueTime)!,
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
                  tooltip: _dueTime != null ? 'Clear time' : 'Clear date',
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
                    Icons.close_rounded,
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
                  Icons.alarm_rounded,
                  size: 13,
                  color: palette.textMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  _dueTime != null
                      ? 'Reminder set for ${_formatTimeOfDay(_dueTime)}'
                      : 'Uses your default alarm time (Settings)',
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
          Row(
            children: [
              Text('REPEAT', style: theme.textTheme.labelSmall),
              const Spacer(),
              _QuickChip(
                label: 'Daily',
                selected: _repeatDays.length == 7,
                palette: palette,
                onTap: () => setState(() {
                  _repeatDays = _repeatDays.length == 7
                      ? []
                      : [1, 2, 3, 4, 5, 6, 7];
                  if (_repeatDays.isNotEmpty && _dueDate == null) {
                    _dueDate = DateTime.now();
                  }
                }),
              ),
              const SizedBox(width: 6),
              _QuickChip(
                label: 'Mon–Fri',
                selected: _repeatDays.length == 5 &&
                    _repeatDays.first == 1 &&
                    _repeatDays.last == 5,
                palette: palette,
                onTap: () => setState(() {
                  final isWeekdays = _repeatDays.length == 5 &&
                      _repeatDays.first == 1 &&
                      _repeatDays.last == 5;
                  _repeatDays = isWeekdays ? [] : [1, 2, 3, 4, 5];
                  if (_repeatDays.isNotEmpty && _dueDate == null) {
                    _dueDate = DateTime.now();
                  }
                }),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                      height: 36,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.accent.withValues(alpha: 0.16)
                            : palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected ? palette.accent : palette.hairline,
                        ),
                      ),
                      child: Text(
                        entry.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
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
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isStarred
                    ? const Color(0xFFD97706).withValues(alpha: 0.55)
                    : palette.hairline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      _isStarred
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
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
                            'Starred task',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                          ),
                          Text(
                            'Highlight & show timer on Focus Pin',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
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
                    'Show countdown before deadline',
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
                                preset.label,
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
              child: Text(_isEditing ? 'Save changes' : 'Add task'),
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
