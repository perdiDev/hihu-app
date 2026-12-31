import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../models/habit_templates.dart';
import '../theme/app_theme.dart';
import 'app_date_picker.dart';
import 'horizontal_scroll_edge_fade.dart';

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
    this.startDate,
    this.endMode = HabitEndMode.none,
    this.endDate,
    this.endRepetitions,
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
  final DateTime? startDate;
  final HabitEndMode endMode;
  final DateTime? endDate;
  final int? endRepetitions;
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
    return Navigator.of(context).push<HabitEditorResult>(
      MaterialPageRoute<HabitEditorResult>(
        builder: (_) => HabitEditorSheet(existingHabit: existingHabit),
      ),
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
  late final TextEditingController _endRepsController;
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
  late DateTime _startDate;
  late HabitEndMode _endMode;
  DateTime? _endDate;
  late int _endRepetitions;
  String? _reminderTime;

  static const List<int> _endRepPresets = [7, 14, 21, 30, 60, 100];

  static const List<int> _focusPresets = [0, 10, 15, 20, 25, 30, 45, 60];

  static const List<String> _unitSuggestionsId = [
    'gelas',
    'menit',
    'halaman',
    'km',
    'kali',
    'ml',
  ];

  static const List<String> _unitSuggestionsEn = [
    'glasses',
    'min',
    'pages',
    'km',
    'times',
    'ml',
  ];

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
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final fallbackStart = habit != null
        ? DateTime(
            habit.createdAt.year,
            habit.createdAt.month,
            habit.createdAt.day,
          )
        : today;
    _startDate = habit?.startDate != null
        ? DateTime(
            habit!.startDate!.year,
            habit.startDate!.month,
            habit.startDate!.day,
          )
        : fallbackStart;
    _endMode = habit?.endMode ?? HabitEndMode.none;
    _endDate = habit?.endDate != null
        ? DateTime(
            habit!.endDate!.year,
            habit.endDate!.month,
            habit.endDate!.day,
          )
        : null;
    _endRepetitions = (habit?.endRepetitions ?? 0) > 0
        ? habit!.endRepetitions!
        : 21;
    _reminderTime = habit?.reminderTime;
    _targetController = TextEditingController(text: '$_targetCount');
    _unitController = TextEditingController(text: habit?.unit ?? '');
    _stepController = TextEditingController(text: '$_stepSize');
    _categoryController = TextEditingController(text: habit?.category ?? '');
    _endRepsController = TextEditingController(text: '$_endRepetitions');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _targetController.dispose();
    _unitController.dispose();
    _stepController.dispose();
    _categoryController.dispose();
    _endRepsController.dispose();
    super.dispose();
  }

  Color _onColor(Color bg) {
    return bg.computeLuminance() > 0.55
        ? const Color(0xFF151514)
        : Colors.white;
  }

  void _setTargetCount(int value) {
    final safe = value < 1 ? 1 : (value > 9999 ? 9999 : value);
    final safeStep = _stepSize.clamp(1, safe);
    setState(() {
      _targetCount = safe;
      _stepSize = safeStep;
      _targetController.text = '$safe';
      _targetController.selection = TextSelection.collapsed(
        offset: _targetController.text.length,
      );
      _stepController.text = '$safeStep';
    });
  }

  void _setStepSize(int value) {
    final safe = value.clamp(1, _targetCount < 1 ? 1 : _targetCount);
    setState(() {
      _stepSize = safe;
      _stepController.text = '$safe';
      _stepController.selection = TextSelection.collapsed(
        offset: _stepController.text.length,
      );
    });
  }

  void _applyTemplate(HabitTemplate tpl, bool isId) {
    HapticFeedback.selectionClick();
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
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, now.day);
      if (_endDate != null && _endDate!.isBefore(_startDate)) {
        _endDate = _startDate.add(const Duration(days: 30));
      }
    });
  }

  Future<void> _openIconColorPicker() async {
    final result = await showModalBottomSheet<({String iconKey, String colorHex})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _IconColorPickerSheet(
        initialIconKey: _iconKey,
        initialColorHex: _colorHex,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _iconKey = result.iconKey;
      _colorHex = result.colorHex;
    });
  }

  Future<void> _openCustomColorPicker() async {
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final picked = await _showCustomColorPickerDialog(
      context,
      initialColor: HabitColors.parse(_colorHex, fallback: context.palette.accent),
      isId: isId,
    );
    if (picked == null || !mounted) return;
    setState(() => _colorHex = HabitColors.toHex(picked));
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;
    final parsedTarget =
        int.tryParse(_targetController.text.trim()) ?? _targetCount;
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
        startDate: _startDate,
        endMode: _endMode,
        endDate: _endMode == HabitEndMode.date
            ? (_endDate ?? _startDate.add(const Duration(days: 30)))
            : null,
        endRepetitions: _endMode == HabitEndMode.repetitions
            ? ((int.tryParse(_endRepsController.text.trim()) ?? _endRepetitions)
                .clamp(1, 9999))
            : null,
      ),
    );
  }

  String _formatShortDate(DateTime date, bool isId) {
    const monthsId = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
    ];
    const monthsEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final m = (isId ? monthsId : monthsEn)[date.month - 1];
    return '${date.day} $m ${date.year}';
  }

  String? _relativeDateTag(DateTime date, bool isId) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final d = DateTime(date.year, date.month, date.day);
    final diff = d.difference(today).inDays;
    if (diff == 0) return isId ? 'Hari ini' : 'Today';
    if (diff == 1) return isId ? 'Besok' : 'Tomorrow';
    if (diff == -1) return isId ? 'Kemarin' : 'Yesterday';
    return null;
  }

  String _formatDateLabel(DateTime date, bool isId) {
    return _formatShortDate(date, isId);
  }

  Future<void> _pickStartDate() async {
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _startDate = DateTime(picked.year, picked.month, picked.day);
      if (_endDate != null && _endDate!.isBefore(_startDate)) {
        _endDate = _startDate;
      }
    });
  }

  Future<void> _pickEndDate() async {
    final initial = _endDate != null && !_endDate!.isBefore(_startDate)
        ? _endDate!
        : _startDate.add(const Duration(days: 30));
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _startDate,
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _endDate = DateTime(picked.year, picked.month, picked.day);
    });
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

  String _frequencySummary(AppLocalizations l10n, bool isId) {
    switch (_frequency) {
      case HabitFrequency.daily:
        return l10n.habitFrequencyDaily;
      case HabitFrequency.weeklyTarget:
        return isId
            ? '${_weeklyTarget}x / minggu'
            : '${_weeklyTarget}x / week';
      case HabitFrequency.specificDays:
        final count = _selectedDays.length;
        return isId ? '$count hari / minggu' : '$count days / week';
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
    final theme = Theme.of(context);
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final selectedColor =
        HabitColors.parse(_colorHex, fallback: palette.accent);
    final onSelectedColor = _onColor(selectedColor);
    final hasTitle = _titleController.text.trim().isNotEmpty;
    final unitText = _unitController.text.trim();
    final targetSummary = _habitType == HabitType.build &&
            (_targetCount > 1 || unitText.isNotEmpty)
        ? '$_targetCount${unitText.isNotEmpty ? ' $unitText' : ''}'
        : null;
    final unitSuggestions = isId ? _unitSuggestionsId : _unitSuggestionsEn;
    final categories = isId
        ? HabitTemplates.suggestedCategoriesId
        : HabitTemplates.suggestedCategoriesEn;

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        backgroundColor: palette.canvas,
        scrolledUnderElevation: 0,
        title: Text(
          _isEditing ? l10n.habitEditTitle : l10n.habitNewTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
        actions: [
          if (_isEditing) ...[
            IconButton(
              tooltip: widget.existingHabit!.isArchived
                  ? l10n.habitUnarchive
                  : l10n.habitArchive,
              icon: Icon(
                widget.existingHabit!.isArchived
                    ? LucideIcons.archiveRestore
                    : LucideIcons.archive,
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
                LucideIcons.trash2,
                size: 20,
                color: palette.danger,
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
          const SizedBox(width: 4),
        ],
      ),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Hero Identity & Live Preview Card ──────────────────────────
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      selectedColor.withValues(
                        alpha: palette.isDark ? 0.22 : 0.13,
                      ),
                      selectedColor.withValues(
                        alpha: palette.isDark ? 0.08 : 0.04,
                      ),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selectedColor.withValues(alpha: 0.30),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        // Tappable icon avatar with edit badge
                        GestureDetector(
                          onTap: _openIconColorPicker,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: selectedColor.withValues(alpha: 0.20),
                                  borderRadius: BorderRadius.circular(17),
                                  border: Border.all(
                                    color: selectedColor.withValues(alpha: 0.38),
                                    width: 1.5,
                                  ),
                                ),
                                child: Icon(
                                  HabitIcons.resolve(_iconKey),
                                  color: selectedColor,
                                  size: 28,
                                ),
                              ),
                              Positioned(
                                right: -4,
                                bottom: -4,
                                child: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          selectedColor.withValues(alpha: 0.5),
                                    ),
                                  ),
                                  child: Icon(
                                    LucideIcons.pencil,
                                    size: 11,
                                    color: selectedColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasTitle
                                    ? _titleController.text.trim()
                                    : (isId
                                        ? 'Nama habit kamu'
                                        : 'Your habit name'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: hasTitle
                                      ? palette.textPrimary
                                      : palette.textMuted,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: [
                                  _PreviewBadge(
                                    icon: _habitType == HabitType.quit
                                        ? LucideIcons.ban
                                        : LucideIcons.trendingUp,
                                    label: _habitType == HabitType.quit
                                        ? l10n.habitQuitBadge
                                        : _frequencySummary(l10n, isId),
                                    color: selectedColor,
                                  ),
                                  _PreviewBadge(
                                    icon: _timeOfDay.icon,
                                    label: _timeOfDayLabel(l10n, _timeOfDay),
                                    color: palette.textSecondary,
                                    subtle: true,
                                  ),
                                  if (targetSummary != null)
                                    _PreviewBadge(
                                      icon: LucideIcons.target,
                                      label: targetSummary,
                                      color: selectedColor,
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Quick color swatch strip directly in Hero card
                    SizedBox(
                      height: 30,
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: _openCustomColorPicker,
                            child: Tooltip(
                              message: isId ? 'Warna kustom' : 'Custom color',
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: const SweepGradient(
                                    colors: [
                                      Color(0xFFEF4444),
                                      Color(0xFFF59E0B),
                                      Color(0xFF10B981),
                                      Color(0xFF3B82F6),
                                      Color(0xFFA855F7),
                                      Color(0xFFEF4444),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: palette.surface,
                                    width: 1.5,
                                  ),
                                ),
                                child: const Icon(
                                  LucideIcons.pipette,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Builder(
                              builder: (_) {
                                final isCustom = !HabitColors.isInPalette(_colorHex);
                                final swatches = isCustom
                                    ? [_colorHex, ...HabitColors.palette]
                                    : HabitColors.palette;
                                return HorizontalScrollEdgeFade(
                                  fadeWidth: 20,
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: swatches.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, i) {
                                    final hex = swatches[i];
                                    final color = HabitColors.parse(hex);
                                    final selected = hex.toLowerCase() ==
                                        _colorHex.toLowerCase();
                                    return GestureDetector(
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        setState(() => _colorHex = hex);
                                      },
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                          border: selected
                                              ? Border.all(
                                                  color: palette.textPrimary,
                                                  width: 2.2,
                                                )
                                              : Border.all(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.35),
                                                  width: 1,
                                                ),
                                        ),
                                        child: selected
                                            ? Icon(
                                                LucideIcons.check,
                                                size: 13,
                                                color: _onColor(color),
                                              )
                                            : null,
                                      ),
                                    );
                                  },
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: _openIconColorPicker,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: palette.surface.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: palette.hairline),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    LucideIcons.palette,
                                    size: 13,
                                    color: palette.textSecondary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isId ? 'Ikon' : 'Icon',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: palette.textPrimary,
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
                ),
              ),

              // ── Quick Templates (create mode only) ─────────────────────────
              if (!_isEditing) ...[
                const SizedBox(height: 16),
                _SectionHeader(
                  icon: LucideIcons.sparkles,
                  title: l10n.habitTemplatesLabel,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: HorizontalScrollEdgeFade(
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: HabitTemplates.all.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final tpl = HabitTemplates.all[i];
                      final c = HabitColors.parse(tpl.colorHex);
                      return InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _applyTemplate(tpl, isId),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.hairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  color: c.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  HabitIcons.resolve(tpl.iconKey),
                                  size: 13,
                                  color: c,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                tpl.title(isId),
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  ),
                ),
              ],

              // ── Section 1: Identity ────────────────────────────────────────
              const SizedBox(height: 20),
              _SectionHeader(
                icon: LucideIcons.type,
                title: isId ? 'Identitas' : 'Identity',
              ),
              const SizedBox(height: 8),
              _FormSectionCard(
                children: [
                  _SegmentedControl<HabitType>(
                    selected: _habitType,
                    accentColor: selectedColor,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _habitType = val);
                    },
                    options: [
                      _SegmentOption(
                        value: HabitType.build,
                        icon: LucideIcons.trendingUp,
                        label: isId ? 'Bangun habit' : 'Build',
                      ),
                      _SegmentOption(
                        value: HabitType.quit,
                        icon: LucideIcons.ban,
                        label: isId ? 'Hentikan' : 'Quit',
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: l10n.habitTitleLabel,
                      hintText: l10n.habitTitleHint,
                      filled: true,
                      fillColor: palette.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.hairline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: selectedColor, width: 1.5),
                      ),
                      suffixIcon: hasTitle
                          ? IconButton(
                              icon: Icon(
                                LucideIcons.x,
                                size: 16,
                                color: palette.textMuted,
                              ),
                              onPressed: () {
                                _titleController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _descController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    maxLines: 3,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: l10n.habitDescriptionLabel,
                      hintText: l10n.habitDescriptionHint,
                      filled: true,
                      fillColor: palette.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.hairline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: selectedColor, width: 1.5),
                      ),
                    ),
                  ),
                ],
              ),

              // ── Section 2: Schedule ────────────────────────────────────────
              const SizedBox(height: 20),
              _SectionHeader(
                icon: LucideIcons.calendarDays,
                title: isId ? 'Jadwal' : 'Schedule',
              ),
              const SizedBox(height: 8),
              _FormSectionCard(
                children: [
                  _SegmentedControl<HabitFrequency>(
                    selected: _frequency,
                    accentColor: selectedColor,
                    onChanged: (val) {
                      HapticFeedback.selectionClick();
                      setState(() => _frequency = val);
                    },
                    options: [
                      _SegmentOption(
                        value: HabitFrequency.daily,
                        label: isId ? 'Harian' : 'Daily',
                      ),
                      _SegmentOption(
                        value: HabitFrequency.specificDays,
                        label: isId ? 'Hari tertentu' : 'Specific',
                      ),
                      _SegmentOption(
                        value: HabitFrequency.weeklyTarget,
                        label: isId ? 'Mingguan' : 'Weekly',
                      ),
                    ],
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: _frequency == HabitFrequency.daily
                        ? const SizedBox(width: double.infinity)
                        : Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: _frequency == HabitFrequency.specificDays
                                ? Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: _weekdays.map((wd) {
                                      final selected =
                                          _selectedDays.contains(wd.day);
                                      return InkWell(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            if (selected &&
                                                _selectedDays.length > 1) {
                                              _selectedDays.remove(wd.day);
                                            } else {
                                              _selectedDays.add(wd.day);
                                            }
                                          });
                                        },
                                        child: AnimatedContainer(
                                          duration:
                                              const Duration(milliseconds: 160),
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: selected
                                                ? selectedColor
                                                : palette.surfaceSubtle,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: selected
                                                  ? selectedColor
                                                  : palette.hairline,
                                            ),
                                          ),
                                          alignment: Alignment.center,
                                          child: Text(
                                            isId ? wd.labelId : wd.labelEn,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w700,
                                              color: selected
                                                  ? onSelectedColor
                                                  : palette.textSecondary,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  )
                                : Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          l10n.habitWeeklyTargetLabel,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: palette.textPrimary,
                                          ),
                                        ),
                                      ),
                                      _StepperControl(
                                        valueText: '${_weeklyTarget}x',
                                        canDecrement: _weeklyTarget > 1,
                                        canIncrement: _weeklyTarget < 7,
                                        accentColor: selectedColor,
                                        onDecrement: () => setState(
                                            () => _weeklyTarget -= 1),
                                        onIncrement: () => setState(
                                            () => _weeklyTarget += 1),
                                      ),
                                    ],
                                  ),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1, color: palette.hairline),
                  ),
                  Text(
                    isId ? 'Waktu pelaksanaan' : 'Time of day',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 36,
                    child: HorizontalScrollEdgeFade(
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: HabitTimeOfDay.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) {
                          final slot = HabitTimeOfDay.values[i];
                          final selected = _timeOfDay == slot;
                          return _SelectablePill(
                            icon: slot.icon,
                            label: _timeOfDayLabel(l10n, slot),
                            selected: selected,
                            accentColor: selectedColor,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _timeOfDay = slot);
                            },
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),

              // ── Section 3: Target & Focus (build mode only) ────────────────
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _habitType != HabitType.build
                    ? const SizedBox(width: double.infinity)
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 20),
                          _SectionHeader(
                            icon: LucideIcons.target,
                            title: isId ? 'Target & Fokus' : 'Target & Focus',
                          ),
                          const SizedBox(height: 8),
                          _FormSectionCard(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          l10n.habitTargetCountLabel,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: palette.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          l10n.habitTargetCountHint,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: palette.textMuted,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _EditableStepper(
                                    controller: _targetController,
                                    accentColor: selectedColor,
                                    canDecrement: _targetCount > 1,
                                    onDecrement: () =>
                                        _setTargetCount(_targetCount - 1),
                                    onIncrement: () =>
                                        _setTargetCount(_targetCount + 1),
                                    onChanged: (v) {
                                      final n = int.tryParse(v.trim());
                                      if (n != null && n >= 1) {
                                        setState(() {
                                          _targetCount = n;
                                          if (_stepSize > n) {
                                            _stepSize = n;
                                            _stepController.text = '$n';
                                          }
                                        });
                                      }
                                    },
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _unitController,
                                textCapitalization:
                                    TextCapitalization.none,
                                textInputAction: TextInputAction.done,
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: l10n.habitUnitLabel,
                                  hintText: l10n.habitUnitHint,
                                  filled: true,
                                  fillColor: palette.surfaceSubtle,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide.none,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide:
                                        BorderSide(color: palette.hairline),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: selectedColor,
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 30,
                                child: HorizontalScrollEdgeFade(
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: unitSuggestions.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 6),
                                    itemBuilder: (_, i) {
                                      final u = unitSuggestions[i];
                                      final selected = _unitController.text
                                              .trim()
                                              .toLowerCase() ==
                                          u.toLowerCase();
                                      return _SelectablePill(
                                        label: u,
                                        selected: selected,
                                        accentColor: selectedColor,
                                        compact: true,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() {
                                            _unitController.text =
                                                selected ? '' : u;
                                          });
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 200),
                                curve: Curves.easeOutCubic,
                                alignment: Alignment.topCenter,
                                child: _targetCount <= 1
                                    ? const SizedBox(width: double.infinity)
                                    : Padding(
                                        padding:
                                            const EdgeInsets.only(top: 14),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    l10n.habitStepLabel,
                                                    style: theme
                                                        .textTheme.bodyMedium
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          palette.textPrimary,
                                                    ),
                                                  ),
                                                  Text(
                                                    isId
                                                        ? 'Nilai per ketuk check-in'
                                                        : 'Added per check-in tap',
                                                    style: theme
                                                        .textTheme.bodySmall
                                                        ?.copyWith(
                                                      color: palette.textMuted,
                                                      fontSize: 11.5,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            _StepperControl(
                                              valueText: '+$_stepSize',
                                              canDecrement: _stepSize > 1,
                                              canIncrement:
                                                  _stepSize < _targetCount,
                                              accentColor: selectedColor,
                                              onDecrement: () =>
                                                  _setStepSize(_stepSize - 1),
                                              onIncrement: () =>
                                                  _setStepSize(_stepSize + 1),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                child:
                                    Divider(height: 1, color: palette.hairline),
                              ),
                              Row(
                                children: [
                                  Icon(
                                    LucideIcons.timer,
                                    size: 15,
                                    color: palette.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    l10n.habitFocusTimerLabel,
                                    style:
                                        theme.textTheme.labelMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      color: palette.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 34,
                                child: HorizontalScrollEdgeFade(
                                  child: ListView.separated(
                                    scrollDirection: Axis.horizontal,
                                    itemCount: _focusPresets.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(width: 6),
                                    itemBuilder: (_, i) {
                                      final m = _focusPresets[i];
                                      final selected =
                                          _focusDurationMinutes == m;
                                      return _SelectablePill(
                                        label: m == 0
                                            ? l10n.habitFocusTimerOff
                                            : '${m}m',
                                        selected: selected,
                                        accentColor: selectedColor,
                                        compact: true,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(
                                              () => _focusDurationMinutes = m);
                                        },
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
              ),

              // ── Section 3.5: Date Range / Duration ─────────────────────────
              const SizedBox(height: 20),
              _SectionHeader(
                icon: LucideIcons.calendarRange,
                title: isId ? 'Periode & Durasi' : 'Period & Duration',
              ),
              const SizedBox(height: 8),
              _FormSectionCard(
                children: [
                  Text(
                    isId ? 'Tanggal mulai' : 'Start date',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _pickStartDate,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: palette.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: palette.hairline),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.calendar,
                            size: 16,
                            color: selectedColor,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Row(
                              children: [
                                Text(
                                  _formatShortDate(_startDate, isId),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                if (_relativeDateTag(_startDate, isId)
                                    case final tag?) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color:
                                          selectedColor.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      tag,
                                      style:
                                          theme.textTheme.labelSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: selectedColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Icon(
                            LucideIcons.chevronRight,
                            size: 16,
                            color: palette.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isId ? 'Berakhir' : 'Ends',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SegmentedControl<HabitEndMode>(
                    selected: _endMode,
                    accentColor: selectedColor,
                    onChanged: (mode) {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _endMode = mode;
                        if (mode == HabitEndMode.date && _endDate == null) {
                          _endDate = _startDate.add(const Duration(days: 30));
                        }
                      });
                    },
                    options: [
                      _SegmentOption(
                        value: HabitEndMode.none,
                        icon: LucideIcons.infinity,
                        label: isId ? 'Tidak ada' : 'Never',
                      ),
                      _SegmentOption(
                        value: HabitEndMode.date,
                        icon: LucideIcons.calendarCheck,
                        label: isId ? 'Tanggal' : 'Date',
                      ),
                      _SegmentOption(
                        value: HabitEndMode.repetitions,
                        icon: LucideIcons.repeat,
                        label: isId ? 'Ulangi' : 'Reps',
                      ),
                    ],
                  ),
                  if (_endMode == HabitEndMode.date) ...[
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _pickEndDate,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.hairline),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.calendarCheck,
                              size: 16,
                              color: selectedColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _formatDateLabel(
                                  _endDate ??
                                      _startDate.add(const Duration(days: 30)),
                                  isId,
                                ),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              LucideIcons.chevronRight,
                              size: 16,
                              color: palette.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  if (_endMode == HabitEndMode.repetitions) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 34,
                      child: HorizontalScrollEdgeFade(
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _endRepPresets.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 6),
                          itemBuilder: (_, i) {
                            final preset = _endRepPresets[i];
                            final selected = _endRepetitions == preset;
                            return _SelectablePill(
                              label: isId ? '$preset kali' : '${preset}x',
                              selected: selected,
                              accentColor: selectedColor,
                              compact: true,
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() {
                                  _endRepetitions = preset;
                                  _endRepsController.text = '$preset';
                                });
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _endRepsController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (v) {
                        final parsed = int.tryParse(v);
                        if (parsed != null && parsed > 0) {
                          setState(() => _endRepetitions = parsed);
                        }
                      },
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: Icon(
                          LucideIcons.repeat,
                          size: 16,
                          color: palette.textMuted,
                        ),
                        labelText: isId
                            ? 'Jumlah pengulangan selesai'
                            : 'Completed repetitions',
                        suffixText: isId ? 'kali' : 'times',
                        filled: true,
                        fillColor: palette.surfaceSubtle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: palette.hairline),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide:
                              BorderSide(color: selectedColor, width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ],
              ),

              // ── Section 4: Category & Reminder ─────────────────────────────
              const SizedBox(height: 20),
              _SectionHeader(
                icon: LucideIcons.slidersHorizontal,
                title: isId ? 'Kategori & Pengingat' : 'Category & Reminder',
              ),
              const SizedBox(height: 8),
              _FormSectionCard(
                children: [
                  Text(
                    l10n.habitCategoryLabel,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 34,
                    child: HorizontalScrollEdgeFade(
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 6),
                        itemBuilder: (_, i) {
                          final cat = categories[i];
                          final selected =
                              _categoryController.text.trim().toLowerCase() ==
                                  cat.toLowerCase();
                          return _SelectablePill(
                            label: cat,
                            selected: selected,
                            accentColor: selectedColor,
                            compact: true,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(
                                () => _categoryController.text =
                                    selected ? '' : cat,
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _categoryController,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      isDense: true,
                      prefixIcon: Icon(
                        LucideIcons.tag,
                        size: 16,
                        color: palette.textMuted,
                      ),
                      labelText: l10n.habitCategoryCustomLabel,
                      hintText: l10n.habitCategoryHint,
                      filled: true,
                      fillColor: palette.surfaceSubtle,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: palette.hairline),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: selectedColor, width: 1.5),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Divider(height: 1, color: palette.hairline),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _reminderTime != null
                              ? selectedColor.withValues(alpha: 0.14)
                              : palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _reminderTime != null
                              ? LucideIcons.bellRing
                              : LucideIcons.bellOff,
                          size: 18,
                          color: _reminderTime != null
                              ? selectedColor
                              : palette.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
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
                                color: _reminderTime != null
                                    ? selectedColor
                                    : palette.textMuted,
                                fontWeight: _reminderTime != null
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_reminderTime != null) ...[
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: _pickReminderTime,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: selectedColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: selectedColor.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Text(
                              _reminderTime!,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: selectedColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Switch(
                        value: _reminderTime != null,
                        activeThumbColor: selectedColor,
                        onChanged: (enabled) {
                          if (enabled) {
                            _pickReminderTime();
                          } else {
                            setState(() => _reminderTime = null);
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: palette.surface,
          border: Border(top: BorderSide(color: palette.hairline)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: hasTitle ? selectedColor : null,
                foregroundColor: hasTitle ? onSelectedColor : null,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: hasTitle ? _save : null,
              child: Text(_isEditing ? l10n.commonSave : l10n.commonCreate),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helper Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: palette.textMuted),
          const SizedBox(width: 6),
          Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                  color: palette.textMuted,
                ),
          ),
        ],
      ),
    );
  }
}

class _FormSectionCard extends StatelessWidget {
  const _FormSectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _PreviewBadge extends StatelessWidget {
  const _PreviewBadge({
    required this.icon,
    required this.label,
    required this.color,
    this.subtle = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool subtle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: subtle
            ? palette.surface.withValues(alpha: 0.65)
            : color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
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
              color: subtle ? palette.textSecondary : color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentOption<T> {
  const _SegmentOption({
    required this.value,
    required this.label,
    this.icon,
  });

  final T value;
  final String label;
  final IconData? icon;
}

class _SegmentedControl<T> extends StatelessWidget {
  const _SegmentedControl({
    required this.selected,
    required this.options,
    required this.accentColor,
    required this.onChanged,
  });

  final T selected;
  final List<_SegmentOption<T>> options;
  final Color accentColor;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        children: options.map((opt) {
          final isSelected = opt.value == selected;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(opt.value),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                decoration: BoxDecoration(
                  color: isSelected ? palette.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  border: isSelected
                      ? Border.all(color: accentColor.withValues(alpha: 0.35))
                      : null,
                  boxShadow: isSelected && !palette.isDark
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (opt.icon != null) ...[
                      Icon(
                        opt.icon,
                        size: 14,
                        color: isSelected ? accentColor : palette.textMuted,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Flexible(
                      child: Text(
                        opt.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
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
    );
  }
}

class _SelectablePill extends StatelessWidget {
  const _SelectablePill({
    required this.label,
    required this.selected,
    required this.accentColor,
    required this.onTap,
    this.icon,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final Color accentColor;
  final VoidCallback onTap;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 11 : 12,
          vertical: compact ? 5 : 7,
        ),
        decoration: BoxDecoration(
          color: selected
              ? accentColor.withValues(alpha: 0.14)
              : palette.surfaceSubtle,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected
                ? accentColor.withValues(alpha: 0.55)
                : palette.hairline,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: compact ? 13 : 14,
                color: selected ? accentColor : palette.textSecondary,
              ),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: compact ? 12 : 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? accentColor : palette.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperControl extends StatelessWidget {
  const _StepperControl({
    required this.valueText,
    required this.canDecrement,
    required this.canIncrement,
    required this.accentColor,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String valueText;
  final bool canDecrement;
  final bool canIncrement;
  final Color accentColor;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: LucideIcons.minus,
            enabled: canDecrement,
            onTap: onDecrement,
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 40),
            child: Text(
              valueText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
          _StepperButton(
            icon: LucideIcons.plus,
            enabled: canIncrement,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _EditableStepper extends StatelessWidget {
  const _EditableStepper({
    required this.controller,
    required this.accentColor,
    required this.canDecrement,
    required this.onDecrement,
    required this.onIncrement,
    required this.onChanged,
  });

  final TextEditingController controller;
  final Color accentColor;
  final bool canDecrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: LucideIcons.minus,
            enabled: canDecrement,
            onTap: onDecrement,
          ),
          SizedBox(
            width: 48,
            child: TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 8),
              ),
              onChanged: onChanged,
            ),
          ),
          _StepperButton(
            icon: LucideIcons.plus,
            enabled: true,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onTap();
            }
          : null,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? palette.textPrimary : palette.textMuted.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Icon & Color Picker Bottom Sheet + FlexColorPicker Dialog
// ─────────────────────────────────────────────────────────────────────────────

Future<Color?> _showCustomColorPickerDialog(
  BuildContext context, {
  required Color initialColor,
  required bool isId,
}) async {
  Color pickedColor = initialColor;
  final theme = Theme.of(context);
  final palette = context.palette;

  final confirmed = await ColorPicker(
    color: pickedColor,
    onColorChanged: (color) => pickedColor = color,
    width: 38,
    height: 38,
    borderRadius: 10,
    spacing: 6,
    runSpacing: 6,
    wheelDiameter: 180,
    wheelWidth: 18,
    enableShadesSelection: true,
    showColorCode: true,
    showMaterialName: false,
    showColorName: true,
    copyPasteBehavior: const ColorPickerCopyPasteBehavior(
      longPressMenu: true,
      editFieldCopyButton: true,
    ),
    heading: Text(
      isId ? 'Pilih Warna Kustom' : 'Pick Custom Color',
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: palette.textPrimary,
      ),
    ),
    subheading: Text(
      isId ? 'Pilih gradasi warna' : 'Select color shade',
      style: theme.textTheme.labelMedium?.copyWith(
        color: palette.textSecondary,
      ),
    ),
    wheelSubheading: Text(
      isId ? 'Warna pilihan & gradasinya' : 'Selected color & its shades',
      style: theme.textTheme.labelMedium?.copyWith(
        color: palette.textSecondary,
      ),
    ),
    colorCodePrefixStyle: theme.textTheme.bodySmall?.copyWith(
      color: palette.textMuted,
    ),
    colorCodeTextStyle: theme.textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: palette.textPrimary,
    ),
    selectedPickerTypeColor: palette.accent,
    pickersEnabled: const <ColorPickerType, bool>{
      ColorPickerType.both: false,
      ColorPickerType.primary: true,
      ColorPickerType.accent: true,
      ColorPickerType.bw: false,
      ColorPickerType.custom: false,
      ColorPickerType.wheel: true,
    },
    actionButtons: ColorPickerActionButtons(
      dialogOkButtonLabel: isId ? 'Gunakan' : 'Use',
      dialogCancelButtonLabel: isId ? 'Batal' : 'Cancel',
    ),
  ).showPickerDialog(
    context,
    backgroundColor: palette.surface,
    actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    constraints: const BoxConstraints(
      minHeight: 460,
      minWidth: 300,
      maxWidth: 340,
    ),
  );

  return confirmed ? pickedColor : null;
}

class _IconColorPickerSheet extends StatefulWidget {
  const _IconColorPickerSheet({
    required this.initialIconKey,
    required this.initialColorHex,
  });

  final String initialIconKey;
  final String initialColorHex;

  @override
  State<_IconColorPickerSheet> createState() => _IconColorPickerSheetState();
}

class _IconColorPickerSheetState extends State<_IconColorPickerSheet> {
  late String _iconKey;
  late String _colorHex;

  @override
  void initState() {
    super.initState();
    _iconKey = widget.initialIconKey;
    _colorHex = widget.initialColorHex;
  }

  Future<void> _pickCustomColor() async {
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final picked = await _showCustomColorPickerDialog(
      context,
      initialColor: HabitColors.parse(_colorHex, fallback: context.palette.accent),
      isId: isId,
    );
    if (picked == null || !mounted) return;
    setState(() => _colorHex = HabitColors.toHex(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final isId = Localizations.localeOf(context).languageCode == 'id';
    final selectedColor =
        HabitColors.parse(_colorHex, fallback: palette.accent);
    final onSelectedColor = selectedColor.computeLuminance() > 0.55
        ? const Color(0xFF151514)
        : Colors.white;
    final isCustomColor = !HabitColors.isInPalette(_colorHex);
    final maxHeight = MediaQuery.of(context).size.height * 0.82;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: selectedColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selectedColor.withValues(alpha: 0.38),
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      HabitIcons.resolve(_iconKey),
                      color: selectedColor,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isId ? 'Pilih Ikon & Warna' : 'Choose Icon & Color',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        Text(
                          _colorHex.toUpperCase(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: selectedColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: palette.hairline),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          l10n.habitColorLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: palette.textMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${HabitColors.palette.length})',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: _pickCustomColor,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: isCustomColor
                                  ? selectedColor.withValues(alpha: 0.14)
                                  : palette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: isCustomColor
                                    ? selectedColor
                                    : palette.hairline,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  LucideIcons.pipette,
                                  size: 13,
                                  color: isCustomColor
                                      ? selectedColor
                                      : palette.textSecondary,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isId ? 'Warna kustom' : 'Custom color',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: isCustomColor
                                        ? selectedColor
                                        : palette.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 11,
                      runSpacing: 11,
                      children: [
                        if (isCustomColor)
                          GestureDetector(
                            onTap: _pickCustomColor,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: selectedColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.textPrimary,
                                  width: 2.5,
                                ),
                              ),
                              child: Icon(
                                LucideIcons.check,
                                size: 16,
                                color: onSelectedColor,
                              ),
                            ),
                          ),
                        ...HabitColors.palette.map((hex) {
                          final color = HabitColors.parse(hex);
                          final selected =
                              hex.toLowerCase() == _colorHex.toLowerCase();
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _colorHex = hex);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: selected
                                    ? Border.all(
                                        color: palette.textPrimary,
                                        width: 2.5,
                                      )
                                    : null,
                              ),
                              child: selected
                                  ? Icon(
                                      LucideIcons.check,
                                      size: 16,
                                      color: color.computeLuminance() > 0.55
                                          ? const Color(0xFF151514)
                                          : Colors.white,
                                    )
                                  : null,
                            ),
                          );
                        }),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Text(
                          l10n.habitIconLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: palette.textMuted,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${HabitIcons.all.length})',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: palette.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: HabitIcons.all.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                      ),
                      itemBuilder: (_, i) {
                        final entry = HabitIcons.all.entries.elementAt(i);
                        final selected = entry.key == _iconKey;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _iconKey = entry.key);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            decoration: BoxDecoration(
                              color: selected
                                  ? selectedColor.withValues(alpha: 0.16)
                                  : palette.surfaceSubtle,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? selectedColor
                                    : palette.hairline,
                                width: selected ? 1.5 : 1,
                              ),
                            ),
                            child: Icon(
                              entry.value,
                              size: 21,
                              color: selected
                                  ? selectedColor
                                  : palette.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                color: palette.surface,
                border: Border(top: BorderSide(color: palette.hairline)),
              ),
              child: SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: selectedColor,
                    foregroundColor: onSelectedColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () => Navigator.of(context).pop(
                    (iconKey: _iconKey, colorHex: _colorHex),
                  ),
                  child: Text(isId ? 'Terapkan' : 'Apply'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
