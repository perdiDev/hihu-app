import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/calendar_event_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import 'google_auth_service.dart';
import 'secure_token_store.dart';

/// HTTP error thrown by [BackendWorkspaceClient] carrying the numeric status
/// code so the offline outbox can distinguish retryable errors (408/429/5xx)
/// from permanent client errors (400/401/403/404/409/422).
class BackendHttpException implements Exception {
  const BackendHttpException({
    required this.statusCode,
    required this.message,
    this.code,
  });

  final int statusCode;
  final String message;
  final String? code;

  bool get isRetryable =>
      statusCode == 408 || statusCode == 429 || statusCode >= 500;

  bool get isPermanent => statusCode >= 400 && !isRetryable;

  @override
  String toString() => 'HTTP $statusCode: $message';
}

/// Incremental delta response from `GET /v1/tasks` when querying with
/// `includeDeleted=true` and optional `updatedSince`.
class WorkspaceTasksDelta {
  const WorkspaceTasksDelta({
    required this.tasks,
    required this.deletedIds,
  });

  final List<TaskItemModel> tasks;
  final Set<String> deletedIds;
}

/// Wraps an [http.Client] with a strict per-request timeout so flaky mobile
/// networks never stall sync locks indefinitely.
class TimeoutHttpClient extends http.BaseClient {
  TimeoutHttpClient(
    this._inner, {
    this.timeout = const Duration(seconds: 20),
    this.ownsInner = false,
  });

  final http.Client _inner;
  final Duration timeout;
  final bool ownsInner;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _inner.send(request).timeout(timeout);
  }

  @override
  void close() {
    if (ownsInner) {
      _inner.close();
    }
    super.close();
  }
}

/// REST client for Hihuu-first native workspace endpoints (`/v1/tasks`,
/// `/v1/calendar`). `hihuu-backend` is the Source of Truth and handles
/// realtime WebSocket fan-out and optional 2-way Google sync transparently.
class BackendWorkspaceClient {
  BackendWorkspaceClient({
    String? baseUrl,
    SecureTokenStore? tokenStore,
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 20),
  })  : _baseUrl = (baseUrl ?? GoogleAuthService.apiBaseUrl).trim(),
        _tokenStore = tokenStore ?? FlutterSecureTokenStore(),
        _http = TimeoutHttpClient(
          httpClient ?? http.Client(),
          timeout: timeout,
          ownsInner: httpClient == null,
        );

  final String _baseUrl;
  final SecureTokenStore _tokenStore;
  final http.Client _http;

  bool get isConfigured => _baseUrl.isNotEmpty;

  void close() => _http.close();

  Uri _uri(String path, [Map<String, String>? query]) {
    final normalized = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    final uri = Uri.parse('$normalized$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Future<Map<String, String>> _headers({
    bool jsonBody = false,
    String? idempotencyKey,
  }) async {
    final token = await _tokenStore.readSessionToken();
    if (token == null || token.isEmpty) {
      throw StateError('Belum login ke Hihuu backend.');
    }
    return {
      'Authorization': 'Bearer $token',
      if (jsonBody) 'Content-Type': 'application/json',
      if (idempotencyKey != null && idempotencyKey.isNotEmpty)
        'X-Idempotency-Key': idempotencyKey,
    };
  }

  // ---------------------------------------------------------------------------
  // Task Lists
  // ---------------------------------------------------------------------------

  Future<List<TaskListModel>> fetchTaskLists() async {
    final res = await _http.get(
      _uri('/v1/tasks/lists'),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat daftar task.');
    final raw = body['lists'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(_parseTaskList).toList();
  }

  Future<TaskListModel> createTaskList(
    String title, {
    String? id,
    String? icon,
    String? idempotencyKey,
  }) async {
    final res = await _http.post(
      _uri('/v1/tasks/lists'),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode({
        if (id != null && id.isNotEmpty) 'id': id,
        'title': title,
        if (icon != null && icon.isNotEmpty) 'icon': icon,
      }),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat daftar task.');
    return _parseTaskList(_asMap(body['list']));
  }

  Future<TaskListModel> renameTaskList(
    String listId,
    String newTitle, {
    String? icon,
    String? idempotencyKey,
  }) async {
    final res = await _http.patch(
      _uri('/v1/tasks/lists/${Uri.encodeComponent(listId)}'),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode({
        'title': newTitle,
        if (icon != null) 'icon': icon,
      }),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal mengubah nama daftar task.');
    return _parseTaskList(_asMap(body['list']));
  }

  Future<TaskListModel> setTaskListArchived(
    String listId,
    bool isArchived, {
    String? idempotencyKey,
  }) async {
    final res = await _http.patch(
      _uri('/v1/tasks/lists/${Uri.encodeComponent(listId)}'),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode({'isArchived': isArchived}),
    );
    final body = _decodeJson(res);
    _throwIfError(
      res,
      body,
      isArchived
          ? 'Gagal mengarsipkan daftar task.'
          : 'Gagal memulihkan daftar task.',
    );
    return _parseTaskList(_asMap(body['list']));
  }

  Future<void> deleteTaskList(
    String listId, {
    String? idempotencyKey,
  }) async {
    final res = await _http.delete(
      _uri('/v1/tasks/lists/${Uri.encodeComponent(listId)}'),
      headers: await _headers(idempotencyKey: idempotencyKey),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus daftar task.');
  }

  // ---------------------------------------------------------------------------
  // Tasks
  // ---------------------------------------------------------------------------

  Future<List<TaskItemModel>> fetchTasks(
    String taskListId, {
    bool showCompleted = true,
  }) async {
    final res = await _http.get(
      _uri('/v1/tasks', {
        'listId': taskListId,
        'includeCompleted': showCompleted ? 'true' : 'false',
      }),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat task.');
    final raw = body['tasks'];
    if (raw is! List) return const [];
    return raw.whereType<Map>().map(_parseTask).toList();
  }

  /// Fetches tasks (optionally across all lists) using an incremental
  /// `updatedSince` epoch-seconds cursor and separates soft-deleted tombstones
  /// into [WorkspaceTasksDelta.deletedIds].
  Future<WorkspaceTasksDelta> fetchTasksDelta({
    String? taskListId,
    bool includeCompleted = true,
    bool includeDeleted = true,
    int? updatedSince,
  }) async {
    final query = <String, String>{
      'includeCompleted': includeCompleted ? 'true' : 'false',
      if (taskListId != null && taskListId.isNotEmpty) 'listId': taskListId,
      if (includeDeleted) 'includeDeleted': 'true',
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
    };
    final res = await _http.get(
      _uri('/v1/tasks', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat pembaruan task.');
    final raw = body['tasks'];
    if (raw is! List) {
      return const WorkspaceTasksDelta(tasks: [], deletedIds: {});
    }
    final tasks = <TaskItemModel>[];
    final deletedIds = <String>{};
    for (final entry in raw.whereType<Map>()) {
      final id = entry['id'] as String?;
      final deletedAt = entry['deletedAt'];
      if (deletedAt != null) {
        if (id != null && id.isNotEmpty) {
          deletedIds.add(id);
        }
        continue;
      }
      tasks.add(_parseTask(entry));
    }
    return WorkspaceTasksDelta(tasks: tasks, deletedIds: deletedIds);
  }

  Future<TaskItemModel> createTask({
    String? id,
    required String taskListId,
    required String title,
    String notes = '',
    TaskPriority priority = TaskPriority.none,
    TaskStatus status = TaskStatus.todo,
    DateTime? due,
    String? dueTime,
    TaskRecurrence? recurrence,
    bool isStarred = false,
    int remindBeforeMinutes = 60,
    String? parentId,
    String? idempotencyKey,
  }) async {
    final payload = <String, Object?>{
      if (id != null && id.isNotEmpty) 'id': id,
      'title': title.trim(),
      'notes': notes,
      'priority': priority.name,
      'status': status.name,
      'isCompleted': status == TaskStatus.done,
      'dueDate': due != null ? _formatDateOnly(due) : null,
      'dueTime': due != null ? dueTime : null,
      'recurrenceJson': recurrence != null ? jsonEncode(recurrence.toJson()) : null,
      'isStarred': isStarred,
      'remindBeforeMinutes': remindBeforeMinutes,
      'parentId': parentId,
    };
    final res = await _http.post(
      _uri('/v1/tasks/${Uri.encodeComponent(taskListId)}'),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat task.');
    return _parseTask(_asMap(body['task']));
  }

  Future<TaskItemModel> updateTask(
    TaskItemModel task, {
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) async {
    final payload = <String, Object?>{
      'title': task.title.trim(),
      'notes': task.notes,
      'priority': task.priority.name,
      'status': task.status.name,
      'isCompleted': task.isCompleted,
      'dueDate': task.due != null ? _formatDateOnly(task.due!) : null,
      'dueTime': task.due != null ? task.dueTime : null,
      'recurrenceJson': task.recurrence != null
          ? jsonEncode(task.recurrence!.toJson())
          : null,
      'isStarred': task.isStarred,
      'remindBeforeMinutes': task.remindBeforeMinutes,
      'parentId': task.parent,
      'position': task.position,
      if (clientUpdatedAt != null && clientUpdatedAt > 0)
        'clientUpdatedAt': clientUpdatedAt,
      if (fieldUpdatedAt != null && fieldUpdatedAt.isNotEmpty)
        'fieldUpdatedAt': fieldUpdatedAt,
    };
    final res = await _http.patch(
      _uri(
        '/v1/tasks/${Uri.encodeComponent(task.taskListId)}/${Uri.encodeComponent(task.id)}',
      ),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui task.');
    return _parseTask(_asMap(body['task'])).copyWith(subtasks: task.subtasks);
  }

  /// Sends a sparse PATCH containing only the modified task fields along with
  /// per-field LWW timestamps so concurrent offline edits merge cleanly.
  Future<TaskItemModel> patchTaskFields({
    required String taskListId,
    required String taskId,
    required Map<String, Object?> fields,
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) async {
    final payload = <String, Object?>{
      ...fields,
      if (clientUpdatedAt != null && clientUpdatedAt > 0)
        'clientUpdatedAt': clientUpdatedAt,
      if (fieldUpdatedAt != null && fieldUpdatedAt.isNotEmpty)
        'fieldUpdatedAt': fieldUpdatedAt,
    };
    final res = await _http.patch(
      _uri(
        '/v1/tasks/${Uri.encodeComponent(taskListId)}/${Uri.encodeComponent(taskId)}',
      ),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui task.');
    return _parseTask(_asMap(body['task']));
  }

  Future<TaskItemModel> toggleTaskCompletion({
    required String taskListId,
    required String taskId,
    required bool completed,
    String? idempotencyKey,
    int? clientUpdatedAt,
    Map<String, int>? fieldUpdatedAt,
  }) async {
    final payload = <String, Object?>{
      'isCompleted': completed,
      'status': completed ? 'done' : 'todo',
      if (clientUpdatedAt != null && clientUpdatedAt > 0)
        'clientUpdatedAt': clientUpdatedAt,
      if (fieldUpdatedAt != null && fieldUpdatedAt.isNotEmpty)
        'fieldUpdatedAt': fieldUpdatedAt,
    };
    final res = await _http.patch(
      _uri(
        '/v1/tasks/${Uri.encodeComponent(taskListId)}/${Uri.encodeComponent(taskId)}',
      ),
      headers: await _headers(jsonBody: true, idempotencyKey: idempotencyKey),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal mengubah status task.');
    return _parseTask(_asMap(body['task']));
  }

  Future<void> deleteTask({
    required String taskListId,
    required String taskId,
    String? idempotencyKey,
  }) async {
    final res = await _http.delete(
      _uri(
        '/v1/tasks/${Uri.encodeComponent(taskListId)}/${Uri.encodeComponent(taskId)}',
      ),
      headers: await _headers(idempotencyKey: idempotencyKey),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus task.');
  }

  // ---------------------------------------------------------------------------
  // Calendars & Events
  // ---------------------------------------------------------------------------

  Future<List<CalendarInfoModel>> fetchCalendars() async {
    final res = await _http.get(
      _uri('/v1/calendar/calendars'),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat kalender.');
    final raw = body['calendars'];
    if (raw is! List) return const [];
    final calendars = raw.whereType<Map>().map(_parseCalendar).toList();
    calendars.sort((a, b) {
      if (a.primary != b.primary) return a.primary ? -1 : 1;
      return a.summary.toLowerCase().compareTo(b.summary.toLowerCase());
    });
    return calendars;
  }

  Future<CalendarInfoModel> createCalendar(CalendarInfoModel calendar) async {
    final res = await _http.post(
      _uri('/v1/calendar/calendars'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({
        'id': calendar.id,
        'summary': calendar.summary,
        'isPrimary': calendar.primary,
        'backgroundColorHex': calendar.backgroundColorHex,
        'isReadOnly': !calendar.isWritable,
      }),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat kalender.');
    return _parseCalendar(_asMap(body['calendar']));
  }

  Future<List<CalendarEventModel>> fetchEvents({
    required CalendarInfoModel calendar,
    required DateTime timeMin,
    required DateTime timeMax,
  }) async {
    final res = await _http.get(
      _uri('/v1/calendar/events', {
        'calendarId': calendar.id,
        'timeMin': timeMin.toUtc().toIso8601String(),
        'timeMax': timeMax.toUtc().toIso8601String(),
      }),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat event kalender.');
    final raw = body['events'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((m) => _parseEvent(m, calendar: calendar))
        .toList();
  }

  Future<CalendarEventModel> createEvent({
    required CalendarInfoModel calendar,
    required String title,
    required DateTime start,
    required DateTime end,
    required bool isAllDay,
    String? id,
    String description = '',
    String location = '',
  }) async {
    final payload = <String, Object?>{
      'title': title,
      'description': description,
      'location': location,
      'startAt':
          isAllDay ? _formatDateOnly(start) : start.toUtc().toIso8601String(),
      'endAt': isAllDay ? _formatDateOnly(end) : end.toUtc().toIso8601String(),
      'isAllDay': isAllDay,
      if (id != null && id.isNotEmpty) 'id': id,
    };
    final res = await _http.post(
      _uri('/v1/calendar/${Uri.encodeComponent(calendar.id)}/events'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal membuat event kalender.');
    return _parseEvent(_asMap(body['event']), calendar: calendar);
  }

  Future<CalendarEventModel> updateEvent({
    required CalendarInfoModel calendar,
    required CalendarEventModel event,
  }) async {
    final res = await _http.patch(
      _uri(
        '/v1/calendar/${Uri.encodeComponent(calendar.id)}/events/${Uri.encodeComponent(event.id)}',
      ),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({
        'title': event.title,
        'description': event.description,
        'location': event.location,
        'startAt': event.isAllDay
            ? _formatDateOnly(event.start)
            : event.start.toUtc().toIso8601String(),
        'endAt': event.isAllDay
            ? _formatDateOnly(event.end)
            : event.end.toUtc().toIso8601String(),
        'isAllDay': event.isAllDay,
      }),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui event kalender.');
    return _parseEvent(_asMap(body['event']), calendar: calendar);
  }

  Future<void> deleteEvent({
    required String calendarId,
    required String eventId,
  }) async {
    final res = await _http.delete(
      _uri(
        '/v1/calendar/${Uri.encodeComponent(calendarId)}/events/${Uri.encodeComponent(eventId)}',
      ),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus event kalender.');
  }

  // ---------------------------------------------------------------------------
  // Parsers & Helpers
  // ---------------------------------------------------------------------------

  static TaskListModel parseTaskList(Map raw) => _parseTaskList(raw);

  static TaskItemModel parseTask(Map raw) => _parseTask(raw);

  static TaskListModel _parseTaskList(Map raw) {
    final updatedEpoch = (raw['updatedAt'] as num?)?.toInt();
    return TaskListModel(
      id: raw['id'] as String? ?? '',
      title: raw['title'] as String? ?? 'Untitled List',
      updated: updatedEpoch != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedEpoch * 1000, isUtc: true)
              .toLocal()
          : null,
      isArchived: raw['isArchived'] as bool? ?? false,
      icon: raw['icon'] as String?,
    );
  }

  static TaskItemModel _parseTask(Map raw) {
    final dueRaw = raw['dueDate'] as String?;
    final parsedDue = dueRaw != null && dueRaw.isNotEmpty
        ? DateTime.tryParse(dueRaw)?.toLocal()
        : null;
    final recRaw = raw['recurrenceJson'] as String?;
    TaskRecurrence? recurrence;
    if (recRaw != null && recRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(recRaw);
        if (decoded is Map) {
          recurrence = TaskRecurrence.fromJson(
            decoded.map((k, v) => MapEntry(k.toString(), v)),
          );
        }
      } catch (_) {
        recurrence = null;
      }
    }
    final updatedEpoch = (raw['updatedAt'] as num?)?.toInt();
    final completedAtRaw = raw['completedAt'] as String?;
    return TaskItemModel(
      id: raw['id'] as String? ?? '',
      taskListId: raw['taskListId'] as String? ?? '',
      title: raw['title'] as String? ?? '',
      notes: raw['notes'] as String? ?? '',
      priority: _parsePriority(raw['priority'] as String?),
      status: _parseStatus(raw['status'] as String?),
      isCompleted: raw['isCompleted'] as bool? ?? false,
      due: parsedDue != null
          ? DateTime(parsedDue.year, parsedDue.month, parsedDue.day)
          : null,
      dueTime: raw['dueTime'] as String?,
      recurrence: recurrence,
      isStarred: raw['isStarred'] as bool? ?? false,
      remindBeforeMinutes: (raw['remindBeforeMinutes'] as num?)?.toInt() ?? 60,
      parent: raw['parentId'] as String?,
      position: raw['position'] as String?,
      updated: updatedEpoch != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedEpoch * 1000, isUtc: true)
              .toLocal()
          : null,
      completedAt: completedAtRaw != null
          ? DateTime.tryParse(completedAtRaw)?.toLocal()
          : null,
    );
  }

  static CalendarInfoModel _parseCalendar(Map raw) {
    final isReadOnly = raw['isReadOnly'] as bool? ?? false;
    return CalendarInfoModel(
      id: raw['id'] as String? ?? '',
      summary: raw['summary'] as String? ?? 'Calendar',
      primary: raw['isPrimary'] as bool? ?? false,
      backgroundColorHex: raw['backgroundColorHex'] as String?,
      accessRole: isReadOnly ? 'reader' : 'owner',
      selected: true,
    );
  }

  static CalendarEventModel _parseEvent(
    Map raw, {
    required CalendarInfoModel calendar,
  }) {
    final isAllDay = raw['isAllDay'] as bool? ?? false;
    final startRaw = raw['startAt'] as String? ?? '';
    final endRaw = raw['endAt'] as String? ?? '';
    final startParsed = DateTime.tryParse(startRaw) ?? DateTime.now();
    final endParsed = DateTime.tryParse(endRaw) ?? startParsed;
    return CalendarEventModel(
      id: raw['id'] as String? ?? '',
      calendarId: raw['calendarId'] as String? ?? calendar.id,
      title: raw['title'] as String? ?? '',
      start: isAllDay ? startParsed : startParsed.toLocal(),
      end: isAllDay ? endParsed : endParsed.toLocal(),
      isAllDay: isAllDay,
      description: raw['description'] as String? ?? '',
      location: raw['location'] as String? ?? '',
      calendarSummary: calendar.summary,
      colorHex: calendar.backgroundColorHex,
      htmlLink: raw['htmlLink'] as String?,
      isReadOnly: !calendar.isWritable,
    );
  }

  static TaskPriority _parsePriority(String? raw) {
    for (final p in TaskPriority.values) {
      if (p.name == raw) return p;
    }
    return TaskPriority.none;
  }

  static TaskStatus _parseStatus(String? raw) {
    for (final s in TaskStatus.values) {
      if (s.name == raw) return s;
    }
    return TaskStatus.todo;
  }

  static String _formatDateOnly(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  Map<String, Object?> _decodeJson(http.Response res) {
    if (res.body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // Ignore malformed JSON.
    }
    return const {};
  }

  Map _asMap(Object? value) => value is Map ? value : const {};

  void _throwIfError(
    http.Response res,
    Map<String, Object?> body,
    String fallback,
  ) {
    if (res.statusCode < 400) return;
    final err = body['error'];
    if (err is Map && err['message'] is String) {
      throw BackendHttpException(
        statusCode: res.statusCode,
        message: err['message'] as String,
        code: err['code'] as String?,
      );
    }
    throw BackendHttpException(statusCode: res.statusCode, message: fallback);
  }
}
