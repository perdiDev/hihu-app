import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/focus_session_model.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';
import 'secure_token_store.dart';

/// REST client for native Hihuu Focus Sessions endpoints (`/v1/focus-sessions`).
class BackendFocusClient {
  BackendFocusClient({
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

  Future<
      ({
        List<FocusSessionModel> sessions,
        int serverTime,
        Set<String> deletedIds,
      })> fetchFocusSessions({
    int? updatedSince,
    bool includeDeleted = false,
    String userId = '',
  }) async {
    final query = <String, String>{
      if (updatedSince != null) 'updatedSince': updatedSince.toString(),
      if (includeDeleted) 'includeDeleted': 'true',
    };
    final res = await _http.get(
      _uri('/v1/focus-sessions', query),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal memuat sesi fokus.');
    final rawList = body['sessions'];
    final sessions = <FocusSessionModel>[];
    final deletedIds = <String>{};
    if (rawList is List) {
      for (final item in rawList.whereType<Map>()) {
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        if (map['deletedAt'] != null) {
          final id = map['id']?.toString() ?? '';
          if (id.isNotEmpty) deletedIds.add(id);
          continue;
        }
        sessions.add(_parseSession(map, userId: userId));
      }
    }
    return (
      sessions: sessions,
      serverTime: (body['serverTime'] as num?)?.toInt() ?? 0,
      deletedIds: deletedIds,
    );
  }

  Future<FocusSessionModel> upsertFocusSession(FocusSessionModel session) async {
    final res = await _http.post(
      _uri('/v1/focus-sessions'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode(_serializeSession(session)),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menyimpan sesi fokus.');
    final raw = body['session'];
    if (raw is Map) {
      return _parseSession(
        raw.map((k, v) => MapEntry(k.toString(), v)),
        userId: session.userId,
      );
    }
    return session;
  }

  Future<void> deleteFocusSession(String sessionId) async {
    final res = await _http.delete(
      _uri('/v1/focus-sessions/${Uri.encodeComponent(sessionId)}'),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    _throwIfError(res, body, 'Gagal menghapus sesi fokus.');
  }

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

  Map<String, Object?> _serializeSession(FocusSessionModel s) => {
        'id': s.id,
        'taskId': s.taskId,
        'taskTitle': s.taskTitle,
        'durationMinutes': s.durationMinutes < 1 ? 1 : s.durationMinutes,
        'mode': s.mode.name,
        'completedAt': s.completedAt.toUtc().toIso8601String(),
      };

  FocusSessionModel _parseSession(
    Map<String, Object?> map, {
    required String userId,
  }) {
    final modeName = map['mode'] as String? ?? 'focus';
    final mode = FocusTimerMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => FocusTimerMode.focus,
    );
    return FocusSessionModel(
      id: map['id']?.toString() ?? '',
      userId: userId,
      taskId: map['taskId'] as String?,
      taskTitle: map['taskTitle'] as String?,
      durationMinutes: (map['durationMinutes'] as num?)?.toInt() ?? 25,
      mode: mode,
      completedAt:
          (DateTime.tryParse(map['completedAt'] as String? ?? '') ??
                  DateTime.now())
              .toLocal(),
    );
  }
}
