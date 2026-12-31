import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/backend_auth_client.dart';
import 'package:hihuu/services/backend_integrations_client.dart';
import 'package:hihuu/services/secure_token_store.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('listIntegrations throws StateError when no session token exists',
      () async {
    final client = BackendIntegrationsClient(
      baseUrl: 'https://api.example.com',
      tokenStore: InMemorySecureTokenStore(),
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    expect(
      client.listIntegrations(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'Belum login ke Hihuu backend.',
        ),
      ),
    );
  });

  test('listIntegrations throws BackendAuthException on HTTP 401', () async {
    final client = BackendIntegrationsClient(
      baseUrl: 'https://api.example.com',
      tokenStore: InMemorySecureTokenStore(initialToken: 'hhu_expired'),
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'UNAUTHORIZED', 'message': 'Session expired.'},
          }),
          401,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    expect(
      client.listIntegrations(),
      throwsA(
        isA<BackendAuthException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.code, 'code', 'UNAUTHORIZED')
            .having((e) => e.message, 'message', 'Session expired.'),
      ),
    );
  });

  test('setEnabled throws BackendAuthException on HTTP 401', () async {
    final client = BackendIntegrationsClient(
      baseUrl: 'https://api.example.com',
      tokenStore: InMemorySecureTokenStore(initialToken: 'hhu_expired'),
      httpClient: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'error': {'code': 'UNAUTHORIZED', 'message': 'Invalid session.'},
          }),
          401,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    expect(
      client.setEnabled('google_tasks', true),
      throwsA(
        isA<BackendAuthException>()
            .having((e) => e.statusCode, 'statusCode', 401)
            .having((e) => e.code, 'code', 'UNAUTHORIZED'),
      ),
    );
  });

  test('listIntegrations parses integrations response with bearer token',
      () async {
    http.Request? captured;
    final client = BackendIntegrationsClient(
      baseUrl: 'https://api.example.com/',
      tokenStore: InMemorySecureTokenStore(initialToken: 'hhu_valid'),
      httpClient: MockClient((req) async {
        captured = req;
        return http.Response(
          jsonEncode({
            'integrations': [
              {
                'provider': 'google_tasks',
                'enabled': true,
                'lastSyncedAt': 1767003600,
              },
              {
                'provider': 'google_calendar',
                'enabled': false,
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final list = await client.listIntegrations();

    expect(captured?.url.toString(), 'https://api.example.com/v1/integrations');
    expect(captured?.headers['Authorization'], 'Bearer hhu_valid');
    expect(list, hasLength(2));
    expect(list.first.provider, 'google_tasks');
    expect(list.first.enabled, isTrue);
    expect(list.last.provider, 'google_calendar');
    expect(list.last.enabled, isFalse);
  });
}
