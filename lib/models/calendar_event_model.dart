import 'package:material_ui/material_ui.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:intl/intl.dart';

/// Represents one of the user's Google Calendars.
@immutable
class CalendarInfoModel {
  static const String localCalendarId = 'local_calendar';

  const CalendarInfoModel({
    required this.id,
    required this.summary,
    this.primary = false,
    this.backgroundColorHex,
    this.accessRole = 'reader',
    this.selected = true,
  });

  factory CalendarInfoModel.localCalendar({String summary = 'Hihuu Lokal'}) {
    return CalendarInfoModel(
      id: localCalendarId,
      summary: summary,
      primary: false,
      backgroundColorHex: '#4F8CFF',
      accessRole: 'owner',
      selected: true,
    );
  }

  final String id;
  final String summary;
  final bool primary;
  final String? backgroundColorHex;
  final String accessRole;
  final bool selected;

  bool get isLocal => id == localCalendarId;

  bool get isWritable =>
      accessRole == 'owner' || accessRole == 'writer';

  Color get color => _parseHexColor(backgroundColorHex) ?? const Color(0xFF4F8CFF);

  factory CalendarInfoModel.fromGoogle(
    gcal.CalendarListEntry entry, {
    bool? selectedOverride,
  }) {
    return CalendarInfoModel(
      id: entry.id ?? '',
      summary: (entry.summaryOverride?.trim().isNotEmpty == true)
          ? entry.summaryOverride!.trim()
          : (entry.summary?.trim().isNotEmpty == true
              ? entry.summary!.trim()
              : 'Calendar'),
      primary: entry.primary ?? false,
      backgroundColorHex: entry.backgroundColor,
      accessRole: entry.accessRole ?? 'reader',
      selected: selectedOverride ?? (entry.selected ?? true),
    );
  }

  CalendarInfoModel copyWith({bool? selected}) {
    return CalendarInfoModel(
      id: id,
      summary: summary,
      primary: primary,
      backgroundColorHex: backgroundColorHex,
      accessRole: accessRole,
      selected: selected ?? this.selected,
    );
  }
}

/// Normalized representation of a Google Calendar event.
@immutable
class CalendarEventModel {
  const CalendarEventModel({
    required this.id,
    required this.calendarId,
    required this.title,
    required this.start,
    required this.end,
    required this.isAllDay,
    this.description = '',
    this.location = '',
    this.calendarSummary = '',
    this.colorHex,
    this.htmlLink,
    this.isReadOnly = false,
  });

  final String id;
  final String calendarId;
  final String title;
  final DateTime start;
  final DateTime end;
  final bool isAllDay;
  final String description;
  final String location;
  final String calendarSummary;
  final String? colorHex;
  final String? htmlLink;
  final bool isReadOnly;

  bool get isLocal =>
      calendarId == CalendarInfoModel.localCalendarId ||
      id.startsWith('local_');

  Color get accentColor => _parseHexColor(colorHex) ?? const Color(0xFF4F8CFF);

  /// Inclusive calendar day range check.
  /// For all-day events, Google stores [end] as exclusive midnight, so a
  /// 1-day event on Dec 19 has start=Dec 19 and end=Dec 20.
  bool occursOn(DateTime day) {
    final target = DateTime(day.year, day.month, day.day);
    final startDay = DateTime(start.year, start.month, start.day);
    final rawEndDay = DateTime(end.year, end.month, end.day);

    if (isAllDay) {
      final inclusiveEnd = rawEndDay.isAfter(startDay)
          ? rawEndDay.subtract(const Duration(days: 1))
          : startDay;
      return !target.isBefore(startDay) && !target.isAfter(inclusiveEnd);
    }

    // For timed events ending right at 00:00 of the next day, treat as ending on prior day.
    final isMidnightEnd = end.hour == 0 && end.minute == 0 && end.second == 0;
    final inclusiveEnd = (isMidnightEnd && rawEndDay.isAfter(startDay))
        ? rawEndDay.subtract(const Duration(days: 1))
        : rawEndDay;
    return !target.isBefore(startDay) && !target.isAfter(inclusiveEnd);
  }

  /// Concise time label for agenda rows.
  String get timeLabel {
    if (isAllDay) return 'All day';
    final fmt = DateFormat('HH:mm');
    return '${fmt.format(start)} – ${fmt.format(end)}';
  }

  /// Short start time for compact displays.
  String get startTimeLabel {
    if (isAllDay) return 'All day';
    return DateFormat('HH:mm').format(start);
  }

  /// Inclusive end date suitable for date pickers in the UI.
  DateTime get inclusiveEndDate {
    final startDay = DateTime(start.year, start.month, start.day);
    if (!isAllDay) return DateTime(end.year, end.month, end.day);
    final endDay = DateTime(end.year, end.month, end.day);
    return endDay.isAfter(startDay)
        ? endDay.subtract(const Duration(days: 1))
        : startDay;
  }

  factory CalendarEventModel.fromGoogle(
    gcal.Event event, {
    required String calendarId,
    String calendarSummary = '',
    String? calendarColorHex,
    bool isReadOnly = false,
  }) {
    final startObj = event.start;
    final endObj = event.end;
    final isAllDay = startObj?.date != null && startObj?.dateTime == null;

    DateTime start;
    DateTime end;

    if (isAllDay) {
      final sd = startObj!.date!;
      start = DateTime(sd.year, sd.month, sd.day);
      final ed = endObj?.date;
      end = ed != null
          ? DateTime(ed.year, ed.month, ed.day)
          : start.add(const Duration(days: 1));
    } else {
      start = (startObj?.dateTime ?? DateTime.now()).toLocal();
      end = (endObj?.dateTime ?? start.add(const Duration(hours: 1))).toLocal();
    }

    return CalendarEventModel(
      id: event.id ?? '',
      calendarId: calendarId,
      title: (event.summary?.trim().isNotEmpty == true)
          ? event.summary!.trim()
          : '(No title)',
      start: start,
      end: end,
      isAllDay: isAllDay,
      description: event.description?.trim() ?? '',
      location: event.location?.trim() ?? '',
      calendarSummary: calendarSummary,
      colorHex: calendarColorHex,
      htmlLink: event.htmlLink,
      isReadOnly: isReadOnly,
    );
  }

  gcal.Event toGoogleEvent() {
    if (isAllDay) {
      final startDate = DateTime.utc(start.year, start.month, start.day);
      final rawEndDate = DateTime.utc(end.year, end.month, end.day);
      final exclusiveEnd = rawEndDate.isAfter(startDate)
          ? rawEndDate
          : startDate.add(const Duration(days: 1));
      return gcal.Event(
        summary: title.trim(),
        description: description.trim().isEmpty ? null : description.trim(),
        location: location.trim().isEmpty ? null : location.trim(),
        start: gcal.EventDateTime(date: startDate),
        end: gcal.EventDateTime(date: exclusiveEnd),
      );
    }

    return gcal.Event(
      summary: title.trim(),
      description: description.trim().isEmpty ? null : description.trim(),
      location: location.trim().isEmpty ? null : location.trim(),
      start: gcal.EventDateTime(dateTime: start.toUtc()),
      end: gcal.EventDateTime(dateTime: end.toUtc()),
    );
  }

  CalendarEventModel copyWith({
    String? id,
    String? calendarId,
    String? title,
    DateTime? start,
    DateTime? end,
    bool? isAllDay,
    String? description,
    String? location,
    String? calendarSummary,
    String? colorHex,
    String? htmlLink,
    bool? isReadOnly,
  }) {
    return CalendarEventModel(
      id: id ?? this.id,
      calendarId: calendarId ?? this.calendarId,
      title: title ?? this.title,
      start: start ?? this.start,
      end: end ?? this.end,
      isAllDay: isAllDay ?? this.isAllDay,
      description: description ?? this.description,
      location: location ?? this.location,
      calendarSummary: calendarSummary ?? this.calendarSummary,
      colorHex: colorHex ?? this.colorHex,
      htmlLink: htmlLink ?? this.htmlLink,
      isReadOnly: isReadOnly ?? this.isReadOnly,
    );
  }
}

Color? _parseHexColor(String? hex) {
  if (hex == null || hex.trim().isEmpty) return null;
  var value = hex.trim().replaceFirst('#', '');
  if (value.length == 6) value = 'FF$value';
  if (value.length != 8) return null;
  final parsed = int.tryParse(value, radix: 16);
  if (parsed == null) return null;
  return Color(parsed);
}
