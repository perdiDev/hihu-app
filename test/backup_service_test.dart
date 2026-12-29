import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/backup_service.dart';

void main() {
  test('parseAndValidateBackupJson parses valid v1 backup payload', () {
    final raw = jsonEncode({
      'app': 'hihuu',
      'version': 1,
      'exportedAt': '2026-12-29T09:00:00.000Z',
      'notes': [
        {
          'id': 'note-1',
          'user_id': 'old-user',
          'title': 'Belanja',
          'content': 'Kopi dan susu',
          'checklist_json': '[]',
          'tags_json': '["rumah"]',
          'color': 'none',
          'is_pinned': 0,
          'is_archived': 0,
          'is_trashed': 0,
          'created_at': '2026-12-29T08:00:00.000Z',
          'updated_at': '2026-12-29T08:30:00.000Z',
        },
      ],
      'focusSessions': [
        {
          'id': 'sess-1',
          'user_id': 'old-user',
          'duration_minutes': 25,
          'mode': 'focus',
          'completed_at': '2026-12-29T08:45:00.000Z',
        },
      ],
    });

    final parsed = BackupService.parseAndValidateBackupJson('user-new', raw);
    expect(parsed.version, 1);
    expect(parsed.notes, hasLength(1));
    expect(parsed.notes.first.id, 'note-1');
    expect(parsed.focusSessions, hasLength(1));
    expect(parsed.focusSessions.first.userId, 'user-new');
    expect(parsed.focusSessions.first.durationMinutes, 25);
  });

  test('parseAndValidateBackupJson rejects invalid JSON, wrong app, and future version',
      () {
    expect(
      () => BackupService.parseAndValidateBackupJson('u1', '{not json'),
      throwsA(isA<FormatException>()),
    );

    expect(
      () => BackupService.parseAndValidateBackupJson(
        'u1',
        jsonEncode({'app': 'other-app', 'version': 1}),
      ),
      throwsA(isA<FormatException>()),
    );

    expect(
      () => BackupService.parseAndValidateBackupJson(
        'u1',
        jsonEncode({'app': 'hihuu', 'version': 99}),
      ),
      throwsA(isA<FormatException>()),
    );

    expect(
      () => BackupService.parseAndValidateBackupJson(
        'u1',
        jsonEncode({
          'app': 'hihuu',
          'version': 1,
          'notes': [
            {'title': 'missing id'},
          ],
        }),
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
