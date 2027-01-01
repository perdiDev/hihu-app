import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'backend_auth_client.dart';
import 'backend_workspace_client.dart';
import 'google_auth_service.dart';
import 'secure_token_store.dart';

@immutable
class BackendIntegrationStatus {
  const BackendIntegrationStatus({
    required this.provider,
    required this.enabled,
    this.lastSyncedAt,
    this.lastError,
  });

  final String provider;
  final bool enabled;
  final DateTime? lastSyncedAt;
  final String? lastError;

  String get displayName => switch (provider) {
        'google_tasks' => 'Google Tasks',
        'google_calendar' => 'Google Calendar',
        _ => provider,
      };

  factory BackendIntegrationStatus.fromJson(Map<String, Object?> json) {
    final syncedSecs = (json['lastSyncedAt'] as num?)?.toInt();
    return BackendIntegrationStatus(
      provider: json['provider'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      lastSyncedAt: syncedSecs != null
          ? DateTime.fromMillisecondsSinceEpoch(syncedSecs * 1000, isUtc: true)
              .toLocal()
          : null,
      lastError: json['lastError'] as String?,
    );
  }
}

@immutable
class BackendIntegrationSyncResult {
  const BackendIntegrationSyncResult({
    required this.provider,
    required this.synced,
    required this.pulled,
    required this.deleted,
    this.reason,
  });

  final String provider;
  final bool synced;
  final int pulled;
  final int deleted;
  final String? reason;

  factory BackendIntegrationSyncResult.fromJson(Map<String, Object?> json) {
    return BackendIntegrationSyncResult(
      provider: json['provider'] as String? ?? '',
      synced: json['synced'] as bool? ?? false,
      pulled: (json['pulled'] as num?)?.toInt() ?? 0,
      deleted: (json['deleted'] as num?)?.toInt() ?? 0,
      reason: json['reason'] as String?,
    );
  }
}

/// REST client for managing optional Hihuu backend integrations
/// (`google_tasks`, `google_calendar`).
class BackendIntegrationsClient {
  BackendIntegrationsClient({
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

  Uri _uri(String path) {
    final normalized = _baseUrl.endsWith('/')
        ? _baseUrl.substring(0, _baseUrl.length - 1)
        : _baseUrl;
    return Uri.parse('$normalized$path');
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

  Future<List<BackendIntegrationStatus>> listIntegrations() async {
    final res = await _http.get(
      _uri('/v1/integrations'),
      headers: await _headers(),
    );
    final body = _decodeJson(res);
    if (res.statusCode == 401) {
      throw BackendAuthException(
        code: 'UNAUTHORIZED',
        statusCode: res.statusCode,
        message: _extractError(
          body,
          'Sesi backend tidak aktif. Silakan login ulang.',
        ),
      );
    }
    if (res.statusCode >= 400) {
      throw BackendHttpException(
        statusCode: res.statusCode,
        message: _extractError(body, 'Gagal memuat status integrasi.'),
        code: _extractCode(body),
      );
    }
    final raw = body['integrations'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => BackendIntegrationStatus.fromJson(
              e.map((k, v) => MapEntry(k.toString(), v)),
            ))
        .toList();
  }

  Future<BackendIntegrationStatus> setEnabled(
    String provider,
    bool enabled,
  ) async {
    final res = await _http.put(
      _uri('/v1/integrations/${Uri.encodeComponent(provider)}'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({'enabled': enabled}),
    );
    final body = _decodeJson(res);
    if (res.statusCode == 401) {
      throw BackendAuthException(
        code: 'UNAUTHORIZED',
        statusCode: res.statusCode,
        message: _extractError(
          body,
          'Sesi backend tidak aktif. Silakan login ulang.',
        ),
      );
    }
    if (res.statusCode >= 400) {
      throw BackendHttpException(
        statusCode: res.statusCode,
        message: _extractError(body, 'Gagal mengubah status integrasi.'),
        code: _extractCode(body),
      );
    }
    final raw = body['integration'];
    if (raw is Map) {
      return BackendIntegrationStatus.fromJson(
        raw.map((k, v) => MapEntry(k.toString(), v)),
      );
    }
    return BackendIntegrationStatus(provider: provider, enabled: enabled);
  }

  Future<BackendIntegrationSyncResult> syncNow(
    String provider, {
    bool full = false,
  }) async {
    final res = await _http.post(
      _uri('/v1/integrations/${Uri.encodeComponent(provider)}/sync'),
      headers: await _headers(jsonBody: true),
      body: jsonEncode({'full': full}),
    );
    final body = _decodeJson(res);
    if (res.statusCode == 401) {
      throw BackendAuthException(
        code: 'UNAUTHORIZED',
        statusCode: res.statusCode,
        message: _extractError(
          body,
          'Sesi backend tidak aktif. Silakan login ulang.',
        ),
      );
    }
    if (res.statusCode >= 400) {
      throw BackendHttpException(
        statusCode: res.statusCode,
        message: _extractError(body, 'Gagal menyinkronkan integrasi.'),
        code: _extractCode(body),
      );
    }
    return BackendIntegrationSyncResult.fromJson(body);
  }

  Map<String, Object?> _decodeJson(http.Response res) {
    if (res.body.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // Fall through to empty map on non-JSON proxy/HTML error pages.
    }
    return const {};
  }

  String? _extractCode(Map<String, Object?> body) {
    final err = body['error'];
    if (err is Map && err['code'] is String) {
      return err['code'] as String;
    }
    return null;
  }

  String _extractError(Map<String, Object?> body, String fallback) {
    final err = body['error'];
    if (err is Map && err['message'] is String) {
      return err['message'] as String;
    }
    return fallback;
  }
}
