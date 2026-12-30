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

      final unknownEvt =
          RealtimeSyncEvent.fromJson(const {'type': 'future.event'});
      expect(unknownEvt.type, RealtimeEventType.unknown);
    });
  });
}
