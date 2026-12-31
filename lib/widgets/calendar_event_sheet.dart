import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/calendar_event_model.dart';
import '../theme/app_theme.dart';
import 'app_date_picker.dart';
import 'modern_dropdown_field.dart';

enum CalendarSheetAction { save, delete }

class CalendarEventSheetResult {
  const CalendarEventSheetResult({
    required this.action,
    required this.calendarId,
    required this.title,
    required this.start,
    required this.end,
    required this.isAllDay,
    this.description = '',
    this.location = '',
  });

  final CalendarSheetAction action;
  final String calendarId;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool isAllDay;
  final String description;
  final String location;
}

class CalendarEventSheet extends StatefulWidget {
  const CalendarEventSheet({
    super.key,
    required this.calendars,
    required this.initialDate,
    this.existingEvent,
  });

  final List<CalendarInfoModel> calendars;
  final DateTime initialDate;
  final CalendarEventModel? existingEvent;

  static Future<CalendarEventSheetResult?> show(
    BuildContext context, {
    required List<CalendarInfoModel> calendars,
    required DateTime initialDate,
    CalendarEventModel? existingEvent,
  }) {
    return showModalBottomSheet<CalendarEventSheetResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CalendarEventSheet(
        calendars: calendars,
        initialDate: initialDate,
        existingEvent: existingEvent,
      ),
    );
  }

  @override
  State<CalendarEventSheet> createState() => _CalendarEventSheetState();
}

class _CalendarEventSheetState extends State<CalendarEventSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _locationController;
  late final TextEditingController _descriptionController;

  late String _selectedCalendarId;
  late bool _isAllDay;
  late DateTime _startDate;
  late DateTime _endDate;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;

  bool get _isEditing => widget.existingEvent != null;
  bool get _isReadOnly => widget.existingEvent?.isReadOnly ?? false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingEvent;

    _titleController = TextEditingController(text: existing?.title ?? '');
    _locationController = TextEditingController(text: existing?.location ?? '');
    _descriptionController =
        TextEditingController(text: existing?.description ?? '');

    if (existing != null) {
      _selectedCalendarId = existing.calendarId;
      _isAllDay = existing.isAllDay;
      _startDate = DateTime(
        existing.start.year,
        existing.start.month,
        existing.start.day,
      );
      _endDate = existing.inclusiveEndDate;
      _startTime = existing.isAllDay
          ? const TimeOfDay(hour: 9, minute: 0)
          : TimeOfDay.fromDateTime(existing.start);
      _endTime = existing.isAllDay
          ? const TimeOfDay(hour: 10, minute: 0)
          : TimeOfDay.fromDateTime(existing.end);
    } else {
      final primary = widget.calendars.where((c) => c.primary);
      _selectedCalendarId =
          primary.isNotEmpty ? primary.first.id : widget.calendars.first.id;
      _isAllDay = false;
      _startDate = DateTime(
        widget.initialDate.year,
        widget.initialDate.month,
        widget.initialDate.day,
      );
      _endDate = _startDate;

      final now = TimeOfDay.now();
      final nextHour = (now.hour + 1) % 24;
      _startTime = TimeOfDay(hour: nextHour, minute: 0);
      _endTime = TimeOfDay(hour: (nextHour + 1) % 24, minute: 0);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    if (_isReadOnly) return;
    final current = isStart ? _startDate : _endDate;
    final picked = await showAppDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) _endDate = _startDate;
      } else {
        _endDate = picked.isBefore(_startDate) ? _startDate : picked;
      }
    });
  }

  Future<void> _pickTime({required bool isStart}) async {
    if (_isReadOnly) return;
    final current = isStart ? _startTime : _endTime;
    final picked = await showTimePicker(
      context: context,
      initialTime: current,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startTime = picked;
        final startDt = _combine(_startDate, _startTime);
        final endDt = _combine(_endDate, _endTime);
        if (!endDt.isAfter(startDt)) {
          final adjusted = startDt.add(const Duration(hours: 1));
          _endDate = DateTime(adjusted.year, adjusted.month, adjusted.day);
          _endTime = TimeOfDay.fromDateTime(adjusted);
        }
      } else {
        _endTime = picked;
      }
    });
  }

  DateTime _combine(DateTime date, TimeOfDay time) {
    return DateTime(date.year, date.month, date.day, time.hour, time.minute);
  }

  void _save() {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    DateTime start;
    DateTime end;
    if (_isAllDay) {
      start = DateTime(_startDate.year, _startDate.month, _startDate.day);
      end = DateTime(_endDate.year, _endDate.month, _endDate.day)
          .add(const Duration(days: 1));
    } else {
      start = _combine(_startDate, _startTime);
      end = _combine(_endDate, _endTime);
      if (!end.isAfter(start)) {
        end = start.add(const Duration(hours: 1));
      }
    }

    Navigator.of(context).pop(
      CalendarEventSheetResult(
        action: CalendarSheetAction.save,
        calendarId: _selectedCalendarId,
        title: title,
        start: start,
        end: end,
        isAllDay: _isAllDay,
        location: _locationController.text.trim(),
        description: _descriptionController.text.trim(),
      ),
    );
  }

  void _delete() {
    Navigator.of(context).pop(
      CalendarEventSheetResult(
        action: CalendarSheetAction.delete,
        calendarId: _selectedCalendarId,
        title: _titleController.text.trim(),
        start: _startDate,
        end: _endDate,
        isAllDay: _isAllDay,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final dateFmt = DateFormat('EEE, d MMM yyyy');

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(
                  _isReadOnly
                      ? l10n.calendarEventDetailsTitle
                      : _isEditing
                          ? l10n.calendarEventEditTitle
                          : l10n.calendarEventNewTitle,
                  style: theme.textTheme.titleMedium,
                ),
                const Spacer(),
                if (_isEditing && !_isReadOnly)
                  IconButton(
                    tooltip: l10n.calendarEventDeleteTooltip,
                    icon: Icon(
                      LucideIcons.trash2,
                      size: 20,
                      color: palette.danger,
                    ),
                    onPressed: _delete,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleController,
              readOnly: _isReadOnly,
              autofocus: !_isEditing,
              textCapitalization: TextCapitalization.sentences,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(hintText: l10n.calendarEventTitleHint),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 14),

            // Date / Time group
            Container(
              decoration: context.shape.cardDecoration(
                palette,
                radiusOverride: context.shape.cardRadius.clamp(4, 16),
                colorOverride: palette.surfaceSubtle,
                showShadow: false,
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 8, 4),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.clock,
                          size: 18,
                          color: palette.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.calendarEventAllDay,
                          style: theme.textTheme.bodyMedium,
                        ),
                        const Spacer(),
                        Switch(
                          value: _isAllDay,
                          onChanged: _isReadOnly
                              ? null
                              : (val) => setState(() => _isAllDay = val),
                        ),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: palette.hairline),
                  _DateTimeRow(
                    label: l10n.calendarEventStarts,
                    dateText: dateFmt.format(_startDate),
                    timeText: _isAllDay ? null : _startTime.format(context),
                    onDateTap: () => _pickDate(isStart: true),
                    onTimeTap: () => _pickTime(isStart: true),
                  ),
                  Divider(height: 1, color: palette.hairline),
                  _DateTimeRow(
                    label: l10n.calendarEventEnds,
                    dateText: dateFmt.format(_endDate),
                    timeText: _isAllDay ? null : _endTime.format(context),
                    onDateTap: () => _pickDate(isStart: false),
                    onTimeTap: () => _pickTime(isStart: false),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            if (!_isEditing && widget.calendars.length > 1) ...[
              Text(l10n.calendarEventCalendarSection, style: theme.textTheme.labelSmall),
              const SizedBox(height: 8),
              ModernDropdownField<String>(
                sheetTitle: l10n.calendarEventCalendarLabel,
                value: _selectedCalendarId,
                options: [
                  for (final cal in widget.calendars)
                    AppDropdownOption<String>(
                      value: cal.id,
                      label: cal.summary,
                      leading: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: cal.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
                onChanged: (val) {
                  setState(() => _selectedCalendarId = val);
                },
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _locationController,
              readOnly: _isReadOnly,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.calendarEventLocationHint,
                prefixIcon: const Icon(LucideIcons.mapPin, size: 18),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descriptionController,
              readOnly: _isReadOnly,
              textCapitalization: TextCapitalization.sentences,
              minLines: 2,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: l10n.calendarEventNotesHint,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 18),
            if (!_isReadOnly)
              FilledButton(
                onPressed: _save,
                child: Text(
                  _isEditing
                      ? l10n.calendarEventSaveChanges
                      : l10n.calendarEventCreate,
                ),
              )
            else
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.commonClose),
              ),
          ],
        ),
      ),
    );
  }
}

class _DateTimeRow extends StatelessWidget {
  const _DateTimeRow({
    required this.label,
    required this.dateText,
    required this.onDateTap,
    required this.onTimeTap,
    this.timeText,
  });

  final String label;
  final String dateText;
  final String? timeText;
  final VoidCallback onDateTap;
  final VoidCallback onTimeTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              borderRadius: context.shape.borderRadiusOf(
                context.shape.chipRadius.clamp(2, 10),
              ),
              onTap: onDateTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(
                  dateText,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
          if (timeText != null)
            InkWell(
              borderRadius: context.shape.borderRadiusOf(
                context.shape.chipRadius.clamp(2, 10),
              ),
              onTap: onTimeTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: context.shape.borderRadiusOf(
                    context.shape.chipRadius.clamp(2, 10),
                  ),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  timeText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
