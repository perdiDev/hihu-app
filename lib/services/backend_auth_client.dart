import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

@immutable
class BackendUserProfile {
  const BackendUserProfile({
    required this.id,
    required this.email,
    this.displayName,
    this.nickname,
    this.photoUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? nickname;
  final String? photoUrl;

  factory BackendUserProfile.fromJson(Map<String, Object?> json) {
    return BackendUserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String?,
      nickname: json['nickname'] as String?,
      photoUrl: json['photoUrl'] as String?,
    );
  }
}

@immutable
class BackendSessionInfo {
  const BackendSessionInfo({
    required this.id,
    required this.clientType,
    required this.createdAt,
    required this.lastUsedAt,
    required this.expiresAt,
    required this.isCurrent,
    this.deviceName,
  });

  final String id;
  final String clientType;
  final String? deviceName;
  final DateTime createdAt;
  final DateTime lastUsedAt;
  final DateTime expiresAt;
  final bool isCurrent;

  String get displayLabel {
    final name = deviceName?.trim();
    if (name != null && name.isNotEmpty) return name;
    return switch (clientType) {
      'android' => 'Android Device',
      'ios' => 'iOS Device',
      'cli' => 'CLI Client',
      'web' => 'Web Client',
      _ => clientType.isEmpty ? 'Unknown Device' : clientType,
    };
  }

  factory BackendSessionInfo.fromJson(Map<String, Object?> json) {
    DateTime parseEpoch(String key) {
      final secs = (json[key] as num?)?.toInt() ?? 0;
      return DateTime.fromMillisecondsSinceEpoch(secs * 1000, isUtc: true);
    }

    return BackendSessionInfo(
      id: json['id'] as String? ?? '',
      clientType: json['clientType'] as String? ?? 'unknown',
      deviceName: json['deviceName'] as String?,
      createdAt: parseEpoch('createdAt'),
      lastUsedAt: parseEpoch('lastUsedAt'),
      expiresAt: parseEpoch('expiresAt'),
      isCurrent: json['isCurrent'] as bool? ?? false,
    );
  }
}

@immutable
class BackendMeResult {
  const BackendMeResult({
    required this.user,
    required this.session,
    required this.grantedScopes,
    required this.hasGoogleConnection,
  });

  final BackendUserProfile user;
  final BackendSessionInfo session;
  final List<String> grantedScopes;
  final bool hasGoogleConnection;

  factory BackendMeResult.fromJson(Map<String, Object?> json) {
    final userMap = _asStringKeyMap(json['user']) ?? const {};
    final sessionMap = _asStringKeyMap(json['session']) ?? const {};
    final scopesRaw = json['grantedScopes'] as List<Object?>? ?? const [];

    return BackendMeResult(
      user: BackendUserProfile.fromJson(userMap),
      session: BackendSessionInfo.fromJson(sessionMap),
      grantedScopes: scopesRaw.whereType<String>().toList(growable: false),
      hasGoogleConnection: json['hasGoogleConnection'] as bool? ?? false,
    );
  }
}

@immutable
class BackendAuthResult {
  const BackendAuthResult({
    required this.sessionToken,
    required this.sessionId,
    required this.user,
    required this.grantedScopes,
    required this.googleAccessToken,
    required this.googleAccessTokenExpiresAt,
  });

  final String sessionToken;
  final String sessionId;
  final BackendUserProfile user;
  final List<String> grantedScopes;
  final String googleAccessToken;
  final DateTime googleAccessTokenExpiresAt;

  factory BackendAuthResult.fromJson(Map<String, Object?> json) {
    final sessionMap = _asStringKeyMap(json['session']) ?? const {};
    final userMap = _asStringKeyMap(json['user']) ?? const {};
    final tokenMap = _asStringKeyMap(json['googleAccessToken']) ?? const {};
    final scopesRaw = json['grantedScopes'] as List<Object?>? ?? const [];
    final expiresAtEpoch = (tokenMap['expiresAt'] as num?)?.toInt() ?? 0;

    return BackendAuthResult(
      sessionToken: json['sessionToken'] as String? ?? '',
      sessionId: sessionMap['id'] as String? ?? '',
      user: BackendUserProfile.fromJson(userMap),
      grantedScopes: scopesRaw.whereType<String>().toList(growable: false),
      googleAccessToken: tokenMap['accessToken'] as String? ?? '',
      googleAccessTokenExpiresAt: DateTime.fromMillisecondsSinceEpoch(
        expiresAtEpoch * 1000,
        isUtc: true,
      ),
    );
  }
}

@immutable
class BackendScopeUpgradeResult {
  const BackendScopeUpgradeResult({
    required this.grantedScopes,
    required this.googleAccessToken,
    required this.googleAccessTokenExpiresAt,
  });

  final List<String> grantedScopes;
  final String googleAccessToken;
  final DateTime googleAccessTokenExpiresAt;

  factory BackendScopeUpgradeResult.fromJson(Map<String, Object?> json) {
    final tokenMap = _asStringKeyMap(json['googleAccessToken']) ?? const {};
    final scopesRaw = json['grantedScopes'] as List<Object?>? ?? const [];
    final expiresAtEpoch = (tokenMap['expiresAt'] as num?)?.toInt() ?? 0;

    return BackendScopeUpgradeResult(
      grantedScopes: scopesRaw.whereType<String>().toList(growable: false),
      googleAccessToken: tokenMap['accessToken'] as String? ?? '',
      googleAccessTokenExpiresAt: DateTime.fromMillisecondsSinceEpoch(
        expiresAtEpoch * 1000,
        isUtc: true,
      ),
    );
  }
}

@immutable
class BackendGoogleTokenResult {
  const BackendGoogleTokenResult({
    required this.accessToken,
    required this.expiresAt,
    required this.grantedScopes,
    required this.cached,
  });

  final String accessToken;
  final DateTime expiresAt;
  final List<String> grantedScopes;
  final bool cached;

  factory BackendGoogleTokenResult.fromJson(Map<String, Object?> json) {
    final scopesRaw = json['grantedScopes'] as List<Object?>? ?? const [];
    final expiresAtEpoch = (json['expiresAt'] as num?)?.toInt() ?? 0;

    return BackendGoogleTokenResult(
      accessToken: json['accessToken'] as String? ?? '',
      expiresAt: DateTime.fromMillisecondsSinceEpoch(
        expiresAtEpoch * 1000,
        isUtc: true,
      ),
      grantedScopes: scopesRaw.whereType<String>().toList(growable: false),
      cached: json['cached'] as bool? ?? false,
    );
  }
}

@immutable
class CloudBackupMetadata {
  const CloudBackupMetadata({
    required this.version,
    required this.notesCount,
    required this.focusSessionsCount,
    this.habitsCount = 0,
    this.journalsCount = 0,
    required this.sizeBytes,
    required this.sha256,
    required this.updatedAt,
  });

  final int version;
  final int notesCount;
  final int focusSessionsCount;
  final int habitsCount;
  final int journalsCount;
  final int sizeBytes;
  final String sha256;
  final DateTime updatedAt;

  String get formattedSize {
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      return '${(sizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory CloudBackupMetadata.fromJson(Map<String, Object?> json) {
    final epochSeconds = (json['updatedAt'] as num?)?.toInt() ?? 0;
    return CloudBackupMetadata(
      version: (json['version'] as num?)?.toInt() ?? 1,
      notesCount: (json['notesCount'] as num?)?.toInt() ?? 0,
      focusSessionsCount: (json['focusSessionsCount'] as num?)?.toInt() ?? 0,
      habitsCount: (json['habitsCount'] as num?)?.toInt() ?? 0,
      journalsCount: (json['journalsCount'] as num?)?.toInt() ?? 0,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      sha256: json['sha256'] as String? ?? '',
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        epochSeconds * 1000,
        isUtc: true,
      ),
    );
  }
}

@immutable
class CloudBackupSnapshot {
  const CloudBackupSnapshot({
    required this.id,
    required this.metadata,
  });

  final String id;
  final CloudBackupMetadata metadata;

  factory CloudBackupSnapshot.fromJson(Map<String, Object?> json) {
    return CloudBackupSnapshot(
      id: json['id'] as String? ?? '',
      metadata: CloudBackupMetadata.fromJson(json),
    );
  }
}

@immutable
class CloudBackupData {
  const CloudBackupData({
    required this.metadata,
    required this.payload,
  });

  final CloudBackupMetadata metadata;
  final String payload;

  factory CloudBackupData.fromJson(Map<String, Object?> json) {
    return CloudBackupData(
      metadata: CloudBackupMetadata.fromJson(json),
      payload: json['payload'] as String? ?? '',
    );
  }
}

Map<String, Object?>? _asStringKeyMap(Object? value) {
  if (value is Map<String, Object?>) return value;
  if (value is Map) {
    return value.map((k, v) => MapEntry(k.toString(), v));
  }
  return null;
}

class BackendAuthException implements Exception {
  const BackendAuthException({
    required this.code,
    required this.message,
    this.statusCode,
    this.details,
  });

  final int? statusCode;
  final String code;
  final String message;
  final Map<String, Object?>? details;

  bool get isReauthRequired =>
      code == 'GOOGLE_REAUTH_REQUIRED' || code == 'UNAUTHORIZED';

  bool get isInsufficientScope => code == 'INSUFFICIENT_SCOPE';

  bool get isRetryable =>
      code == 'NETWORK_ERROR' ||
      statusCode == 502 ||
      statusCode == 503 ||
      statusCode == 504;

  List<String> get missingScopes {
    final raw = details?['missingScopes'];
    if (raw is List) {
      return raw.whereType<String>().toList(growable: false);
    }
    return const [];
  }

  @override
  String toString() =>
      'BackendAuthException($code${statusCode != null ? ' HTTP $statusCode' : ''}): $message';
}

/// HTTP client for `hihuu-backend` (`/v1/auth/*`).
class BackendAuthClient {
  BackendAuthClient({
    required String baseUrl,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 15),
    this.maxRetries = 2,
    this.retryBaseDelay = const Duration(milliseconds: 250),
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final String _baseUrl;
  final http.Client _httpClient;
  final bool _ownsClient;
  final Duration timeout;
  final int maxRetries;
  final Duration retryBaseDelay;

  static String _normalizeBaseUrl(String raw) {
    var normalized = raw.trim();
    while (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    return normalized;
  }

  Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  Future<BackendAuthResult> authenticateWithGoogle({
    required String serverAuthCode,
    String? idToken,
    String clientType = 'android',
    String? deviceName,
  }) async {
    final payload = <String, Object?>{
      'serverAuthCode': serverAuthCode,
      'clientType': clientType,
      if (idToken != null && idToken.isNotEmpty) 'idToken': idToken,
      if (deviceName != null && deviceName.isNotEmpty) 'deviceName': deviceName,
    };

    final json = await _sendJson(
      method: 'POST',
      path: '/v1/auth/google',
      body: payload,
      retryable: false,
    );
    return BackendAuthResult.fromJson(json);
  }

  Future<BackendScopeUpgradeResult> upgradeScopes({
    required String sessionToken,
    required String serverAuthCode,
  }) async {
    final json = await _sendJson(
      method: 'POST',
      path: '/v1/auth/google/scopes',
      sessionToken: sessionToken,
      body: {'serverAuthCode': serverAuthCode},
      retryable: false,
    );
    return BackendScopeUpgradeResult.fromJson(json);
  }

  Future<BackendGoogleTokenResult> fetchGoogleAccessToken({
    required String sessionToken,
    List<String>? scopes,
    bool forceRefresh = false,
  }) async {
    final payload = <String, Object?>{
      if (scopes != null && scopes.isNotEmpty) 'scopes': scopes,
      if (forceRefresh) 'forceRefresh': true,
    };

    final json = await _sendJson(
      method: 'POST',
      path: '/v1/auth/google/token',
      sessionToken: sessionToken,
      body: payload,
      retryable: true,
    );
    return BackendGoogleTokenResult.fromJson(json);
  }

  Future<BackendMeResult> getMe({required String sessionToken}) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/auth/me',
      sessionToken: sessionToken,
      retryable: true,
    );
    return BackendMeResult.fromJson(json);
  }

  Future<BackendUserProfile> updateNickname({
    required String sessionToken,
    required String? nickname,
  }) async {
    final json = await _sendJson(
      method: 'PATCH',
      path: '/v1/auth/me',
      sessionToken: sessionToken,
      body: {'nickname': nickname},
      retryable: true,
    );
    final userMap = _asStringKeyMap(json['user']) ?? const {};
    return BackendUserProfile.fromJson(userMap);
  }

  Future<List<BackendSessionInfo>> listSessions({
    required String sessionToken,
  }) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/auth/sessions',
      sessionToken: sessionToken,
      retryable: true,
    );
    final rawList = json['sessions'];
    if (rawList is! List) return const [];
    return rawList
        .map(_asStringKeyMap)
        .whereType<Map<String, Object?>>()
        .map(BackendSessionInfo.fromJson)
        .toList(growable: false);
  }

  Future<void> revokeSession({
    required String sessionToken,
    required String sessionId,
  }) async {
    await _sendJson(
      method: 'DELETE',
      path: '/v1/auth/sessions/${Uri.encodeComponent(sessionId)}',
      sessionToken: sessionToken,
      retryable: true,
    );
  }

  Future<void> logout({
    required String sessionToken,
    bool allDevices = false,
    bool revokeGoogle = false,
  }) async {
    await _sendJson(
      method: 'POST',
      path: '/v1/auth/logout',
      sessionToken: sessionToken,
      body: {
        if (allDevices) 'allDevices': true,
        if (revokeGoogle) 'revokeGoogle': true,
      },
      retryable: false,
    );
  }

  Future<CloudBackupMetadata?> getBackupMetadata({
    required String sessionToken,
  }) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/backups/meta',
      sessionToken: sessionToken,
      retryable: true,
    );
    final backupMap = _asStringKeyMap(json['backup']);
    if (backupMap == null) return null;
    return CloudBackupMetadata.fromJson(backupMap);
  }

  Future<CloudBackupMetadata> uploadBackup({
    required String sessionToken,
    required String payloadJson,
    int version = 1,
    int? notesCount,
    int? focusSessionsCount,
    int? habitsCount,
    int? journalsCount,
  }) async {
    final json = await _sendJson(
      method: 'PUT',
      path: '/v1/backups',
      sessionToken: sessionToken,
      body: <String, Object?>{
        'version': version,
        if (notesCount != null) 'notesCount': notesCount,
        if (focusSessionsCount != null) 'focusSessionsCount': focusSessionsCount,
        if (habitsCount != null) 'habitsCount': habitsCount,
        if (journalsCount != null) 'journalsCount': journalsCount,
        'payload': payloadJson,
      },
      retryable: true,
    );
    final backupMap = _asStringKeyMap(json['backup']);
    if (backupMap == null) {
      throw const BackendAuthException(
        code: 'INVALID_RESPONSE',
        message: 'Server did not return backup metadata.',
      );
    }
    return CloudBackupMetadata.fromJson(backupMap);
  }

  Future<List<CloudBackupSnapshot>> listBackupHistory({
    required String sessionToken,
  }) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/backups/history',
      sessionToken: sessionToken,
      retryable: true,
    );
    final rawList = json['snapshots'] as List<Object?>? ?? const [];
    return rawList
        .map(_asStringKeyMap)
        .whereType<Map<String, Object?>>()
        .map(CloudBackupSnapshot.fromJson)
        .toList(growable: false);
  }

  Future<CloudBackupData> downloadBackupSnapshot({
    required String sessionToken,
    required String snapshotId,
  }) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/backups/history/${Uri.encodeComponent(snapshotId)}',
      sessionToken: sessionToken,
      retryable: true,
    );
    return CloudBackupData.fromJson(json);
  }

  Future<CloudBackupData> downloadBackup({
    required String sessionToken,
  }) async {
    final json = await _sendJson(
      method: 'GET',
      path: '/v1/backups',
      sessionToken: sessionToken,
      retryable: true,
    );
    return CloudBackupData.fromJson(json);
  }

  /// Exports native Hihuu workspace entities (task lists, tasks, calendars,
  /// events, and integration statuses) stored in D1.
  Future<Map<String, Object?>> downloadWorkspaceBackup({
    required String sessionToken,
  }) async {
    return _sendJson(
      method: 'GET',
      path: '/v1/backups/workspace',
      sessionToken: sessionToken,
      retryable: true,
    );
  }

  /// Restores native Hihuu workspace entities (task lists, tasks, calendars,
  /// and calendar events) into D1 for the authenticated user.
  Future<Map<String, Object?>> restoreWorkspaceBackup({
    required String sessionToken,
    required Map<String, Object?> workspace,
  }) async {
    return _sendJson(
      method: 'POST',
      path: '/v1/backups/workspace/restore',
      sessionToken: sessionToken,
      body: workspace,
      retryable: false,
    );
  }

  Future<bool> deleteBackup({
    required String sessionToken,
  }) async {
    final json = await _sendJson(
      method: 'DELETE',
      path: '/v1/backups',
      sessionToken: sessionToken,
      retryable: false,
    );
    return json['deleted'] as bool? ?? false;
  }

  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, Object?>> _sendJson({
    required String method,
    required String path,
    required bool retryable,
    String? sessionToken,
    Map<String, Object?>? body,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (sessionToken != null && sessionToken.isNotEmpty)
        'Authorization': 'Bearer $sessionToken',
    };

    final encodedBody = body != null ? jsonEncode(body) : null;
    final totalAttempts = retryable ? (1 + maxRetries) : 1;

    for (var attempt = 0; attempt < totalAttempts; attempt++) {
      try {
        return await _executeOnce(
          method: method,
          path: path,
          headers: headers,
          encodedBody: encodedBody,
        );
      } on BackendAuthException catch (e) {
        final isLastAttempt = attempt >= totalAttempts - 1;
        if (!retryable || !e.isRetryable || isLastAttempt) {
          rethrow;
        }
        final multiplier = 1 << attempt;
        final delay = Duration(
          milliseconds: retryBaseDelay.inMilliseconds * multiplier,
        );
        if (delay > Duration.zero) {
          await Future<void>.delayed(delay);
        }
      }
    }

    throw const BackendAuthException(
      code: 'NETWORK_ERROR',
      message: 'Authentication request failed after retries.',
    );
  }

  Future<Map<String, Object?>> _executeOnce({
    required String method,
    required String path,
    required Map<String, String> headers,
    String? encodedBody,
  }) async {
    http.Response response;
    try {
      final uri = _uri(path);
      final Future<http.Response> future = switch (method) {
        'GET' => _httpClient.get(uri, headers: headers),
        'PUT' => _httpClient.put(uri, headers: headers, body: encodedBody),
        'PATCH' => _httpClient.patch(uri, headers: headers, body: encodedBody),
        'DELETE' => _httpClient.delete(uri, headers: headers),
        _ => _httpClient.post(uri, headers: headers, body: encodedBody),
      };
      response = await future.timeout(timeout);
    } on TimeoutException catch (e) {
      throw BackendAuthException(
        code: 'NETWORK_ERROR',
        message: 'Authentication server timed out: ${e.message ?? ''}'.trim(),
      );
    } on http.ClientException catch (e) {
      throw BackendAuthException(
        code: 'NETWORK_ERROR',
        message: 'Network error contacting authentication server: ${e.message}',
      );
    } catch (e) {
      throw BackendAuthException(
        code: 'NETWORK_ERROR',
        message: 'Failed to contact authentication server: $e',
      );
    }

    Map<String, Object?>? decoded;
    if (response.body.isNotEmpty) {
      try {
        decoded = _asStringKeyMap(jsonDecode(response.body));
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errorMap = _asStringKeyMap(decoded?['error']);
      if (errorMap != null) {
        final details = _asStringKeyMap(errorMap['details']);
        throw BackendAuthException(
          statusCode: response.statusCode,
          code: errorMap['code'] as String? ?? 'HTTP_${response.statusCode}',
          message: errorMap['message'] as String? ??
              'Authentication request failed (HTTP ${response.statusCode}).',
          details: details,
        );
      }

      throw BackendAuthException(
        statusCode: response.statusCode,
        code: 'HTTP_${response.statusCode}',
        message:
            'Authentication request failed (HTTP ${response.statusCode}).',
      );
    }

    return decoded ?? const <String, Object?>{};
  }
}
