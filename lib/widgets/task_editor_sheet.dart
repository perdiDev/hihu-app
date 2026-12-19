import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';

class TaskEditorResult {
  const TaskEditorResult({
    required this.title,
    required this.notes,
    required this.priority,
    required this.taskListId,
    this.due,
  });

  final String title;
  final String notes;
  final TaskPriority priority;
  final String taskListId;
  final DateTime? due;
}

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.taskLists,
    required this.initialListId,
    this.existingTask,
  });

  final List<TaskListModel> taskLists;
  final String initialListId;
  final TaskItemModel? existingTask;

  static Future<TaskEditorResult?> show(
    BuildContext context, {
    required List<TaskListModel> taskLists,
    required String initialListId,
    TaskItemModel? existingTask,
  }) {
    return showModalBottomSheet<TaskEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => TaskEditorSheet(
        taskLists: taskLists,
        initialListId: initialListId,
        existingTask: existingTask,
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

  bool get _isEditing => widget.existingTask != null;

  @override
  void initState() {
    super.initState();
    final task = widget.existingTask;
    _titleController = TextEditingController(text: task?.title ?? '');
    _notesController = TextEditingController(text: task?.notes ?? '');
    _priority = task?.priority ?? TaskPriority.none;
    _selectedListId = task?.taskListId ?? widget.initialListId;
    _dueDate = task?.due;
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isEditing ? 'Edit Task' : 'New Task',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            autofocus: !_isEditing,
            decoration: const InputDecoration(
              labelText: 'Task title',
              hintText: 'What needs to be done?',
              border: OutlineInputBorder(),
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 3,
            minLines: 1,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 14),
          if (!_isEditing && widget.taskLists.length > 1) ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedListId,
              decoration: const InputDecoration(
                labelText: 'Task list',
                border: OutlineInputBorder(),
                isDense: true,
              ),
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
            const SizedBox(height: 14),
          ],
          Text(
            'Priority',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: TaskPriority.values.map((priority) {
              final selected = _priority == priority;
              return ChoiceChip(
                label: Text(priority.label),
                selected: selected,
                selectedColor: priority.color.withValues(alpha: 0.22),
                avatar: priority == TaskPriority.none
                    ? null
                    : Icon(Icons.flag_rounded, size: 16, color: priority.color),
                onSelected: (_) => setState(() => _priority = priority),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _pickDueDate,
                icon: const Icon(Icons.calendar_today_rounded, size: 18),
                label: Text(
                  _dueDate == null
                      ? 'Set due date'
                      : DateFormat('EEE, d MMM yyyy').format(_dueDate!),
                ),
              ),
              if (_dueDate != null)
                IconButton(
                  tooltip: 'Clear due date',
                  onPressed: () => setState(() => _dueDate = null),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(_isEditing ? 'Save Changes' : 'Add Task'),
          ),
        ],
      ),
    );
  }
}
