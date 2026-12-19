import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calendar_event_model.dart';
import '../services/google_auth_service.dart';
import '../services/google_calendar_service.dart';

class CalendarController extends ChangeNotifier {
  CalendarController({required GoogleAuthService authService})
      : _authService = authService,
        _calendarService = GoogleCalendarService(authService) {
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  static const String _hiddenCalendarsPrefKey = 'hidden_calendar_ids_v1';

  final GoogleAuthService _authService;
  final GoogleCalendarService _calendarService;

  List<CalendarInfoModel> _calendars = [];
  Set<String> _hiddenCalendarIds = {};
  List<CalendarEventModel> _events = [];
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  bool _isLoading = false;
  bool _isSyncing = false;
  bool _hasLoadedOnce = false;
  bool _needsPermission = false;
  String? _errorMessage;
  DateTime? _lastSyncedAt;

  // Getters
  List<CalendarInfoModel> get calendars => List.unmodifiable(_calendars);
  List<CalendarInfoModel> get writableCalendars =>
      _calendars.where((c) => c.isWritable).toList(growable: false);
  List<CalendarEventModel> get events => List.unmodifiable(_events);
  DateTime get focusedMonth => _focusedMonth;
  DateTime get selectedDate => _selectedDate;
  bool get isLoading => _isLoading;
  bool get isSyncing => _isSyncing;
  bool get hasLoadedOnce => _hasLoadedOnce;
  bool get needsPermission => _needsPermission;
  String? get errorMessage => _errorMessage;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  Set<String> get visibleCalendarIds => _calendars
      .where((c) => !_hiddenCalendarIds.contains(c.id))
      .map((c) => c.id)
      .toSet();

  bool isCalendarVisible(String calendarId) =>
      !_hiddenCalendarIds.contains(calendarId);

  List<CalendarEventModel> eventsForDay(DateTime day) {
    final visible = visibleCalendarIds;
    final list = _events
        .where((e) => visible.contains(e.calendarId) && e.occursOn(day))
        .toList();
    list.sort((a, b) {
      if (a.isAllDay != b.isAllDay) return a.isAllDay ? -1 : 1;
      final startCompare = a.start.compareTo(b.start);
      if (startCompare != 0) return startCompare;
      return a.title.toLowerCase().compareTo(b.title.toLowerCase());
    });
    return list;
  }

  /// Returns up to [limit] distinct accent colors for dots on a calendar day.
  List<CalendarEventModel> previewEventsForDay(DateTime day, {int limit = 3}) {
    final matches = eventsForDay(day);
    if (matches.length <= limit) return matches;
    return matches.sublist(0, limit);
  }

  // ---------------------------------------------------------------------------
  // Lifecycle & Permissions
  // ---------------------------------------------------------------------------

  Future<void> initializeIfNeeded() async {
    if (_hasLoadedOnce || _isSyncing || !_authService.isSignedIn) return;
    await _loadHiddenCalendars();
    await refresh();
  }

  Future<void> _loadHiddenCalendars() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_hiddenCalendarsPrefKey);
      if (saved != null) {
        _hiddenCalendarIds = saved.toSet();
      }
    } catch (_) {
      // Non-fatal preference load failure.
    }
  }

  Future<void> _saveHiddenCalendars() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _hiddenCalendarsPrefKey,
        _hiddenCalendarIds.toList(),
      );
    } catch (_) {
      // Non-fatal preference save failure.
    }
  }

  Future<bool> grantCalendarAccess() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final granted = await _authService.requestCalendarScope();
      if (!granted) {
        _needsPermission = true;
        _errorMessage = 'Calendar permission was not granted.';
        return false;
      }
      _needsPermission = false;
      await refresh();
      return !_needsPermission && _errorMessage == null;
    } catch (e) {
      _errorMessage = 'Could not request Calendar access: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clear() {
    _calendars = [];
    _events = [];
    _hasLoadedOnce = false;
    _needsPermission = false;
    _errorMessage = null;
    _lastSyncedAt = null;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Navigation & Filters
  // ---------------------------------------------------------------------------

  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    final monthChanged = normalized.year != _focusedMonth.year ||
        normalized.month != _focusedMonth.month;
    _selectedDate = normalized;
    if (monthChanged) {
      _focusedMonth = DateTime(normalized.year, normalized.month);
      notifyListeners();
      fetchMonthEvents(_focusedMonth);
    } else {
      notifyListeners();
    }
  }

  Future<void> changeMonth(int monthDelta) async {
    final nextMonth = DateTime(
      _focusedMonth.year,
      _focusedMonth.month + monthDelta,
    );
    _focusedMonth = nextMonth;
    notifyListeners();
    await fetchMonthEvents(nextMonth);
  }

  Future<void> jumpToToday() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final monthChanged = today.year != _focusedMonth.year ||
        today.month != _focusedMonth.month;
    _selectedDate = today;
    _focusedMonth = DateTime(today.year, today.month);
    notifyListeners();
    if (monthChanged || !_hasLoadedOnce) {
      await fetchMonthEvents(_focusedMonth);
    }
  }

  Future<void> toggleCalendarVisibility(String calendarId) async {
    if (_hiddenCalendarIds.contains(calendarId)) {
      _hiddenCalendarIds.remove(calendarId);
    } else {
      _hiddenCalendarIds.add(calendarId);
    }
    notifyListeners();
    await _saveHiddenCalendars();
  }

  // ---------------------------------------------------------------------------
  // Sync & CRUD
  // ---------------------------------------------------------------------------

  Future<void> refresh() async {
    if (!_authService.isSignedIn) return;
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetchedCalendars = await _calendarService.fetchCalendars();
      _calendars = fetchedCalendars.map((c) {
        return c.copyWith(selected: !_hiddenCalendarIds.contains(c.id));
      }).toList();
      _needsPermission = false;
      _hasLoadedOnce = true;

      await _fetchEventsForMonthInternal(_focusedMonth);
      _lastSyncedAt = DateTime.now();
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Could not sync Google Calendar');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> fetchMonthEvents(DateTime month) async {
    if (!_authService.isSignedIn) return;
    if (_calendars.isEmpty) {
      await refresh();
      return;
    }

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _fetchEventsForMonthInternal(month);
      _lastSyncedAt = DateTime.now();
      _needsPermission = false;
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Failed to load events');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _fetchEventsForMonthInternal(DateTime month) async {
    // Include 7 days padding before & after month so grid edge dates stay complete.
    final timeMin = DateTime(month.year, month.month, 1)
        .subtract(const Duration(days: 7));
    final timeMax = DateTime(month.year, month.month + 1, 1)
        .add(const Duration(days: 7));

    final results = await Future.wait(
      _calendars.map((cal) async {
        try {
          return await _calendarService.fetchEvents(
            calendar: cal,
            timeMin: timeMin,
            timeMax: timeMax,
          );
        } catch (e) {
          // If it's a scope/auth error, bubble it up so the permission banner shows.
          if (_isPermissionError(e)) rethrow;
          return const <CalendarEventModel>[];
        }
      }),
    );

    _events = results.expand((list) => list).toList();
  }

  Future<bool> createEvent({
    required String calendarId,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool isAllDay,
    String description = '',
    String location = '',
  }) async {
    final cal = _findCalendar(calendarId);
    if (cal == null || title.trim().isEmpty) return false;

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final created = await _calendarService.createEvent(
        calendar: cal,
        title: title,
        start: start,
        end: end,
        isAllDay: isAllDay,
        description: description,
        location: location,
      );
      _events = [..._events, created];
      _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Failed to create event');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> updateEvent(CalendarEventModel updatedEvent) async {
    final cal = _findCalendar(updatedEvent.calendarId);
    if (cal == null) return false;

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final saved = await _calendarService.updateEvent(
        calendar: cal,
        event: updatedEvent,
      );
      _events = [
        for (final e in _events) e.id == saved.id ? saved : e,
      ];
      _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Failed to update event');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> deleteEvent(CalendarEventModel event) async {
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _calendarService.deleteEvent(
        calendarId: event.calendarId,
        eventId: event.id,
      );
      _events = _events.where((e) => e.id != event.id).toList();
      _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Failed to delete event');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  CalendarInfoModel? _findCalendar(String id) {
    for (final c in _calendars) {
      if (c.id == id) return c;
    }
    return null;
  }

  bool _isPermissionError(Object error) {
    final msg = error.toString().toLowerCase();
    return msg.contains('insufficient') ||
        msg.contains('accessnotconfigured') ||
        msg.contains('403') ||
        msg.contains('scope') ||
        msg.contains('permission');
  }

  void _handleApiError(Object error, {required String fallbackPrefix}) {
    if (_isPermissionError(error)) {
      _needsPermission = true;
      _errorMessage =
          'Google Calendar access is required. Tap Connect to grant permission.';
    } else {
      _errorMessage = '$fallbackPrefix: $error';
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
