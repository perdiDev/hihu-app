import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../models/habit_templates.dart';
import '../theme/app_theme.dart';

class HabitEditorResult {
  const HabitEditorResult({
    required this.title,
    this.description = '',
    this.iconKey = HabitIcons.defaultKey,
    this.colorHex = HabitColors.defaultHex,
    this.habitType = HabitType.build,
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.unit = '',
    this.stepSize = 1,
    this.category = '',
    this.focusDurationMinutes = 0,
    this.weeklyTarget = 0,
    this.reminderTime,
    this.timeOfDay = HabitTimeOfDay.anytime,
    this.deleteRequested = false,
    this.archiveToggled = false,
  });

  final String title;
  final String description;
  final String iconKey;
  final String colorHex;
  final HabitType habitType;
  final HabitFrequency frequency;
  final List<int> targetDays;
  final int targetCount;
  final String unit;
  final int stepSize;
  final String category;
  final int focusDurationMinutes;
  final int weeklyTarget;
  final String? reminderTime;
  final HabitTimeOfDay timeOfDay;
  final bool deleteRequested;
  final bool archiveToggled;
}

class HabitEditorSheet extends StatefulWidget {
  const HabitEditorSheet({
    super.key,
    this.existingHabit,
  });

  final HabitModel? existingHabit;

  static Future<HabitEditorResult?> show(
    BuildContext context, {
    HabitModel? existingHabit,
  }) {
    return showModalBottomSheet<HabitEditorResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => HabitEditorSheet(existingHabit: existingHabit),
    );
  }

  @override
  State<HabitEditorSheet> createState() => _HabitEditorSheetState();
}

class _HabitEditorSheetState extends State<HabitEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descController;
  late final TextEditingController _targetController;
  late final TextEditingController _unitController;
  late final TextEditingController _stepController;
  late final TextEditingController _categoryController;
  late String _iconKey;
  late String _colorHex;
  late HabitType _habitType;
  late HabitFrequency _frequency;
  late Set<int> _selectedDays;
  late int _targetCount;
  late int _stepSize;
  late int _focusDurationMinutes;
  late int _weeklyTarget;
  late HabitTimeOfDay _timeOfDay;
  String? _reminderTime;

  static const List<int> _focusPresets = [0, 10, 15, 20, 25, 30, 45, 60];

  static const List<({int day, String labelEn, String labelId})> _weekdays = [
    (day: 1, labelEn: 'M', labelId: 'S'),
    (day: 2, labelEn: 'T', labelId: 'S'),
    (day: 3, labelEn: 'W', labelId: 'R'),
    (day: 4, labelEn: 'T', labelId: 'K'),
    (day: 5, labelEn: 'F', labelId: 'J'),
    (day: 6, labelEn: 'S', labelId: 'S'),
    (day: 7, labelEn: 'S', labelId: 'M'),
  ];

  bool get _isEditing => widget.existingHabit != null;

  @override
  void initState() {
    super.initState();
    final habit = widget.existingHabit;
    _titleController = TextEditingController(text: habit?.title ?? '');
    _descController = TextEditingController(text: habit?.description ?? '');
    _iconKey = habit?.iconKey ?? HabitIcons.defaultKey;
    _colorHex = habit?.colorHex ?? HabitColors.defaultHex;
    _habitType = habit?.habitType ?? HabitType.build;
    _frequency = habit?.frequency ?? HabitFrequency.daily;
    _selectedDays = Set<int>.of(
      habit?.targetDays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _targetCount = habit?.safeTargetCount ?? 1;
    _stepSize = habit?.safeStepSize ?? 1;
    _focusDurationMinutes = habit?.focusDurationMinutes ?? 0;
    _weeklyTarget = (habit?.weeklyTarget ?? 0) > 0 ? habit!.weeklyTarget : 3;
    _timeOfDay = habit?.timeOfDay ?? HabitTimeOfDay.anytime;
    _reminderTime = habit?.reminderTime;
    _targetController = TextEditingController(text: '$_targetCount');
    _unitController = TextEditingController(text: habit?.unit ?? '');
    _stepController = TextEditingController(text: '$_stepSize');
    _categoryController = TextEditingController(text: habit?.category ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _stepController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  void _applyTemplate(HabitTemplate tpl, bool isId) {
    setState(() {
      _titleController.text = tpl.title(isId);
      _descController.text = tpl.description(isId);
      _iconKey = tpl.iconKey;
      _colorHex = tpl.colorHex;
      _habitType = tpl.habitType;
      _frequency = tpl.frequency;
      _targetCount = tpl.targetCount < 1 ? 1 : tpl.targetCount;
      _stepSize = tpl.stepSize < 1 ? 1 : tpl.stepSize.clamp(1, _targetCount);
      _weeklyTarget = tpl.weeklyTarget > 0 ? tpl.weeklyTarget : 3;
      _timeOfDay = tpl.timeOfDay;
      _focusDurationMinutes = tpl.focusDurationMinutes;
      _reminderTime = tpl.reminderTime;
      _targetController.text = '$_targetCount';
      _unitController.text = tpl.unit;
      _stepController.text = '$_stepSize';
      _categoryController.text = tpl.category(isId);
    });
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final parsedTarget = int.tryParse(_targetController.text.trim()) ?? _targetCount;
    final safeTarget = _habitType == HabitType.quit
        ? 1
        : (parsedTarget < 1 ? 1 : parsedTarget);
    final parsedStep = int.tryParse(_stepController.text.trim()) ?? _stepSize;
    final safeStep = _habitType == HabitType.quit
        ? 1
        : (parsedStep < 1 ? 1 : parsedStep.clamp(1, safeTarget));
    final days = _frequency == HabitFrequency.specificDays
        ? (_selectedDays.isEmpty
            ? const [1, 2, 3, 4, 5, 6, 7]
            : (_selectedDays.toList()..sort()))
        : const [1, 2, 3, 4, 5, 6, 7];
    Navigator.of(context).pop(
      HabitEditorResult(
        title: title,
        description: _descController.text.trim(),
        iconKey: _iconKey,
        colorHex: _colorHex,
        habitType: _habitType,
        frequency: _frequency,
        targetDays: days,
        targetCount: safeTarget,
        unit: _habitType == HabitType.quit ? '' : _unitController.text.trim(),
        stepSize: safeStep,
        category: _categoryController.text.trim(),
        focusDurationMinutes:
            _habitType == HabitType.quit ? 0 : _focusDurationMinutes,
        weeklyTarget:
            _frequency == HabitFrequency.weeklyTarget ? _weeklyTarget : 0,
        reminderTime: _reminderTime,
        timeOfDay: _timeOfDay,
      ),
    );
  }

  String _timeOfDayLabel(AppLocalizations l10n, HabitTimeOfDay slot) {
    switch (slot) {
      case HabitTimeOfDay.morning:
        return l10n.habitTimeOfDayMorning;
      case HabitTimeOfDay.afternoon:
        return l10n.habitTimeOfDayAfternoon;
      case HabitTimeOfDay.evening:
        return l10n.habitTimeOfDayEvening;
      case HabitTimeOfDay.night:
        return l10n.habitTimeOfDayNight;
      case HabitTimeOfDay.anytime:
        return l10n.habitTimeOfDayAnytime;
    }
  }

  Future<void> _pickReminderTime() async {
    TimeOfDay initial = const TimeOfDay(hour: 8, minute: 0);
    if (_reminderTime != null && _reminderTime!.contains(':')) {
      final parts = _reminderTime!.split(':');
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        initial = TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
      }
    }
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() => _reminderTime = '$hh:$mm');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final selectedColor = HabitColors.parse(_colorHex, fallback: palette.accent);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? l10n.habitEditTitle : l10n.habitNewTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                if (_isEditing) ...[
                  IconButton(
                    tooltip: widget.existingHabit!.isArchived
                        ? l10n.habitUnarchive
                        : l10n.habitArchive,
                    icon: Icon(
                      widget.existingHabit!.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: 20,
                      color: palette.textMuted,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(
                        HabitEditorResult(
                          title: widget.existingHabit!.title,
                          archiveToggled: true,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: l10n.commonDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: theme.colorScheme.error,
                    ),
                    onPressed: () {
                      Navigator.of(context).pop(
                        HabitEditorResult(
                          title: widget.existingHabit!.title,
                          deleteRequested: true,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (!_isEditing) ...[
              Text(
                l10n.habitTemplatesLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: HabitTemplates.all.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final tpl = HabitTemplates.all[i];
                    final c = HabitColors.parse(tpl.colorHex);
                    return ActionChip(
                      avatar: Icon(
                        HabitIcons.resolve(tpl.iconKey),
                        size: 16,
                        color: c,
                      ),
                      label: Text(
                        tpl.title(isId),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _applyTemplate(tpl, isId),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
            ],
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    avatar: Icon(
                      Icons.trending_up_rounded,
                      size: 16,
                      color: _habitType == HabitType.build
                          ? selectedColor
                          : palette.textSecondary,
                    ),
                    label: Text(l10n.habitTypeBuild),
                    selected: _habitType == HabitType.build,
                    onSelected: (_) =>
                        setState(() => _habitType = HabitType.build),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    avatar: Icon(
                      Icons.block_rounded,
                      size: 16,
                      color: _habitType == HabitType.quit
                          ? selectedColor
                          : palette.textSecondary,
                    ),
                    label: Text(l10n.habitTypeQuit),
                    selected: _habitType == HabitType.quit,
                    onSelected: (_) =>
                        setState(() => _habitType = HabitType.quit),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: l10n.habitTitleLabel,
                hintText: l10n.habitTitleHint,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                labelText: l10n.habitDescriptionLabel,
                hintText: l10n.habitDescriptionHint,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.habitIconLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HabitIcons.all.entries.map((entry) {
                final selected = entry.key == _iconKey;
                return InkWell(
                  borderRadius: BorderRadius.circular(shape.chipRadius),
                  onTap: () => setState(() => _iconKey = entry.key),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: selected
                          ? selectedColor.withValues(alpha: 0.16)
                          : palette.surfaceSubtle,
                      borderRadius: BorderRadius.circular(shape.chipRadius),
                      border: Border.all(
                        color: selected ? selectedColor : palette.hairline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Icon(
                      entry.value,
                      size: 20,
                      color: selected ? selectedColor : palette.textSecondary,
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.habitColorLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: HabitColors.palette.map((hex) {
                final color = HabitColors.parse(hex);
                final selected = hex.toLowerCase() == _colorHex.toLowerCase();
                return InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(() => _colorHex = hex),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(color: palette.textPrimary, width: 2.5)
                          : null,
                    ),
                    child: selected
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.habitFrequencyLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: Text(l10n.habitFrequencyDaily),
                  selected: _frequency == HabitFrequency.daily,
                  onSelected: (_) =>
                      setState(() => _frequency = HabitFrequency.daily),
                ),
                ChoiceChip(
                  label: Text(l10n.habitFrequencySpecificDays),
                  selected: _frequency == HabitFrequency.specificDays,
                  onSelected: (_) =>
                      setState(() => _frequency = HabitFrequency.specificDays),
                ),
                ChoiceChip(
                  label: Text(l10n.habitFrequencyWeeklyTarget),
                  selected: _frequency == HabitFrequency.weeklyTarget,
                  onSelected: (_) =>
                      setState(() => _frequency = HabitFrequency.weeklyTarget),
                ),
              ],
            ),
            if (_frequency == HabitFrequency.weeklyTarget) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.habitWeeklyTargetLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _weeklyTarget > 1
                        ? () => setState(() => _weeklyTarget -= 1)
                        : null,
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      '${_weeklyTarget}x',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    onPressed: _weeklyTarget < 7
                        ? () => setState(() => _weeklyTarget += 1)
                        : null,
                    icon: const Icon(Icons.add_rounded, size: 18),
                  ),
                ],
              ),
            ],
            if (_frequency == HabitFrequency.specificDays) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _weekdays.map((wd) {
                  final selected = _selectedDays.contains(wd.day);
                  return InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      setState(() {
                        if (selected && _selectedDays.length > 1) {
                          _selectedDays.remove(wd.day);
                        } else {
                          _selectedDays.add(wd.day);
                        }
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: selected
                            ? selectedColor
                            : palette.surfaceSubtle,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? selectedColor : palette.hairline,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        isId ? wd.labelId : wd.labelEn,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : palette.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              l10n.habitTimeOfDayLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: HabitTimeOfDay.values.map((slot) {
                final selected = _timeOfDay == slot;
                return ChoiceChip(
                  avatar: Icon(
                    slot.icon,
                    size: 16,
                    color: selected ? selectedColor : palette.textSecondary,
                  ),
                  label: Text(_timeOfDayLabel(l10n, slot)),
                  selected: selected,
                  onSelected: (_) => setState(() => _timeOfDay = slot),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Text(
              l10n.habitCategoryLabel,
              style: theme.textTheme.labelSmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final cat in (isId
                    ? HabitTemplates.suggestedCategoriesId
                    : HabitTemplates.suggestedCategoriesEn))
                  ChoiceChip(
                    label: Text(cat, style: const TextStyle(fontSize: 12)),
                    selected: _categoryController.text.trim().toLowerCase() ==
                        cat.toLowerCase(),
                    onSelected: (sel) => setState(
                      () => _categoryController.text = sel ? cat : '',
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _categoryController,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.habitCategoryCustomLabel,
                hintText: l10n.habitCategoryHint,
                isDense: true,
              ),
              onChanged: (_) => setState(() {}),
            ),
            if (_habitType == HabitType.build) ...[
              const SizedBox(height: 18),
              Text(
                l10n.habitTargetCountLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _targetController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.habitTargetFieldLabel,
                        isDense: true,
                      ),
                      onChanged: (v) {
                        final n = int.tryParse(v.trim());
                        if (n != null && n >= 1) {
                          setState(() => _targetCount = n);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _unitController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: l10n.habitUnitLabel,
                        hintText: l10n.habitUnitHint,
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _stepController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.habitStepLabel,
                        isDense: true,
                      ),
                      onChanged: (v) {
                        final n = int.tryParse(v.trim());
                        if (n != null && n >= 1) {
                          setState(() => _stepSize = n);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                l10n.habitFocusTimerLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _focusPresets.map((m) {
                  final selected = _focusDurationMinutes == m;
                  return ChoiceChip(
                    label: Text(
                      m == 0 ? l10n.habitFocusTimerOff : '${m}m',
                      style: const TextStyle(fontSize: 12),
                    ),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _focusDurationMinutes = m),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.habitReminderLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        _reminderTime ?? l10n.habitReminderNone,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_reminderTime != null)
                  IconButton(
                    tooltip: l10n.commonDelete,
                    onPressed: () => setState(() => _reminderTime = null),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: palette.textMuted,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _pickReminderTime,
                  icon: const Icon(Icons.alarm_rounded, size: 16),
                  label: Text(
                    _reminderTime ?? l10n.habitReminderSet,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _titleController.text.trim().isEmpty ? null : _save,
                child: Text(_isEditing ? l10n.commonSave : l10n.commonCreate),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
