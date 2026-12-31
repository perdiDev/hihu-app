import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:hihuu/models/calendar_event_model.dart';

void main() {
  group('CalendarEventModel', () {
    test('handles exclusive end date for all-day Google events', () {
      final raw = gcal.Event(
        id: 'ev1',
        summary: 'Team Offsite',
        start: gcal.EventDateTime(date: DateTime(2026, 12, 19)),
        end: gcal.EventDateTime(date: DateTime(2026, 12, 20)),
      );

      final event = CalendarEventModel.fromGoogle(
        raw,
        calendarId: 'primary',
        calendarSummary: 'Main',
        calendarColorHex: '#4F8CFF',
      );

      expect(event.isAllDay, isTrue);
      expect(event.timeLabel, 'All day');
      expect(event.occursOn(DateTime(2026, 12, 19)), isTrue);
      expect(event.occursOn(DateTime(2026, 12, 20)), isFalse);
      expect(event.inclusiveEndDate, DateTime(2026, 12, 19));
    });

    test('handles multi-day all-day events accurately', () {
      final event = CalendarEventModel(
        id: 'ev2',
        calendarId: 'primary',
        title: 'Conference',
        start: DateTime(2026, 12, 10),
        end: DateTime(2026, 12, 13), // exclusive -> 10, 11, 12
        isAllDay: true,
      );

      expect(event.occursOn(DateTime(2026, 12, 9)), isFalse);
      expect(event.occursOn(DateTime(2026, 12, 10)), isTrue);
      expect(event.occursOn(DateTime(2026, 12, 12)), isTrue);
      expect(event.occursOn(DateTime(2026, 12, 13)), isFalse);
    });

    test('formats timed event range and ignores midnight next-day boundary', () {
      final event = CalendarEventModel(
        id: 'ev3',
        calendarId: 'primary',
        title: 'Late Study',
        start: DateTime(2026, 12, 19, 21, 0),
        end: DateTime(2026, 12, 20, 0, 0),
        isAllDay: false,
      );

      expect(event.timeLabel, '21:00 – 00:00');
      expect(event.occursOn(DateTime(2026, 12, 19)), isTrue);
      expect(event.occursOn(DateTime(2026, 12, 20)), isFalse);
    });

    test('identifies local calendar and local events as writable', () {
      final localCal = CalendarInfoModel.localCalendar();
      expect(localCal.isLocal, isTrue);
      expect(localCal.isWritable, isTrue);
      expect(localCal.id, CalendarInfoModel.localCalendarId);

      final localEvent = CalendarEventModel(
        id: 'local_12345',
        calendarId: localCal.id,
        title: 'Local Meeting',
        start: DateTime(2026, 12, 20, 10, 0),
        end: DateTime(2026, 12, 20, 11, 0),
        isAllDay: false,
      );
      expect(localEvent.isLocal, isTrue);
      expect(localEvent.isReadOnly, isFalse);

      final remoteEvent = localEvent.copyWith(
        id: 'gcal_999',
        calendarId: 'primary',
      );
      expect(remoteEvent.isLocal, isFalse);
    });
  });
}
