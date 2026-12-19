import 'package:googleapis/calendar/v3.dart' as gcal;
import '../models/calendar_event_model.dart';
import 'google_auth_service.dart';

class GoogleCalendarService {
  GoogleCalendarService(this._authService);

  final GoogleAuthService _authService;

  Future<T> _withApi<T>(Future<T> Function(gcal.CalendarApi api) action) async {
    final client = _authService.createAuthClient(
      scopes: const [GoogleAuthService.calendarScope],
    );
    try {
      final api = gcal.CalendarApi(client);
      return await action(api);
    } finally {
      client.close();
    }
  }

  /// Fetches the user's visible calendars from Google Calendar.
  Future<List<CalendarInfoModel>> fetchCalendars() async {
    return _withApi((api) async {
      final response = await api.calendarList.list(
        minAccessRole: 'reader',
        showHidden: false,
      );
      final items = response.items ?? const <gcal.CalendarListEntry>[];
      final calendars = items
          .where((entry) => (entry.id ?? '').isNotEmpty)
          .map(CalendarInfoModel.fromGoogle)
          .toList();

      calendars.sort((a, b) {
        if (a.primary != b.primary) return a.primary ? -1 : 1;
        return a.summary.toLowerCase().compareTo(b.summary.toLowerCase());
      });
      return calendars;
    });
  }

  /// Fetches expanded single events for [calendar] in the given UTC window.
  Future<List<CalendarEventModel>> fetchEvents({
    required CalendarInfoModel calendar,
    required DateTime timeMin,
    required DateTime timeMax,
  }) async {
    return _withApi((api) async {
      final response = await api.events.list(
        calendar.id,
        timeMin: timeMin.toUtc(),
        timeMax: timeMax.toUtc(),
        singleEvents: true,
        orderBy: 'startTime',
        maxResults: 250,
      );
      final items = response.items ?? const <gcal.Event>[];
      return items
          .where((e) => e.status != 'cancelled' && (e.id ?? '').isNotEmpty)
          .map(
            (e) => CalendarEventModel.fromGoogle(
              e,
              calendarId: calendar.id,
              calendarSummary: calendar.summary,
              calendarColorHex: calendar.backgroundColorHex,
              isReadOnly: !calendar.isWritable,
            ),
          )
          .toList();
    });
  }

  Future<CalendarEventModel> createEvent({
    required CalendarInfoModel calendar,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool isAllDay,
    String description = '',
    String location = '',
  }) async {
    final draft = CalendarEventModel(
      id: '',
      calendarId: calendar.id,
      title: title,
      start: start,
      end: end,
      isAllDay: isAllDay,
      description: description,
      location: location,
    );

    return _withApi((api) async {
      final created = await api.events.insert(
        draft.toGoogleEvent(),
        calendar.id,
      );
      return CalendarEventModel.fromGoogle(
        created,
        calendarId: calendar.id,
        calendarSummary: calendar.summary,
        calendarColorHex: calendar.backgroundColorHex,
        isReadOnly: !calendar.isWritable,
      );
    });
  }

  Future<CalendarEventModel> updateEvent({
    required CalendarInfoModel calendar,
    required CalendarEventModel event,
  }) async {
    return _withApi((api) async {
      final updated = await api.events.update(
        event.toGoogleEvent(),
        calendar.id,
        event.id,
      );
      return CalendarEventModel.fromGoogle(
        updated,
        calendarId: calendar.id,
        calendarSummary: calendar.summary,
        calendarColorHex: calendar.backgroundColorHex,
        isReadOnly: !calendar.isWritable,
      );
    });
  }

  Future<void> deleteEvent({
    required String calendarId,
    required String eventId,
  }) async {
    await _withApi((api) async {
      await api.events.delete(calendarId, eventId);
    });
  }
}
