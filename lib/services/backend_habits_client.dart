import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';
import 'secure_token_store.dart';

/// REST client for native Hihuu Habits & Habit Logs endpoints (`/v1/habits`,
/// `/v1/habit-logs`). Sensitive text fields are encrypted at rest by
/// `hihuu-backend` using AES-256-GCM bound to the authenticated user and ID.
class BackendHabitsClient {
  BackendHabitsClient({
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

  Future<Map<String, String>> _headers({bool jsonBody = false}) async {
    final token = await _tokenStore.readSessionToken();
    if (token == null || token.isEmpty) {
      throw StateError('Belum login ke Hihuu backend.');
    }
    return {
      'Authorization': 'Bearer $token',
      if (jsonBody) 'Content-Type': 'application/json',
    };
  }

  // ---------------------------------------------------------------------------
  // Habits (`/v1/habits`)
  // ---------------------------------------------------------------------------

  Future<({List<HabitModel> habits, int serverTime, Set<String> deletedIds})>
      fetchHabits({
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    final query = <String, String>{
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final res = await _http.get(
      _uri('/v1/habits', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat habit.');
    final rawList = body['habits'];
    final habits = <HabitModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        habits.add(_parseHabit(map, userId: userId));
      }
    }
    return (
      habits: habits,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<HabitModel> createHabit(HabitModel habit) async {
    final res = await _http.post(
      _uri('/v1/habits'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_serializeHabit(habit)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menyimpan habit.');
    final raw = body['habit'];
    if (raw is Map) {
      return _parseHabit(
        raw.map((k, v) => MapEntry(k.toString(), v)),
        userId: habit.userId,
      );
    }
    return habit;
  }

  Future<HabitModel> updateHabit(
    HabitModel habit, {
    int? expectedVersion,
  }) async {
    final payload = _serializeHabit(habit)
      ..remove('id')
      ..addAll({
        if (expectedVersion != null) 'expectedVersion': expectedVersion,
      });
    final res = await _http.patch(
      _uri('/v1/habits/${Uri.encodeComponent(habit.id)}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(payload),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memperbarui habit.');
    final raw = body['habit'];
    if (raw is Map) {
      return _parseHabit(
        raw.map((k, v) => MapEntry(k.toString(), v)),
        userId: habit.userId,
      );
    }
    return habit;
  }

  Future<void> deleteHabit(String habitId, {int? expectedVersion}) async {
    final query = <String, String>{
      if (expectedVersion != null) 'expectedVersion': expectedVersion.toString(),
    };
    final res = await _http.delete(
      _uri('/v1/habits/${Uri.encodeComponent(habitId)}', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus habit.');
  }

  // ---------------------------------------------------------------------------
  // Habit Logs (`/v1/habit-logs`)
  // ---------------------------------------------------------------------------

  Future<({List<HabitLogModel> logs, int serverTime, Set<String> deletedIds})>
      fetchHabitLogs({
    String? habitId,
    String? dateFrom,
    String? dateTo,
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    final query = <String, String>{
      if (habitId != null && habitId.isNotEmpty) 'habitId': habitId,
      if (dateFrom != null && dateFrom.isNotEmpty) 'dateFrom': dateFrom,
      if (dateTo != null && dateTo.isNotEmpty) 'dateTo': dateTo,
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final res = await _http.get(
      _uri('/v1/habit-logs', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat log habit.');
    final rawList = body['logs'];
    final logs = <HabitLogModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        logs.add(_parseHabitLog(map, userId: userId));
      }
    }
    return (
      logs: logs,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<HabitLogModel> upsertHabitLog(HabitLogModel log) async {
    final res = await _http.post(
      _uri('/v1/habit-logs'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_serializeHabitLog(log)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menyimpan log habit.');
    final raw = body['log'];
    if (raw is Map) {
      return _parseHabitLog(
        raw.map((k, v) => MapEntry(k.toString(), v)),
        userId: log.userId,
      );
    }
    return log;
  }

  Future<void> deleteHabitLog(String logId, {int? expectedVersion}) async {
    final query = <String, String>{
      if (expectedVersion != null) 'expectedVersion': expectedVersion.toString(),
    };
    final res = await _http.delete(
      _uri('/v1/habit-logs/${Uri.encodeComponent(logId)}', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus log habit.');
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  Map<String, Object?> _decodeJson(http.Response res) {
    if (res.body.isEmpty) return const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // Fall through to empty map.
    }
    return const {};
  }

  void _throwIfError(
    http.Response res,
    Map<String, Object?> body,
    String fallback,
  ) {
    if (res.statusCode >= 200 && res.statusCode < 300) return;
    final err = body['error'];
    final message =
        (err is Map && err['message'] is String) ? err['message'] as String : fallback;
    final code = (err is Map && err['code'] is String) ? err['code'] as String : null;
    throw BackendHttpException(
      statusCode: res.statusCode,
      message: message,
      code: code,
    );
  }

  Map<String, Object?> _serializeHabit(HabitModel h) {
    final days = h.targetDays
        .where((d) => d >= 1 && d <= 7)
        .toSet()
        .toList()
      ..sort();
    return {
      'id': h.id,
      'title': h.title,
      'description': h.description,
      'category': h.category,
      'unit': h.unit,
      'iconKey': h.iconKey,
      'colorHex': h.colorHex,
      'habitType': h.habitType.name,
      'frequency': h.frequency.name,
      'targetDays': days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days,
      'targetCount': h.safeTargetCount,
      'stepSize': h.safeStepSize,
      'focusDurationMinutes':
          h.focusDurationMinutes < 0 ? 0 : h.focusDurationMinutes,
      'weeklyTarget': h.weeklyTarget.clamp(0, 7),
      'reminderTime': h.reminderTime,
      'timeOfDay': h.timeOfDay.name,
      'startDate': HabitModel.formatDateOnly(h.startDate),
      'endMode': h.endMode.name,
      'endDate': HabitModel.formatDateOnly(h.endDate),
      'endRepetitions': h.endRepetitions,
      'isArchived': h.isArchived,
      'isTrashed': h.isTrashed,
      'trashedAt': h.trashedAt?.toIso8601String(),
      'sortOrder': h.sortOrder < 0 ? 0 : h.sortOrder,
    };
  }

  HabitModel _parseHabit(Map<String, Object?> map, {required String userId}) {
    final rawDays = map['targetDays'];
    final days = rawDays is List
        ? rawDays
            .whereType<num>()
            .map((e) => e.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList()
        : <int>[1, 2, 3, 4, 5, 6, 7];
    days.sort();

    final createdEpoch = (map['createdAt'] as num?)?.toInt();
    final updatedEpoch = (map['updatedAt'] as num?)?.toInt();
    final fallbackNow = DateTime.now();

    return HabitModel(
      id: map['id']?.toString() ?? '',
      userId: userId,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      category: map['category'] as String? ?? '',
      unit: map['unit'] as String? ?? '',
      iconKey: map['iconKey'] as String? ?? HabitIcons.defaultKey,
      colorHex: map['colorHex'] as String? ?? HabitColors.defaultHex,
      habitType: HabitType.fromName(map['habitType'] as String?),
      frequency: HabitFrequency.fromName(map['frequency'] as String?),
      targetDays: days.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : days,
      targetCount: (map['targetCount'] as num?)?.toInt() ?? 1,
      stepSize: (map['stepSize'] as num?)?.toInt() ?? 1,
      focusDurationMinutes:
          (map['focusDurationMinutes'] as num?)?.toInt() ?? 0,
      weeklyTarget: (map['weeklyTarget'] as num?)?.toInt() ?? 0,
      reminderTime: map['reminderTime'] as String?,
      timeOfDay: HabitTimeOfDay.fromName(map['timeOfDay'] as String?),
      startDate: HabitModel.parseDateOnly(map['startDate'] as String?),
      endMode: HabitEndMode.fromName(map['endMode'] as String?),
      endDate: HabitModel.parseDateOnly(map['endDate'] as String?),
      endRepetitions: (map['endRepetitions'] as num?)?.toInt(),
      isArchived: map['isArchived'] as bool? ?? false,
      isTrashed: map['isTrashed'] as bool? ?? false,
      trashedAt: map['trashedAt'] is String
          ? DateTime.tryParse(map['trashedAt'] as String)
          : null,
      sortOrder: (map['sortOrder'] as num?)?.toInt() ?? 0,
      createdAt: createdEpoch != null
          ? DateTime.fromMillisecondsSinceEpoch(createdEpoch * 1000, isUtc: true)
              .toLocal()
          : fallbackNow,
      updatedAt: updatedEpoch != null
          ? DateTime.fromMillisecondsSinceEpoch(updatedEpoch * 1000, isUtc: true)
              .toLocal()
          : fallbackNow,
    );
  }

  Map<String, Object?> _serializeHabitLog(HabitLogModel l) => {
        'id': l.id,
        'habitId': l.habitId,
        'dateKey': l.dateKey,
        'completedCount': l.completedCount < 0 ? 0 : l.completedCount,
        'isCompleted': l.isCompleted,
        'isSkipped': l.isSkipped,
        'completedAt': l.completedAt?.toIso8601String(),
        'note': l.note,
      };

  HabitLogModel _parseHabitLog(
    Map<String, Object?> map, {
    required String userId,
  }) {
    final completedAtRaw = map['completedAt'];
    return HabitLogModel(
      id: map['id']?.toString() ?? '',
      habitId: map['habitId']?.toString() ?? '',
      userId: userId,
      dateKey: map['dateKey']?.toString() ?? '',
      completedCount: (map['completedCount'] as num?)?.toInt() ?? 0,
      isCompleted: map['isCompleted'] as bool? ?? false,
      isSkipped: map['isSkipped'] as bool? ?? false,
      completedAt: completedAtRaw is String
          ? DateTime.tryParse(completedAtRaw)
          : null,
      note: map['note'] as String? ?? '',
    );
  }
}
