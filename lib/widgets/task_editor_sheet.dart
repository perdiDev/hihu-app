import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../theme/app_theme.dart';
import '../utils/link_and_tag_utils.dart';
import 'entity_links_bar.dart';
import 'modern_dropdown_field.dart';

class TaskEditorResult {
  const TaskEditorResult({
    required this.title,
    required this.notes,
    required this.priority,
    required this.taskListId,
    this.due,
    this.dueTime,
    this.repeatDays = const [],
    this.recurrence,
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
  final TaskRecurrence? recurrence;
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
    this.initialDue,
  });

  final List<TaskListModel> taskLists;
  final String initialListId;
  final TaskItemModel? existingTask;
  final TaskPriority? initialPriority;
  final DateTime? initialDue;

  static Future<TaskEditorResult?> show(
    BuildContext context, {
    required List<TaskListModel> taskLists,
    required String initialListId,
    TaskItemModel? existingTask,
    TaskPriority? initialPriority,
    DateTime? initialDue,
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
        initialDue: initialDue,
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
    _dueDate = task?.due ?? widget.initialDue;
    _dueTime = _parseTimeOfDay(task?.dueTime);
    final existingRec = task?.effectiveRecurrence;
    if (existingRec != null) {
      _repeatFrequency = existingRec.frequency;
      _repeatInterval = existingRec.safeInterval;
      _repeatDays = List<int>.from(existingRec.normalizedDays);
      _repeatDayOfMonth = existingRec.dayOfMonth ?? (task?.due?.day ?? DateTime.now().day);
      _repeatStartDate = existingRec.startDate ?? task?.due;
      _repeatEndType = existingRec.endType;
      _repeatEndDate = existingRec.endDate;
      _repeatMaxOccurrences = existingRec.maxOccurrences ?? 10;
      _repeatCompletedCount = existingRec.safeCompletedCount;
    } else {
      _repeatFrequency = null;
      _repeatDays = const [];
      _repeatDayOfMonth = (task?.due ?? DateTime.now()).day;
      _repeatStartDate = null;
      _repeatEndType = RecurrenceEndType.never;
      _repeatEndDate = null;
      _repeatMaxOccurrences = 10;
      _repeatCompletedCount = 0;
    }
    _isStarred = task?.isStarred ?? false;
    _remindBeforeMinutes = task?.remindBeforeMinutes ?? 60;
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
    final picked = await showDatePicker(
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
    final picked = await showDatePicker(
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
    final recurrence = _buildRecurrence();
    Navigator.of(context).pop(
      TaskEditorResult(
        title: title,
        notes: _notesController.text.trim(),
        priority: _priority,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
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
            _isEditing ? l10n.taskEditorEditTitle : l10n.taskEditorNewTitle,
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            autofocus: !_isEditing,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              hintText: l10n.taskEditorTitleHint,
            ),
            textInputAction: TextInputAction.next,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _notesController,
            maxLines: 3,
            minLines: 1,
            style: theme.textTheme.bodyMedium,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: l10n.taskEditorNotesHint,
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
              icon: const Icon(Icons.link_rounded, size: 16),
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
                    Icons.calendar_today_outlined,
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
                    Icons.schedule_rounded,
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
                      icon: const Icon(Icons.event_rounded, size: 15),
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
                      icon: const Icon(Icons.event_busy_rounded, size: 15),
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
                Icons.remove_rounded,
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
                Icons.add_rounded,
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
