import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/services/realtime_sync_service.dart';

void main() {
  group('RealtimeSyncService', () {
    test('builds wss:// URI from https:// base URL', () {
      final uri = RealtimeSyncService.buildWebSocketUri('https://api.hihuu.app/');
      expect(uri.toString(), 'wss://api.hihuu.app/v1/realtime');
    });

    test('builds ws:// URI from http:// localhost URL', () {
      final uri = RealtimeSyncService.buildWebSocketUri('http://127.0.0.1:8787');
      expect(uri.toString(), 'ws://127.0.0.1:8787/v1/realtime');
    });

    test('parses realtime event envelopes cleanly', () {
      final tasksEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'tasks.updated',
        'version': 1,
        'ts': 1767000000,
        'data': {'taskListId': 'list-1', 'action': 'created'},
      });
      expect(tasksEvt.type, RealtimeEventType.tasksUpdated);
      expect(tasksEvt.ts, 1767000000);
      expect(tasksEvt.data['taskListId'], 'list-1');

      final calEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'calendar.updated',
        'version': 1,
        'ts': 1767000001,
        'data': {'calendarId': 'primary'},
      });
      expect(calEvt.type, RealtimeEventType.calendarUpdated);
      expect(calEvt.data['calendarId'], 'primary');

      final notesEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'notes.updated',
        'version': 1,
        'ts': 1767000002,
        'data': {'action': 'updated', 'id': 'note-1', 'version': 2},
      });
      expect(notesEvt.type, RealtimeEventType.notesUpdated);
      expect(notesEvt.data['action'], 'updated');

      final journalsEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'journals.updated',
        'version': 1,
        'ts': 1767000003,
        'data': {'action': 'created', 'id': 'j-1', 'dateKey': '2026-12-30'},
      });
      expect(journalsEvt.type, RealtimeEventType.journalsUpdated);
      expect(journalsEvt.data['dateKey'], '2026-12-30');

      final habitsEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'habits.updated',
        'version': 1,
        'ts': 1767000004,
        'data': {'action': 'log_created', 'id': 'hab-1_2026-12-30'},
      });
      expect(habitsEvt.type, RealtimeEventType.habitsUpdated);
      expect(habitsEvt.data['action'], 'log_created');

      final focusEvt = RealtimeSyncEvent.fromJson(const {
        'type': 'focus.updated',
        'version': 1,
        'ts': 1767000005,
        'data': {'action': 'created', 'id': 'focus-1', 'sessionVersion': 1},
      });
      expect(focusEvt.type, RealtimeEventType.focusUpdated);
      expect(focusEvt.data['action'], 'created');

      final unknownEvt =
          RealtimeSyncEvent.fromJson(const {'type': 'future.event'});
      expect(unknownEvt.type, RealtimeEventType.unknown);
    });
  });
}
