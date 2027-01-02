import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/calendar_event_model.dart';
import '../services/app_database.dart';
import '../services/backend_integrations_client.dart';
import '../services/connectivity_service.dart';
import '../services/google_auth_service.dart';
import '../services/google_calendar_service.dart';
import '../services/offline_sync_queue.dart';

class CalendarController extends ChangeNotifier {
  CalendarController({
    required GoogleAuthService authService,
    AppDatabase? database,
    BackendIntegrationsClient? integrationsClient,
  })  : _authService = authService,
        _calendarService = GoogleCalendarService(authService),
        _db = database ?? AppDatabase.instance,
        _integrationsClient = integrationsClient ?? BackendIntegrationsClient() {
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
  }

  static const String _hiddenCalendarsPrefKey = 'hidden_calendar_ids_v1';
  static const String calendarEventsBucket = '__calendar_events__';
  static const String _opCalUpsert = 'cal_event_upsert';
  static const String _opCalDelete = 'cal_event_delete';

  final GoogleAuthService _authService;
  final GoogleCalendarService _calendarService;
  final AppDatabase _db;
  final BackendIntegrationsClient _integrationsClient;

  String? _userId;
  List<CalendarInfoModel> _calendars = [];
  Set<String> _hiddenCalendarIds = {};
  List<CalendarEventModel> _events = [];
  late DateTime _focusedMonth;
  late DateTime _selectedDate;

  bool _isLoading = false;
  bool _isSyncing = false;
  bool _isInitializing = false;
  bool _hasLoadedOnce = false;
  bool _needsPermission = false;
  String? _errorMessage;
  DateTime? _lastSyncedAt;

  // Getters
  List<CalendarInfoModel> get calendars => List.unmodifiable(_calendars);
  List<CalendarInfoModel> get writableCalendars {
    final writable =
        _calendars.where((c) => c.isWritable).toList(growable: false);
    if (writable.isNotEmpty) return writable;
    return [CalendarInfoModel.localCalendar()];
  }
  bool get hasRemoteCalendars => _calendars.any((c) => !c.isLocal);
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

  bool get areAllCalendarsVisible =>
      _calendars.isNotEmpty &&
      _calendars.every((c) => !_hiddenCalendarIds.contains(c.id));

  bool get areNoCalendarsVisible =>
      _calendars.isNotEmpty &&
      _calendars.every((c) => _hiddenCalendarIds.contains(c.id));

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
  // Lifecycle & Permissions (Local-First)
  // ---------------------------------------------------------------------------

  Future<String?> _resolveUserId([String? explicit]) async {
    if (explicit != null && explicit.isNotEmpty) {
      _userId = explicit;
      return explicit;
    }
    if (_authService.currentUser?.id != null) {
      _userId = _authService.currentUser!.id;
      return _userId;
    }
    if (_userId != null && _userId!.isNotEmpty) {
      return _userId;
    }
    try {
      final session = await _db.getActiveSession();
      _userId = session?.userId;
      if (session != null) {
        _authService.setSessionHint(
          userId: session.userId,
          email: session.email,
        );
      }
    } catch (_) {
      // Ignore DB lookup error.
    }
    return _userId;
  }

  ({DateTime timeMin, DateTime timeMax}) _monthBounds(DateTime month) {
    // Include 7 days padding before & after month so grid edge dates stay complete.
    return (
      timeMin: DateTime(month.year, month.month, 1)
          .subtract(const Duration(days: 7)),
      timeMax: DateTime(month.year, month.month + 1, 1)
          .add(const Duration(days: 7)),
    );
  }

  Future<void> initializeIfNeeded({
    String? userId,
    bool syncRemote = true,
  }) async {
    if (_hasLoadedOnce || _isSyncing || _isInitializing) return;
    _isInitializing = true;
    try {
      final resolvedUserId = await _resolveUserId(userId);
      if (resolvedUserId == null && !_authService.isSignedIn) return;

      await _loadHiddenCalendars();

      // Hydrate cached calendars & current month events from SQLite immediately.
      if (resolvedUserId != null) {
        await _hydrateMonthFromDatabase(resolvedUserId, _focusedMonth);
      }

      if (syncRemote) {
        unawaited(refresh(silent: _calendars.isNotEmpty));
      }
    } finally {
      _isInitializing = false;
    }
  }

  Future<void> _hydrateMonthFromDatabase(String userId, DateTime month) async {
    try {
      final cachedCalendars = await _db.getCalendars(userId);
      final bounds = _monthBounds(month);
      final cachedEvents = await _db.getEventsInRange(
        userId,
        timeMin: bounds.timeMin,
        timeMax: bounds.timeMax,
      );
      if (cachedCalendars.isNotEmpty) {
        _calendars = cachedCalendars.map((c) {
          return c.copyWith(selected: !_hiddenCalendarIds.contains(c.id));
        }).toList();
        _hasLoadedOnce = true;
      }
      if (cachedEvents.isNotEmpty) {
        _events = cachedEvents;
      }
      _lastSyncedAt ??= await _db.getLastSyncTime('$userId:calendars');
      notifyListeners();
    } catch (_) {
      // Non-fatal cache read error.
    }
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
      final userId = await _resolveUserId();
      if (userId != null) {
        unawaited(_db.updateSessionCalendarAccess(userId, true));
      }
      if (_integrationsClient.isConfigured) {
        try {
          await _integrationsClient.setEnabled('google_calendar', true);
        } catch (e) {
          // Non-fatal: local Calendar access is already granted; backend
          // toggle can be retried from IntegrationsScreen when online.
          debugPrint('Could not enable google_calendar integration: $e');
        }
      }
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
    _userId = null;
    _calendars = [];
    _events = [];
    _hasLoadedOnce = false;
    _isInitializing = false;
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

  Future<void> setAllCalendarsVisible(bool visible) async {
    if (_calendars.isEmpty) return;
    var changed = false;
    if (visible) {
      for (final cal in _calendars) {
        if (_hiddenCalendarIds.remove(cal.id)) {
          changed = true;
        }
      }
    } else {
      for (final cal in _calendars) {
        if (_hiddenCalendarIds.add(cal.id)) {
          changed = true;
        }
      }
    }
    if (!changed) return;
    notifyListeners();
    await _saveHiddenCalendars();
  }

  // ---------------------------------------------------------------------------
  // Sync & CRUD
  // ---------------------------------------------------------------------------

  Future<void> refresh({bool silent = false}) async {
    final userId = await _resolveUserId();
    if (userId == null && !_authService.isSignedIn) return;
    if (ConnectivityService.instance.isOffline) {
      if (_isSyncing) {
        _isSyncing = false;
        notifyListeners();
      }
      return;
    }
    _isSyncing = true;
    if (!silent) {
      _errorMessage = null;
    }
    notifyListeners();

    try {
      if (userId != null && _calendarService.usesBackend) {
        await _replayPendingCalendarMutations(userId);
      }
      final fetchedCalendars = await _calendarService.fetchCalendars();
      final existingLocal = _calendars.where((c) => c.isLocal).toList();
      final mergedCalendars = <CalendarInfoModel>[
        ...fetchedCalendars,
        for (final local in existingLocal)
          if (!fetchedCalendars.any((c) => c.id == local.id)) local,
      ];
      _calendars = mergedCalendars.map((c) {
        return c.copyWith(selected: !_hiddenCalendarIds.contains(c.id));
      }).toList();
      _needsPermission = false;
      _hasLoadedOnce = true;

      final now = DateTime.now();
      if (userId != null) {
        unawaited(_db.replaceCalendars(userId, _calendars, syncedAt: now));
        unawaited(_db.updateSessionCalendarAccess(userId, true));
      }

      await _fetchEventsForMonthInternal(_focusedMonth, userId: userId);
      _lastSyncedAt = now;
    } catch (e) {
      if (!silent || _calendars.isEmpty) {
        _handleApiError(e, fallbackPrefix: 'Could not sync Google Calendar');
      }
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> fetchMonthEvents(DateTime month) async {
    final userId = await _resolveUserId();
    if (userId == null && !_authService.isSignedIn) return;
    if (_calendars.isEmpty) {
      await refresh();
      return;
    }

    // Load cached month events immediately so switching months is snappy.
    if (userId != null) {
      try {
        final bounds = _monthBounds(month);
        final cached = await _db.getEventsInRange(
          userId,
          timeMin: bounds.timeMin,
          timeMax: bounds.timeMax,
        );
        _events = cached;
        notifyListeners();
      } catch (_) {
        // Non-fatal cache read failure.
      }
    }

    if (!hasRemoteCalendars) {
      return;
    }

    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _fetchEventsForMonthInternal(month, userId: userId);
      _lastSyncedAt = DateTime.now();
      _needsPermission = false;
    } catch (e) {
      _handleApiError(e, fallbackPrefix: 'Failed to load events');
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _fetchEventsForMonthInternal(
    DateTime month, {
    String? userId,
  }) async {
    final bounds = _monthBounds(month);
    final calendarsToFetch = _calendarService.usesBackend
        ? _calendars
        : _calendars.where((cal) => !cal.isLocal).toList(growable: false);

    final results = await Future.wait(
      calendarsToFetch.map((cal) async {
        try {
          return await _calendarService.fetchEvents(
            calendar: cal,
            timeMin: bounds.timeMin,
            timeMax: bounds.timeMax,
          );
        } catch (e) {
          // If it's a scope/auth error, bubble it up so the permission banner shows.
          if (_isPermissionError(e)) rethrow;
          return const <CalendarEventModel>[];
        }
      }),
    );

    final fetchedMerged = results.expand((list) => list).toList();
    final fetchedIds = fetchedMerged.map((e) => e.id).toSet();
    final localOnly = _events
        .where((e) => e.isLocal && !fetchedIds.contains(e.id))
        .toList();
    _events = [...fetchedMerged, ...localOnly];

    if (userId != null) {
      unawaited(
        _db.replaceEventsInRange(
          userId,
          timeMin: bounds.timeMin,
          timeMax: bounds.timeMax,
          events: fetchedMerged,
        ),
      );
    }
  }

  CalendarInfoModel _ensureLocalCalendarInMemory() {
    final existing = _findCalendar(CalendarInfoModel.localCalendarId);
    if (existing != null) return existing;
    final local = CalendarInfoModel.localCalendar().copyWith(
      selected: !_hiddenCalendarIds.contains(CalendarInfoModel.localCalendarId),
    );
    _calendars = [..._calendars, local];
    return local;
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
    if (title.trim().isEmpty) return false;

    if (calendarId == CalendarInfoModel.localCalendarId) {
      final localCal = _ensureLocalCalendarInMemory();
      final created = CalendarEventModel(
        id: 'local_${DateTime.now().microsecondsSinceEpoch}',
        calendarId: localCal.id,
        title: title.trim(),
        start: start,
        end: end,
        isAllDay: isAllDay,
        description: description.trim(),
        location: location.trim(),
        calendarSummary: localCal.summary,
        colorHex: localCal.backgroundColorHex,
        isReadOnly: false,
      );
      _events = [..._events, created];
      _hasLoadedOnce = true;
      notifyListeners();

      final userId = await _resolveUserId();
      if (userId != null) {
        try {
          await _db.upsertCalendar(userId, localCal);
          await _db.upsertCalendarEvent(userId, created);
        } catch (e) {
          debugPrint('Could not persist local calendar event: $e');
        }
      }

      if (_calendarService.usesBackend) {
        try {
          await _calendarService.ensureBackendCalendar(localCal);
          final saved = await _calendarService.createEvent(
            calendar: localCal,
            id: created.id,
            title: created.title,
            start: created.start,
            end: created.end,
            isAllDay: created.isAllDay,
            description: created.description,
            location: created.location,
          );
          _events = [
            for (final e in _events) e.id == created.id ? saved : e,
          ];
          _lastSyncedAt = DateTime.now();
          if (userId != null) {
            unawaited(_db.upsertCalendarEvent(userId, saved));
          }
          notifyListeners();
        } catch (e) {
          debugPrint('Could not sync local calendar event to backend: $e');
          if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
            await _enqueueCalendarUpsert(userId, created);
          }
        }
      }
      return true;
    }

    final cal = _findCalendar(calendarId);
    if (cal == null) return false;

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
      final userId = await _resolveUserId();
      if (userId != null) {
        unawaited(_db.upsertCalendarEvent(userId, created));
      }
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
    if (updatedEvent.isLocal) {
      _events = [
        for (final e in _events) e.id == updatedEvent.id ? updatedEvent : e,
      ];
      notifyListeners();
      final userId = await _resolveUserId();
      final localCal = _ensureLocalCalendarInMemory();
      if (userId != null) {
        try {
          await _db.upsertCalendar(userId, localCal);
          await _db.upsertCalendarEvent(userId, updatedEvent);
        } catch (e) {
          debugPrint('Could not update local calendar event: $e');
        }
      }

      if (_calendarService.usesBackend) {
        try {
          await _calendarService.ensureBackendCalendar(localCal);
          final saved = await _calendarService.updateEvent(
            calendar: localCal,
            event: updatedEvent,
          );
          _events = [
            for (final e in _events) e.id == saved.id ? saved : e,
          ];
          _lastSyncedAt = DateTime.now();
          if (userId != null) {
            unawaited(_db.upsertCalendarEvent(userId, saved));
          }
          notifyListeners();
        } catch (e) {
          // If the event was originally created offline, create it now with the same ID.
          if (e.toString().toLowerCase().contains('not found')) {
            try {
              final saved = await _calendarService.createEvent(
                calendar: localCal,
                id: updatedEvent.id,
                title: updatedEvent.title,
                start: updatedEvent.start,
                end: updatedEvent.end,
                isAllDay: updatedEvent.isAllDay,
                description: updatedEvent.description,
                location: updatedEvent.location,
              );
              _events = [
                for (final e in _events) e.id == saved.id ? saved : e,
              ];
              _lastSyncedAt = DateTime.now();
              if (userId != null) {
                unawaited(_db.upsertCalendarEvent(userId, saved));
              }
              notifyListeners();
            } catch (createErr) {
              debugPrint(
                'Could not backfill local calendar event to backend: $createErr',
              );
              if (userId != null &&
                  OfflineSyncQueue.isRetryableNetworkError(createErr)) {
                await _enqueueCalendarUpsert(userId, updatedEvent);
              }
            }
          } else {
            debugPrint('Could not sync updated local event to backend: $e');
            if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
              await _enqueueCalendarUpsert(userId, updatedEvent);
            }
          }
        }
      }
      return true;
    }

    final cal = _findCalendar(updatedEvent.calendarId);
    if (cal == null) return false;

    final previous = _events;
    _events = [
      for (final e in _events) e.id == updatedEvent.id ? updatedEvent : e,
    ];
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
      final userId = await _resolveUserId();
      if (userId != null) {
        unawaited(_db.upsertCalendarEvent(userId, saved));
      }
      return true;
    } catch (e) {
      _events = previous;
      _handleApiError(e, fallbackPrefix: 'Failed to update event');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<bool> deleteEvent(CalendarEventModel event) async {
    if (event.isLocal) {
      _events = _events.where((e) => e.id != event.id).toList();
      notifyListeners();
      final userId = await _resolveUserId();
      if (userId != null) {
        try {
          await _db.deleteCalendarEvent(
            userId,
            calendarId: event.calendarId,
            eventId: event.id,
          );
        } catch (e) {
          debugPrint('Could not delete local calendar event: $e');
        }
      }

      if (_calendarService.usesBackend) {
        try {
          await _calendarService.deleteEvent(
            calendarId: event.calendarId,
            eventId: event.id,
          );
          _lastSyncedAt = DateTime.now();
        } catch (e) {
          debugPrint('Could not delete local calendar event from backend: $e');
          if (userId != null && OfflineSyncQueue.isRetryableNetworkError(e)) {
            await _enqueueCalendarDelete(userId, event.calendarId, event.id);
          }
        }
      }
      return true;
    }

    final previous = _events;
    _events = _events.where((e) => e.id != event.id).toList();
    _isSyncing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _calendarService.deleteEvent(
        calendarId: event.calendarId,
        eventId: event.id,
      );
      final userId = await _resolveUserId();
      if (userId != null) {
        unawaited(
          _db.deleteCalendarEvent(
            userId,
            calendarId: event.calendarId,
            eventId: event.id,
          ),
        );
      }
      _lastSyncedAt = DateTime.now();
      return true;
    } catch (e) {
      _events = previous;
      _handleApiError(e, fallbackPrefix: 'Failed to delete event');
      return false;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> _enqueueCalendarUpsert(
    String userId,
    CalendarEventModel event,
  ) async {
    try {
      await _db.clearPendingMutationsForEntity(userId, event.id);
      await _db.enqueuePendingMutation(
        userId: userId,
        operation: _opCalUpsert,
        entityId: event.id,
        taskListId: calendarEventsBucket,
        payload: <String, Object?>{
          'id': event.id,
          'calendarId': event.calendarId,
          'title': event.title,
          'description': event.description,
          'location': event.location,
          'start': event.start.toUtc().toIso8601String(),
          'end': event.end.toUtc().toIso8601String(),
          'isAllDay': event.isAllDay,
        },
      );
    } catch (e) {
      debugPrint('Could not enqueue calendar upsert mutation: $e');
    }
  }

  Future<void> _enqueueCalendarDelete(
    String userId,
    String calendarId,
    String eventId,
  ) async {
    try {
      await _db.clearPendingMutationsForEntity(userId, eventId);
      await _db.enqueuePendingMutation(
        userId: userId,
        operation: _opCalDelete,
        entityId: eventId,
        taskListId: calendarEventsBucket,
        payload: <String, Object?>{
          'calendarId': calendarId,
          'eventId': eventId,
        },
      );
    } catch (e) {
      debugPrint('Could not enqueue calendar delete mutation: $e');
    }
  }

  Future<void> _replayPendingCalendarMutations(String userId) async {
    final allQueued = await _db.getPendingMutations(userId);
    final queued = allQueued
        .where((m) => m.taskListId == calendarEventsBucket)
        .toList(growable: false);
    if (queued.isEmpty) return;

    final now = DateTime.now();
    const maxRetries = 5;
    final localCal = _ensureLocalCalendarInMemory();

    for (final m in queued) {
      if (m.nextRetryAt != null && m.nextRetryAt!.isAfter(now)) {
        continue;
      }
      try {
        final payload = m.decodePayload();
        switch (m.operation) {
          case _opCalUpsert:
            final calId =
                (payload['calendarId'] as String?) ?? localCal.id;
            final cal = _findCalendar(calId) ?? localCal;
            if (cal.isLocal) {
              await _calendarService.ensureBackendCalendar(cal);
            }
            final start = DateTime.tryParse(payload['start'] as String? ?? '')
                    ?.toLocal() ??
                DateTime.now();
            final end = DateTime.tryParse(payload['end'] as String? ?? '')
                    ?.toLocal() ??
                start.add(const Duration(hours: 1));
            final evt = CalendarEventModel(
              id: m.entityId,
              calendarId: cal.id,
              title: payload['title'] as String? ?? '',
              description: payload['description'] as String? ?? '',
              location: payload['location'] as String? ?? '',
              start: start,
              end: end,
              isAllDay: payload['isAllDay'] as bool? ?? false,
              colorHex: cal.backgroundColorHex,
            );
            try {
              final saved = await _calendarService.updateEvent(
                calendar: cal,
                event: evt,
              );
              await _db.upsertCalendarEvent(userId, saved);
            } catch (e) {
              if (e.toString().toLowerCase().contains('not found')) {
                final saved = await _calendarService.createEvent(
                  calendar: cal,
                  id: evt.id,
                  title: evt.title,
                  start: evt.start,
                  end: evt.end,
                  isAllDay: evt.isAllDay,
                  description: evt.description,
                  location: evt.location,
                );
                await _db.upsertCalendarEvent(userId, saved);
              } else {
                rethrow;
              }
            }
          case _opCalDelete:
            final calId =
                (payload['calendarId'] as String?) ?? localCal.id;
            try {
              await _calendarService.deleteEvent(
                calendarId: calId,
                eventId: m.entityId,
              );
            } catch (e) {
              if (!e.toString().toLowerCase().contains('not found')) rethrow;
            }
          default:
            continue;
        }
        await _db.deletePendingMutation(m.id);
      } catch (e) {
        if (OfflineSyncQueue.isRetryableNetworkError(e)) {
          await _db.markPendingMutationFailed(
            m.id,
            e.toString(),
            nextRetryAt:
                DateTime.now().add(OfflineSyncQueue.backoffDelay(m.retryCount)),
          );
          break;
        }
        final shouldDeadLetter = OfflineSyncQueue.isPermanentError(e) ||
            m.retryCount + 1 >= maxRetries;
        await _db.markPendingMutationFailed(
          m.id,
          e.toString(),
          nextRetryAt: shouldDeadLetter
              ? null
              : DateTime.now().add(OfflineSyncQueue.backoffDelay(m.retryCount)),
          deadLetter: shouldDeadLetter,
        );
      }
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
