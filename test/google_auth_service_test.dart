import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:hihuu/services/backend_auth_client.dart';
import 'package:hihuu/services/google_auth_service.dart';
import 'package:hihuu/services/secure_token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _FakeGoogleSignInPlatform extends GoogleSignInPlatform {
  final StreamController<AuthenticationEvent> _events =
      StreamController<AuthenticationEvent>.broadcast();

  int initCalls = 0;
  int lightweightAuthCalls = 0;
  int authenticateCalls = 0;
  int signOutCalls = 0;
  int disconnectCalls = 0;
  final List<ClientAuthorizationTokensForScopesParameters> tokenRequests = [];
  final List<ServerAuthorizationTokensForScopesParameters> serverTokenRequests =
      [];

  AuthenticationResults? Function(AuthenticateParameters params)? onAuthenticate;
  ClientAuthorizationTokenData? Function(
    ClientAuthorizationTokensForScopesParameters params,
  )? onTokenRequest;
  ServerAuthorizationTokenData? Function(
    ServerAuthorizationTokensForScopesParameters params,
  )? onServerTokenRequest;

  @override
  Future<void> init(InitParameters params) async {
    initCalls++;
  }

  @override
  Future<AuthenticationResults?>? attemptLightweightAuthentication(
    AttemptLightweightAuthenticationParameters params,
  ) {
    lightweightAuthCalls++;
    return Future.value(null);
  }

  @override
  bool supportsAuthenticate() => true;

  @override
  bool authorizationRequiresUserInteraction() => false;

  @override
  Future<AuthenticationResults> authenticate(
    AuthenticateParameters params,
  ) async {
    authenticateCalls++;
    final handler = onAuthenticate;
    if (handler != null) {
      final result = handler(params);
      if (result != null) return result;
    }
    throw UnimplementedError('authenticate should not be called in these tests');
  }

  @override
  Future<void> signOut(SignOutParams params) async {
    signOutCalls++;
  }

  @override
  Future<void> disconnect(DisconnectParams params) async {
    disconnectCalls++;
  }

  @override
  Stream<AuthenticationEvent>? get authenticationEvents => _events.stream;

  @override
  Future<ClientAuthorizationTokenData?> clientAuthorizationTokensForScopes(
    ClientAuthorizationTokensForScopesParameters params,
  ) async {
    tokenRequests.add(params);
    return onTokenRequest?.call(params);
  }

  @override
  Future<ServerAuthorizationTokenData?> serverAuthorizationTokensForScopes(
    ServerAuthorizationTokensForScopesParameters params,
  ) async {
    serverTokenRequests.add(params);
    return onServerTokenRequest?.call(params);
  }

  @override
  Future<void> clearAuthorizationToken(
    ClearAuthorizationTokenParams params,
  ) async {}

  Future<void> dispose() => _events.close();
}

void main() {
  late _FakeGoogleSignInPlatform fakePlatform;
  late GoogleAuthService authService;

  setUp(() {
    GoogleAuthService.resetStaticStateForTesting();
    fakePlatform = _FakeGoogleSignInPlatform();
    GoogleSignInPlatform.instance = fakePlatform;
    authService = GoogleAuthService();
  });

  tearDown(() async {
    GoogleAuthService.resetStaticStateForTesting();
    await fakePlatform.dispose();
  });

  test(
    'cold-start silent getAuthorizationHeaders uses session hint and never calls attemptLightweightAuthentication',
    () async {
      authService.setSessionHint(userId: 'user-1', email: 'user@example.com');
      fakePlatform.onTokenRequest = (params) {
        if (!params.request.promptIfUnauthorized) {
          return const ClientAuthorizationTokenData(accessToken: 'tok-silent');
        }
        return null;
      };

      final headers = await authService.getAuthorizationHeaders(
        const [GoogleAuthService.tasksScope],
        promptIfNecessary: false,
      );

      expect(headers, {
        'Authorization': 'Bearer tok-silent',
        'X-Goog-AuthUser': '0',
      });
      expect(fakePlatform.lightweightAuthCalls, 0);
      expect(fakePlatform.authenticateCalls, 0);
      expect(fakePlatform.tokenRequests, hasLength(1));
      final req = fakePlatform.tokenRequests.single.request;
      expect(req.userId, 'user-1');
      expect(req.email, 'user@example.com');
      expect(req.scopes, const [GoogleAuthService.tasksScope]);
      expect(req.promptIfUnauthorized, isFalse);
    },
  );

  test(
    'when silent token fetch returns null and promptIfNecessary is false, returns null and createAuthClient throws StateError mentioning scopes',
    () async {
      authService.setSessionHint(userId: 'user-1', email: 'user@example.com');
      fakePlatform.onTokenRequest = (_) => null;

      final headers = await authService.getAuthorizationHeaders(
        const [GoogleAuthService.calendarScope],
        promptIfNecessary: false,
      );
      expect(headers, isNull);
      expect(fakePlatform.lightweightAuthCalls, 0);
      expect(fakePlatform.tokenRequests, hasLength(1));
      expect(fakePlatform.tokenRequests.single.request.promptIfUnauthorized, isFalse);

      final client = GoogleAuthClient(
        () async {
          final resolved = await authService.getAuthorizationHeaders(
            const [GoogleAuthService.calendarScope],
            promptIfNecessary: false,
          );
          if (resolved == null) {
            throw StateError(
              'Missing Google authorization for requested scopes. Please sign in again.',
            );
          }
          return resolved;
        },
        MockClient((_) async => http.Response('ok', 200)),
      );
      addTearDown(client.close);

      await expectLater(
        () => client.get(Uri.parse('https://example.com/calendar')),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('scopes'),
          ),
        ),
      );

      final authClient = authService.createAuthClient(
        scopes: const [GoogleAuthService.calendarScope],
        promptIfNecessary: false,
      );
      addTearDown(authClient.close);

      await expectLater(
        () => authClient.get(Uri.parse('https://example.com/calendar')),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('scopes'),
          ),
        ),
      );
      expect(fakePlatform.lightweightAuthCalls, 0);
      expect(
        fakePlatform.tokenRequests.every((r) => !r.request.promptIfUnauthorized),
        isTrue,
      );
    },
  );

  test(
    'when silent token fetch returns null and promptIfNecessary is true, retries with promptIfUnauthorized true without attemptLightweightAuthentication',
    () async {
      authService.setSessionHint(userId: 'user-1', email: 'user@example.com');
      fakePlatform.onTokenRequest = (params) {
        if (params.request.promptIfUnauthorized) {
          return const ClientAuthorizationTokenData(accessToken: 'tok-prompt');
        }
        return null;
      };

      final headers = await authService.getAuthorizationHeaders(
        const [GoogleAuthService.tasksScope],
        promptIfNecessary: true,
      );

      expect(headers, {
        'Authorization': 'Bearer tok-prompt',
        'X-Goog-AuthUser': '0',
      });
      expect(fakePlatform.lightweightAuthCalls, 0);
      expect(fakePlatform.authenticateCalls, 0);
      expect(fakePlatform.tokenRequests, hasLength(2));
      expect(fakePlatform.tokenRequests[0].request.promptIfUnauthorized, isFalse);
      expect(fakePlatform.tokenRequests[1].request.promptIfUnauthorized, isTrue);
    },
  );

  test(
    'requestCalendarScope works on cold start with only session hint set',
    () async {
      authService.setSessionHint(userId: 'user-1', email: 'user@example.com');
      fakePlatform.onTokenRequest = (params) {
        if (params.request.promptIfUnauthorized &&
            params.request.scopes.contains(GoogleAuthService.calendarScope)) {
          return const ClientAuthorizationTokenData(accessToken: 'tok-cal');
        }
        return null;
      };

      final granted = await authService.requestCalendarScope();

      expect(granted, isTrue);
      expect(fakePlatform.lightweightAuthCalls, 0);
      expect(fakePlatform.authenticateCalls, 0);
      expect(fakePlatform.tokenRequests, hasLength(2));
      expect(
        fakePlatform.tokenRequests.last.request.scopes,
        const [GoogleAuthService.calendarScope],
      );
      expect(fakePlatform.tokenRequests.last.request.promptIfUnauthorized, isTrue);
    },
  );

  test(
    'signOut clears session hint so subsequent getAuthorizationHeaders returns null',
    () async {
      authService.setSessionHint(userId: 'user-1', email: 'user@example.com');
      fakePlatform.onTokenRequest = (_) =>
          const ClientAuthorizationTokenData(accessToken: 'tok-should-not-use');

      await authService.signOut();
      final headers = await authService.getAuthorizationHeaders(
        const [GoogleAuthService.tasksScope],
        promptIfNecessary: false,
      );

      expect(fakePlatform.signOutCalls, 1);
      expect(headers, isNull);
      expect(fakePlatform.tokenRequests, isEmpty);
      expect(fakePlatform.lightweightAuthCalls, 0);
    },
  );

  group('backend Token Broker mode', () {
    const baseEpoch = 1767000000;

    test(
      'signIn exchanges serverAuthCode with backend, stores session token, and serves cached headers',
      () async {
        final now = DateTime.fromMillisecondsSinceEpoch(baseEpoch * 1000, isUtc: true);
        final tokenStore = InMemorySecureTokenStore();
        var backendCalls = 0;

        final backendClient = BackendAuthClient(
          baseUrl: 'https://broker.example.com',
          httpClient: MockClient((req) async {
            backendCalls++;
            expect(req.url.path, '/v1/auth/google');
            final payload = jsonDecode(req.body) as Map<String, Object?>;
            expect(payload['serverAuthCode'], 'srv-code-1');
            expect(payload['idToken'], 'id-tok-1');
            return http.Response(
              jsonEncode({
                'sessionToken': 'hhu_persisted_session',
                'session': {'id': 'sess-1'},
                'user': {
                  'id': 'user-1',
                  'email': 'alice@example.com',
                  'displayName': 'Alice',
                },
                'grantedScopes': [
                  GoogleAuthService.tasksScope,
                  GoogleAuthService.calendarScope,
                ],
                'googleAccessToken': {
                  'accessToken': 'ya29.from-login',
                  'expiresAt': baseEpoch + 3600,
                },
              }),
              200,
            );
          }),
        );

        final service = GoogleAuthService(
          backendClient: backendClient,
          tokenStore: tokenStore,
          nowFn: () => now,
        );

        fakePlatform.onAuthenticate = (_) => const AuthenticationResults(
              user: GoogleSignInUserData(
                id: 'user-1',
                email: 'alice@example.com',
                displayName: 'Alice',
              ),
              authenticationTokens: AuthenticationTokenData(
                idToken: 'id-tok-1',
              ),
            );
        fakePlatform.onServerTokenRequest = (_) =>
            const ServerAuthorizationTokenData(serverAuthCode: 'srv-code-1');

        final account = await service.signIn();
        expect(account?.email, 'alice@example.com');
        expect(await tokenStore.readSessionToken(), 'hhu_persisted_session');
        expect(backendCalls, 1);

        // Next header lookup should hit the in-memory cache with 0 backend calls.
        final headers = await service.getAuthorizationHeaders(
          const [GoogleAuthService.tasksScope],
        );
        expect(headers, {'Authorization': 'Bearer ya29.from-login'});
        expect(backendCalls, 1);
        expect(fakePlatform.lightweightAuthCalls, 0);
      },
    );

    test(
      'cold-start fetches token from backend, deduplicates concurrent calls, and refreshes near expiry',
      () async {
        var now = DateTime.fromMillisecondsSinceEpoch(baseEpoch * 1000, isUtc: true);
        final tokenStore = InMemorySecureTokenStore(
          initialToken: 'hhu_cold_start_session',
        );
        var tokenFetchCalls = 0;

        final backendClient = BackendAuthClient(
          baseUrl: 'https://broker.example.com',
          httpClient: MockClient((req) async {
            tokenFetchCalls++;
            await Future<void>.delayed(const Duration(milliseconds: 10));
            return http.Response(
              jsonEncode({
                'accessToken': 'ya29.tok-$tokenFetchCalls',
                'expiresAt': (now.millisecondsSinceEpoch ~/ 1000) + 3600,
                'grantedScopes': [GoogleAuthService.tasksScope],
                'cached': tokenFetchCalls > 1,
              }),
              200,
            );
          }),
        );

        final service = GoogleAuthService(
          backendClient: backendClient,
          tokenStore: tokenStore,
          nowFn: () => now,
        );

        final results = await Future.wait([
          service.getAuthorizationHeaders(const [GoogleAuthService.tasksScope]),
          service.getAuthorizationHeaders(const [GoogleAuthService.tasksScope]),
        ]);

        expect(tokenFetchCalls, 1);
        expect(results[0], {'Authorization': 'Bearer ya29.tok-1'});
        expect(results[1], {'Authorization': 'Bearer ya29.tok-1'});
        expect(fakePlatform.lightweightAuthCalls, 0);
        expect(fakePlatform.tokenRequests, isEmpty);

        // Advance clock inside the 90-second refresh buffer -> triggers fresh fetch.
        now = now.add(const Duration(seconds: 3550));
        final refreshed = await service.getAuthorizationHeaders(
          const [GoogleAuthService.tasksScope],
        );
        expect(tokenFetchCalls, 2);
        expect(refreshed, {'Authorization': 'Bearer ya29.tok-2'});
      },
    );

    test(
      'INSUFFICIENT_SCOPE returns null silently and requestCalendarScope upgrades via backend',
      () async {
        final now = DateTime.fromMillisecondsSinceEpoch(baseEpoch * 1000, isUtc: true);
        final tokenStore = InMemorySecureTokenStore(
          initialToken: 'hhu_session_upgrade',
        );

        final backendClient = BackendAuthClient(
          baseUrl: 'https://broker.example.com',
          httpClient: MockClient((req) async {
            if (req.url.path == '/v1/auth/google/token') {
              return http.Response(
                jsonEncode({
                  'error': {
                    'code': 'INSUFFICIENT_SCOPE',
                    'message': 'Missing calendar scope',
                    'details': {
                      'missingScopes': [GoogleAuthService.calendarScope],
                    },
                  },
                }),
                403,
              );
            }
            if (req.url.path == '/v1/auth/google/scopes') {
              final body = jsonDecode(req.body) as Map<String, Object?>;
              expect(body['serverAuthCode'], 'inc-calendar-code');
              return http.Response(
                jsonEncode({
                  'grantedScopes': [
                    GoogleAuthService.tasksScope,
                    GoogleAuthService.calendarScope,
                  ],
                  'googleAccessToken': {
                    'accessToken': 'ya29.calendar-upgraded',
                    'expiresAt': baseEpoch + 3600,
                  },
                }),
                200,
              );
            }
            return http.Response('not found', 404);
          }),
        );

        final service = GoogleAuthService(
          backendClient: backendClient,
          tokenStore: tokenStore,
          nowFn: () => now,
        )..setSessionHint(userId: 'user-1', email: 'alice@example.com');

        // Silent call returns null & createAuthClient throws mentioning scopes
        expect(
          await service.getAuthorizationHeaders(
            const [GoogleAuthService.calendarScope],
            promptIfNecessary: false,
          ),
          isNull,
        );

        final client = service.createAuthClient(
          scopes: const [GoogleAuthService.calendarScope],
        );
        addTearDown(client.close);
        await expectLater(
          () => client.get(Uri.parse('https://example.com/calendar')),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('scopes'),
            ),
          ),
        );

        // Cold-start interactive upgrade uses serverAuthorizationTokensForScopes
        fakePlatform.onServerTokenRequest = (_) =>
            const ServerAuthorizationTokenData(
              serverAuthCode: 'inc-calendar-code',
            );
        final granted = await service.requestCalendarScope();
        expect(granted, isTrue);
        expect(fakePlatform.serverTokenRequests, hasLength(1));
        expect(
          service.grantedScopes,
          contains(GoogleAuthService.calendarScope),
        );
      },
    );

    test(
      'GOOGLE_REAUTH_REQUIRED clears stored token and emits needsReauth event',
      () async {
        final tokenStore = InMemorySecureTokenStore(initialToken: 'hhu_expired');
        final backendClient = BackendAuthClient(
          baseUrl: 'https://broker.example.com',
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'error': {
                  'code': 'GOOGLE_REAUTH_REQUIRED',
                  'message': 'Refresh token revoked.',
                },
              }),
              401,
            ),
          ),
        );

        final service = GoogleAuthService(
          backendClient: backendClient,
          tokenStore: tokenStore,
        );
        final events = <bool>[];
        final sub = service.onReauthRequiredChanged.listen(events.add);
        addTearDown(sub.cancel);

        final headers = await service.getAuthorizationHeaders(
          const [GoogleAuthService.tasksScope],
        );
        await Future<void>.delayed(Duration.zero);

        expect(headers, isNull);
        expect(await tokenStore.readSessionToken(), isNull);
        expect(service.needsReauth, isTrue);
        expect(events, [true]);
      },
    );

    test('signOut and disconnect call backend logout with appropriate flags',
        () async {
      final logoutPayloads = <Map<String, Object?>>[];
      final tokenStore = InMemorySecureTokenStore(initialToken: 'hhu_active');

      final backendClient = BackendAuthClient(
        baseUrl: 'https://broker.example.com',
        httpClient: MockClient((req) async {
          if (req.url.path == '/v1/auth/logout') {
            logoutPayloads.add(
              jsonDecode(req.body) as Map<String, Object?>,
            );
          }
          return http.Response(jsonEncode({'ok': true}), 200);
        }),
      );

      final service = GoogleAuthService(
        backendClient: backendClient,
        tokenStore: tokenStore,
      );

      await service.signOut();
      expect(await tokenStore.readSessionToken(), isNull);
      expect(fakePlatform.signOutCalls, 1);
      expect(logoutPayloads.last.containsKey('revokeGoogle'), isFalse);

      await tokenStore.writeSessionToken('hhu_active_2');
      await service.disconnect();
      expect(await tokenStore.readSessionToken(), isNull);
      expect(fakePlatform.disconnectCalls, 1);
      expect(logoutPayloads.last['revokeGoogle'], isTrue);
    });
  });
}
