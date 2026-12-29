import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../theme/app_theme.dart';

class HabitEditorResult {
  const HabitEditorResult({
    required this.title,
    this.description = '',
    this.iconKey = HabitIcons.defaultKey,
    this.colorHex = HabitColors.defaultHex,
    this.frequency = HabitFrequency.daily,
    this.targetDays = const [1, 2, 3, 4, 5, 6, 7],
    this.targetCount = 1,
    this.weeklyTarget = 0,
    this.reminderTime,
    this.deleteRequested = false,
    this.archiveToggled = false,
  });

  final String title;
  final String description;
  final String iconKey;
  final String colorHex;
  final HabitFrequency frequency;
  final List<int> targetDays;
  final int targetCount;
  final int weeklyTarget;
  final String? reminderTime;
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
  late String _iconKey;
  late String _colorHex;
  late HabitFrequency _frequency;
  late Set<int> _selectedDays;
  late int _targetCount;
  late int _weeklyTarget;
  String? _reminderTime;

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
    _frequency = habit?.frequency ?? HabitFrequency.daily;
    _selectedDays = Set<int>.of(
      habit?.targetDays ?? const [1, 2, 3, 4, 5, 6, 7],
    );
    _targetCount = habit?.safeTargetCount ?? 1;
    _weeklyTarget = (habit?.weeklyTarget ?? 0) > 0 ? habit!.weeklyTarget : 3;
    _reminderTime = habit?.reminderTime;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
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
        frequency: _frequency,
        targetDays: days,
        targetCount: _targetCount,
        weeklyTarget:
            _frequency == HabitFrequency.weeklyTarget ? _weeklyTarget : 0,
        reminderTime: _reminderTime,
      ),
    );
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
            TextField(
              controller: _titleController,
              autofocus: !_isEditing,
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
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.habitTargetCountLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.habitTargetCountHint,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.outlined(
                  onPressed: _targetCount > 1
                      ? () => setState(() => _targetCount -= 1)
                      : null,
                  icon: const Icon(Icons.remove_rounded, size: 18),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Text(
                    '$_targetCount',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton.outlined(
                  onPressed: _targetCount < 20
                      ? () => setState(() => _targetCount += 1)
                      : null,
                  icon: const Icon(Icons.add_rounded, size: 18),
                ),
              ],
            ),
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
