import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hihuu/services/backend_auth_client.dart';

void main() {
  test('Cloudflare Worker backup API methods handle meta, upload, download, delete',
      () async {
    final recordedRequests = <http.Request>[];
    final mockClient = MockClient((request) async {
      recordedRequests.add(request);
      expect(request.headers['Authorization'], 'Bearer hhu_test_token');

      if (request.method == 'GET' && request.url.path == '/v1/backups/meta') {
        return http.Response(
          jsonEncode({
            'exists': true,
            'backup': {
              'version': 1,
              'notesCount': 3,
              'focusSessionsCount': 5,
              'sizeBytes': 2048,
              'sha256': 'abc123',
              'updatedAt': 1767000000,
            },
          }),
          200,
        );
      }

      if (request.method == 'PUT' && request.url.path == '/v1/backups') {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(body['version'], 1);
        expect(body['notesCount'], 3);
        expect(body['focusSessionsCount'], 5);
        return http.Response(
          jsonEncode({
            'ok': true,
            'backup': {
              'version': 1,
              'notesCount': 3,
              'focusSessionsCount': 5,
              'sizeBytes': 2048,
              'sha256': 'def456',
              'updatedAt': 1767000060,
            },
          }),
          200,
        );
      }

      if (request.method == 'GET' && request.url.path == '/v1/backups') {
        return http.Response(
          jsonEncode({
            'version': 1,
            'notesCount': 3,
            'focusSessionsCount': 5,
            'sizeBytes': 2048,
            'sha256': 'def456',
            'updatedAt': 1767000060,
            'payload': '{"app":"hihuu","version":1,"notes":[]}',
          }),
          200,
        );
      }

      if (request.method == 'DELETE' && request.url.path == '/v1/backups') {
        return http.Response(
          jsonEncode({'ok': true, 'deleted': true}),
          200,
        );
      }

      return http.Response('Not found', 404);
    });

    final client = BackendAuthClient(
      baseUrl: 'https://hihuu.example.workers.dev/',
      httpClient: mockClient,
    );

    final meta = await client.getBackupMetadata(sessionToken: 'hhu_test_token');
    expect(meta, isNotNull);
    expect(meta!.notesCount, 3);
    expect(meta.focusSessionsCount, 5);
    expect(meta.formattedSize, '2.0 KB');

    final uploaded = await client.uploadBackup(
      sessionToken: 'hhu_test_token',
      payloadJson: '{"app":"hihuu","version":1,"notes":[]}',
      notesCount: 3,
      focusSessionsCount: 5,
    );
    expect(uploaded.sha256, 'def456');

    final downloaded =
        await client.downloadBackup(sessionToken: 'hhu_test_token');
    expect(downloaded.payload, '{"app":"hihuu","version":1,"notes":[]}');
    expect(downloaded.metadata.notesCount, 3);

    final deleted = await client.deleteBackup(sessionToken: 'hhu_test_token');
    expect(deleted, isTrue);

    expect(recordedRequests.length, 4);
  });
}
