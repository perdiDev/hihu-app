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
    this.photoUrl,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? photoUrl;

  factory BackendUserProfile.fromJson(Map<String, Object?> json) {
    return BackendUserProfile(
      id: json['id'] as String? ?? '',
      email: json['email'] as String? ?? '',
      displayName: json['displayName'] as String?,
      photoUrl: json['photoUrl'] as String?,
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
    final sessionMap = json['session'] as Map<String, Object?>? ?? const {};
    final userMap = json['user'] as Map<String, Object?>? ?? const {};
    final tokenMap =
        json['googleAccessToken'] as Map<String, Object?>? ?? const {};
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
    final tokenMap =
        json['googleAccessToken'] as Map<String, Object?>? ?? const {};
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
  })  : _baseUrl = _normalizeBaseUrl(baseUrl),
        _httpClient = httpClient ?? http.Client(),
        _ownsClient = httpClient == null;

  final String _baseUrl;
  final http.Client _httpClient;
  final bool _ownsClient;
  final Duration timeout;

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

    final json = await _postJson('/v1/auth/google', body: payload);
    return BackendAuthResult.fromJson(json);
  }

  Future<BackendScopeUpgradeResult> upgradeScopes({
    required String sessionToken,
    required String serverAuthCode,
  }) async {
    final json = await _postJson(
      '/v1/auth/google/scopes',
      sessionToken: sessionToken,
      body: {'serverAuthCode': serverAuthCode},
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

    final json = await _postJson(
      '/v1/auth/google/token',
      sessionToken: sessionToken,
      body: payload,
    );
    return BackendGoogleTokenResult.fromJson(json);
  }

  Future<void> logout({
    required String sessionToken,
    bool allDevices = false,
    bool revokeGoogle = false,
  }) async {
    await _postJson(
      '/v1/auth/logout',
      sessionToken: sessionToken,
      body: {
        if (allDevices) 'allDevices': true,
        if (revokeGoogle) 'revokeGoogle': true,
      },
    );
  }

  void close() {
    if (_ownsClient) {
      _httpClient.close();
    }
  }

  Future<Map<String, Object?>> _postJson(
    String path, {
    String? sessionToken,
    required Map<String, Object?> body,
  }) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (sessionToken != null && sessionToken.isNotEmpty)
        'Authorization': 'Bearer $sessionToken',
    };

    http.Response response;
    try {
      response = await _httpClient
          .post(
            _uri(path),
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(timeout);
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
        final raw = jsonDecode(response.body);
        if (raw is Map<String, Object?>) {
          decoded = raw;
        } else if (raw is Map) {
          decoded = raw.map((k, v) => MapEntry(k.toString(), v));
        }
      } catch (_) {
        decoded = null;
      }
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final errorObj = decoded?['error'];
      if (errorObj is Map) {
        final errorMap = errorObj.map((k, v) => MapEntry(k.toString(), v));
        final detailsRaw = errorMap['details'];
        final details = detailsRaw is Map
            ? detailsRaw.map((k, v) => MapEntry(k.toString(), v))
            : null;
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
