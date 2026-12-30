import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/backend_auth_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('authenticateWithGoogle parses session and token response', () async {
    http.Request? captured;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com/',
      httpClient: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'sessionToken': 'hhu_test_session_token',
            'session': {'id': 'sess-1'},
            'user': {
              'id': 'google-sub-1',
              'email': 'alice@example.com',
              'displayName': 'Alice',
              'photoUrl': 'https://example.com/alice.png',
            },
            'grantedScopes': ['https://www.googleapis.com/auth/tasks'],
            'googleAccessToken': {
              'accessToken': 'ya29.access',
              'expiresAt': 1767003600,
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final result = await client.authenticateWithGoogle(
      serverAuthCode: 'server-code-123',
      idToken: 'id-token-abc',
      clientType: 'android',
      deviceName: 'Pixel 9',
    );

    expect(captured?.url.toString(), 'https://api.example.com/v1/auth/google');
    expect(captured?.method, 'POST');
    final body = jsonDecode(captured!.body) as Map<String, Object?>;
    expect(body['serverAuthCode'], 'server-code-123');
    expect(body['idToken'], 'id-token-abc');
    expect(body['clientType'], 'android');
    expect(body['deviceName'], 'Pixel 9');

    expect(result.sessionToken, 'hhu_test_session_token');
    expect(result.sessionId, 'sess-1');
    expect(result.user.email, 'alice@example.com');
    expect(result.googleAccessToken, 'ya29.access');
    expect(
      result.grantedScopes,
      const ['https://www.googleapis.com/auth/tasks'],
    );
    expect(
      result.googleAccessTokenExpiresAt.millisecondsSinceEpoch,
      1767003600 * 1000,
    );
  });

  test('fetchGoogleAccessToken sends bearer token and parses cached result',
      () async {
    http.Request? captured;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      httpClient: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'accessToken': 'ya29.cached',
            'expiresAt': 1767007200,
            'grantedScopes': ['https://www.googleapis.com/auth/tasks'],
            'cached': true,
          }),
          200,
        );
      }),
    );

    final result = await client.fetchGoogleAccessToken(
      sessionToken: 'hhu_session_abc',
      scopes: const ['https://www.googleapis.com/auth/tasks'],
    );

    expect(
      captured?.url.toString(),
      'https://api.example.com/v1/auth/google/token',
    );
    expect(captured?.headers['Authorization'], 'Bearer hhu_session_abc');
    expect(result.accessToken, 'ya29.cached');
    expect(result.cached, isTrue);
  });

  test('upgradeScopes and logout send expected payloads', () async {
    final requests = <http.Request>[];
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      httpClient: MockClient((req) async {
        requests.add(req);
        if (req.url.path == '/v1/auth/google/scopes') {
          return http.Response(
            jsonEncode({
              'grantedScopes': [
                'https://www.googleapis.com/auth/calendar',
                'https://www.googleapis.com/auth/tasks',
              ],
              'googleAccessToken': {
                'accessToken': 'ya29.upgraded',
                'expiresAt': 1767009000,
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'ok': true}), 200);
      }),
    );

    final upgraded = await client.upgradeScopes(
      sessionToken: 'hhu_session_abc',
      serverAuthCode: 'inc-code',
    );
    expect(upgraded.googleAccessToken, 'ya29.upgraded');
    expect(upgraded.grantedScopes, hasLength(2));

    await client.logout(
      sessionToken: 'hhu_session_abc',
      revokeGoogle: true,
    );
    final logoutBody = jsonDecode(requests.last.body) as Map<String, Object?>;
    expect(requests.last.url.path, '/v1/auth/logout');
    expect(logoutBody['revokeGoogle'], isTrue);
  });

  test('parses structured error envelopes and network failures', () async {
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      httpClient: MockClient((req) async {
        if (req.url.path == '/v1/auth/google/token') {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'INSUFFICIENT_SCOPE',
                'message': 'Missing scope',
                'details': {
                  'missingScopes': ['https://www.googleapis.com/auth/calendar'],
                },
              },
            }),
            403,
          );
        }
        return http.Response('Bad Gateway', 502);
      }),
    );

    await expectLater(
      () => client.fetchGoogleAccessToken(sessionToken: 'hhu_abc'),
      throwsA(
        isA<BackendAuthException>()
            .having((e) => e.isInsufficientScope, 'isInsufficientScope', isTrue)
            .having((e) => e.missingScopes, 'missingScopes',
                const ['https://www.googleapis.com/auth/calendar']),
      ),
    );

    await expectLater(
      () => client.logout(sessionToken: 'hhu_abc'),
      throwsA(
        isA<BackendAuthException>()
            .having((e) => e.statusCode, 'statusCode', 502)
            .having((e) => e.code, 'code', 'HTTP_502'),
      ),
    );

    final failingClient = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((_) async => throw http.ClientException('offline')),
    );
    await expectLater(
      () => failingClient.fetchGoogleAccessToken(sessionToken: 'hhu_abc'),
      throwsA(
        isA<BackendAuthException>().having((e) => e.code, 'code', 'NETWORK_ERROR'),
      ),
    );
  });

  test('retries transient 503 on idempotent endpoints but succeeds on recovery',
      () async {
    var attempts = 0;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      maxRetries: 2,
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((req) async {
        attempts++;
        if (attempts == 1) {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'accessToken': 'ya29.recovered',
            'expiresAt': 1767007200,
            'grantedScopes': ['https://www.googleapis.com/auth/tasks'],
            'cached': false,
          }),
          200,
        );
      }),
    );

    final result = await client.fetchGoogleAccessToken(
      sessionToken: 'hhu_session_retry',
    );
    expect(attempts, 2);
    expect(result.accessToken, 'ya29.recovered');
  });

  test('does not retry non-idempotent authenticateWithGoogle on 503', () async {
    var attempts = 0;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      maxRetries: 2,
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((_) async {
        attempts++;
        return http.Response('Service Unavailable', 503);
      }),
    );

    await expectLater(
      () => client.authenticateWithGoogle(serverAuthCode: 'code-once'),
      throwsA(
        isA<BackendAuthException>().having((e) => e.statusCode, 'statusCode', 503),
      ),
    );
    expect(attempts, 1);
  });

  test('getMe, listSessions, and revokeSession interact with backend endpoints',
      () async {
    final requests = <http.Request>[];
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((req) async {
        requests.add(req);
        if (req.method == 'GET' && req.url.path == '/v1/auth/me') {
          return http.Response(
            jsonEncode({
              'user': {
                'id': 'google-sub-1',
                'email': 'alice@example.com',
                'displayName': 'Alice',
              },
              'session': {
                'id': 'sess-current',
                'clientType': 'android',
                'deviceName': 'Pixel 9',
                'createdAt': 1767000000,
                'lastUsedAt': 1767001000,
                'expiresAt': 1774000000,
                'isCurrent': true,
              },
              'grantedScopes': ['https://www.googleapis.com/auth/tasks'],
              'hasGoogleConnection': true,
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path == '/v1/auth/sessions') {
          return http.Response(
            jsonEncode({
              'sessions': [
                {
                  'id': 'sess-current',
                  'clientType': 'android',
                  'deviceName': 'Pixel 9',
                  'createdAt': 1767000000,
                  'lastUsedAt': 1767001000,
                  'expiresAt': 1774000000,
                  'isCurrent': true,
                },
                {
                  'id': 'sess-other',
                  'clientType': 'cli',
                  'deviceName': null,
                  'createdAt': 1767000000,
                  'lastUsedAt': 1767000500,
                  'expiresAt': 1774000000,
                  'isCurrent': false,
                },
              ],
            }),
            200,
          );
        }
        if (req.method == 'DELETE' &&
            req.url.path == '/v1/auth/sessions/sess-other') {
          return http.Response(jsonEncode({'revoked': true}), 200);
        }
        return http.Response('not found', 404);
      }),
    );

    final me = await client.getMe(sessionToken: 'hhu_abc');
    expect(me.user.email, 'alice@example.com');
    expect(me.session.isCurrent, isTrue);
    expect(me.hasGoogleConnection, isTrue);

    final sessions = await client.listSessions(sessionToken: 'hhu_abc');
    expect(sessions, hasLength(2));
    expect(sessions[0].displayLabel, 'Pixel 9');
    expect(sessions[1].displayLabel, 'CLI Client');

    await client.revokeSession(
      sessionToken: 'hhu_abc',
      sessionId: 'sess-other',
    );
    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/v1/auth/sessions/sess-other');
  });

  test('downloadWorkspaceBackup and restoreWorkspaceBackup call workspace endpoints',
      () async {
    final requests = <http.Request>[];
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((req) async {
        requests.add(req);
        if (req.method == 'GET' && req.url.path == '/v1/backups/workspace') {
          return http.Response(
            jsonEncode({
              'version': 1,
              'taskLists': [
                {'id': 'l1', 'title': 'Work'},
              ],
              'tasks': [
                {'id': 't1', 'taskListId': 'l1', 'title': 'Ship feature'},
              ],
              'calendars': [],
              'calendarEvents': [],
            }),
            200,
          );
        }
        if (req.method == 'POST' &&
            req.url.path == '/v1/backups/workspace/restore') {
          return http.Response(
            jsonEncode({
              'ok': true,
              'restored': {
                'taskLists': 1,
                'tasks': 1,
                'calendars': 0,
                'calendarEvents': 0,
              },
            }),
            200,
          );
        }
        return http.Response('not found', 404);
      }),
    );

    final exported = await client.downloadWorkspaceBackup(
      sessionToken: 'hhu_ws_token',
    );
    expect(requests.first.method, 'GET');
    expect(requests.first.url.path, '/v1/backups/workspace');
    expect(requests.first.headers['Authorization'], 'Bearer hhu_ws_token');
    expect(exported['version'], 1);
    expect(exported['taskLists'], hasLength(1));

    final restoreRes = await client.restoreWorkspaceBackup(
      sessionToken: 'hhu_ws_token',
      workspace: exported,
    );
    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/v1/backups/workspace/restore');
    expect(requests.last.headers['Authorization'], 'Bearer hhu_ws_token');
    final body = jsonDecode(requests.last.body) as Map<String, Object?>;
    expect(body['taskLists'], hasLength(1));
    expect(body['tasks'], hasLength(1));
    expect(restoreRes['ok'], isTrue);
  });

  test('restoreWorkspaceBackup does not retry non-idempotent 503', () async {
    var attempts = 0;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      maxRetries: 2,
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((_) async {
        attempts++;
        return http.Response('Service Unavailable', 503);
      }),
    );

    await expectLater(
      () => client.restoreWorkspaceBackup(
        sessionToken: 'hhu_ws_token',
        workspace: const {'taskLists': [], 'tasks': []},
      ),
      throwsA(
        isA<BackendAuthException>().having((e) => e.statusCode, 'statusCode', 503),
      ),
    );
    expect(attempts, 1);
  });

  test('uploadBackup forwards payloadJson containing workspace field', () async {
    http.Request? captured;
    final client = BackendAuthClient(
      baseUrl: 'https://api.example.com',
      retryBaseDelay: Duration.zero,
      httpClient: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'backup': {
              'version': 3,
              'notesCount': 0,
              'focusSessionsCount': 0,
              'habitsCount': 0,
              'journalsCount': 0,
              'sizeBytes': 128,
              'sha256': 'abc123',
              'updatedAt': 1767000000,
            },
          }),
          200,
        );
      }),
    );

    final payloadJson = jsonEncode({
      'app': 'hihuu',
      'version': 3,
      'notes': [],
      'focusSessions': [],
      'workspace': {
        'taskLists': [
          {'id': 'l1', 'title': 'Work'},
        ],
        'tasks': [],
      },
    });

    final meta = await client.uploadBackup(
      sessionToken: 'hhu_upload_token',
      payloadJson: payloadJson,
      version: 3,
      notesCount: 0,
      focusSessionsCount: 0,
    );

    expect(captured?.method, 'PUT');
    expect(captured?.url.path, '/v1/backups');
    expect(captured?.headers['Authorization'], 'Bearer hhu_upload_token');
    final outer = jsonDecode(captured!.body) as Map<String, Object?>;
    expect(outer['version'], 3);
    final inner = jsonDecode(outer['payload']! as String) as Map<String, Object?>;
    expect(inner['workspace'], isA<Map<String, Object?>>());
    expect((inner['workspace']! as Map)['taskLists'], hasLength(1));
    expect(meta.version, 3);
  });
}
