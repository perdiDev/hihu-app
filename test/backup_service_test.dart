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

  test('parseAndValidateBackupJson parses valid v2 backup with habits', () {
    final raw = jsonEncode({
      'app': 'hihuu',
      'version': 2,
      'exportedAt': '2026-12-29T09:00:00.000Z',
      'notes': [],
      'focusSessions': [],
      'habits': [
        {
          'id': 'hab-1',
          'user_id': 'old-user',
          'title': 'Drink water',
          'description': '8 glasses',
          'icon_key': 'water',
          'color_hex': '#4F7CAC',
          'frequency': 'daily',
          'target_days_json': '[1,2,3,4,5,6,7]',
          'target_count': 8,
          'is_archived': 0,
          'sort_order': 0,
          'created_at': '2026-12-29T08:00:00.000Z',
          'updated_at': '2026-12-29T08:30:00.000Z',
        },
      ],
      'habitLogs': [
        {
          'id': 'hab-1_2026-12-29',
          'habit_id': 'hab-1',
          'user_id': 'old-user',
          'date_key': '2026-12-29',
          'completed_count': 5,
          'is_completed': 0,
          'note': '',
        },
      ],
    });

    final parsed = BackupService.parseAndValidateBackupJson('user-new', raw);
    expect(parsed.version, 2);
    expect(parsed.habits, hasLength(1));
    expect(parsed.habits.first.userId, 'user-new');
    expect(parsed.habits.first.targetCount, 8);
    expect(parsed.habitLogs, hasLength(1));
    expect(parsed.habitLogs.first.userId, 'user-new');
    expect(parsed.habitLogs.first.completedCount, 5);
  });

  test('parseAndValidateBackupJson preserves workspace field when present', () {
    final raw = jsonEncode({
      'app': 'hihuu',
      'version': 3,
      'exportedAt': '2026-12-30T09:00:00.000Z',
      'notes': [],
      'focusSessions': [],
      'workspace': {
        'version': 1,
        'taskLists': [
          {'id': 'l1', 'title': 'Work'},
        ],
        'tasks': [
          {'id': 't1', 'taskListId': 'l1', 'title': 'Review PR'},
        ],
        'calendars': [],
        'calendarEvents': [],
      },
    });

    final parsed = BackupService.parseAndValidateBackupJson('user-new', raw);
    expect(parsed.version, 3);
    expect(parsed.workspace, isNotNull);
    expect(parsed.workspace!['version'], 1);
    expect(parsed.workspace!['taskLists'], hasLength(1));
    expect(parsed.workspace!['tasks'], hasLength(1));

    final rawWithoutWorkspace = jsonEncode({
      'app': 'hihuu',
      'version': 3,
      'notes': [],
      'focusSessions': [],
    });
    final parsedWithout = BackupService.parseAndValidateBackupJson(
      'user-new',
      rawWithoutWorkspace,
    );
    expect(parsedWithout.workspace, isNull);
  });
}
