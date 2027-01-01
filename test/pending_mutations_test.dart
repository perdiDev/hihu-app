import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:hihuu/models/task_item_model.dart';
import 'package:hihuu/models/task_priority.dart';
import 'package:hihuu/services/app_database.dart';
import 'package:hihuu/services/offline_sync_queue.dart';

void main() {
  group('OfflineSyncQueue helpers', () {
    test('detects retryable network errors', () {
      expect(
        OfflineSyncQueue.isRetryableNetworkError(
          const SocketException('Failed host lookup'),
        ),
        isTrue,
      );
      expect(
        OfflineSyncQueue.isRetryableNetworkError(TimeoutException('timeout')),
        isTrue,
      );
      expect(
        OfflineSyncQueue.isRetryableNetworkError(
          http.ClientException('Connection reset by peer'),
        ),
        isTrue,
      );
      expect(
        OfflineSyncQueue.isRetryableNetworkError(
          StateError('Missing Google authorization'),
        ),
        isFalse,
      );
    });

    test('generates unique UUIDv4 IDs', () {
      final a = OfflineSyncQueue.newUuidV4();
      final b = OfflineSyncQueue.newUuidV4();
      final uuidV4 = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      expect(a, isNot(equals(b)));
      expect(uuidV4.hasMatch(a), isTrue);
      expect(uuidV4.hasMatch(b), isTrue);
    });

    test('generates unique local IDs and identifies them', () {
      final a = OfflineSyncQueue.newLocalTaskId();
      final b = OfflineSyncQueue.newLocalTaskId();
      expect(a, isNot(equals(b)));
      expect(OfflineSyncQueue.isLocalId(a), isTrue);
      expect(OfflineSyncQueue.isLocalId('remote_abc123'), isFalse);
    });

    test('round-trips TaskItemModel serialization', () {
      final completedAt = DateTime(2026, 12, 29, 10, 0);
      final task = TaskItemModel(
        id: 'local_123',
        taskListId: 'list-1',
        title: 'Beli susu',
        notes: 'Full cream',
        priority: TaskPriority.high,
        isCompleted: true,
        due: DateTime(2026, 12, 30),
        dueTime: '09:30',
        isStarred: true,
        remindBeforeMinutes: 30,
        completedAt: completedAt,
      );

      final restored = OfflineSyncQueue.deserializeTask(
        OfflineSyncQueue.serializeTask(task),
      );
      expect(restored.id, task.id);
      expect(restored.taskListId, task.taskListId);
      expect(restored.title, task.title);
      expect(restored.notes, task.notes);
      expect(restored.priority, TaskPriority.high);
      expect(restored.isCompleted, isTrue);
      expect(restored.dueTime, '09:30');
      expect(restored.isStarred, isTrue);
      expect(restored.remindBeforeMinutes, 30);
      expect(restored.completedAt, completedAt);
    });
  });

  group('PendingMutation model', () {
    test('parses database row and decodes payload JSON', () {
      final mutation = PendingMutation.fromMap(<String, Object?>{
        'id': 7,
        'user_id': 'u1',
        'operation': 'toggle',
        'entity_id': 'task-42',
        'task_list_id': 'list-1',
        'payload_json': '{"completed":true}',
        'retry_count': 2,
        'last_error': 'SocketException',
        'created_at': '2026-12-29T10:00:00.000Z',
        'updated_at': '2026-12-29T10:05:00.000Z',
      });

      expect(mutation.id, 7);
      expect(mutation.userId, 'u1');
      expect(mutation.operation, 'toggle');
      expect(mutation.entityId, 'task-42');
      expect(mutation.retryCount, 2);
      expect(mutation.lastError, 'SocketException');
      expect(mutation.decodePayload(), {'completed': true});
    });

    test('remaps only structured entity ID fields without touching text', () {
      const oldId = 'local_42';
      const newId = 'remote_999';
      const rawPayload =
          '{"id":"local_42","parent":"local_42","title":"Ref local_42 note","notes":"Keep local_42_extra","task":{"id":"local_42","parent":"local_42","title":"local_42"}}';

      final remapped = PendingMutation.remapPayloadEntityId(
        rawPayload,
        oldId,
        newId,
      );

      expect(
        remapped,
        '{"id":"remote_999","parent":"remote_999","title":"Ref local_42 note","notes":"Keep local_42_extra","task":{"id":"remote_999","parent":"remote_999","title":"local_42"}}',
      );
    });

    test('diffTaskFields emits only modified fields for per-field LWW', () {
      final base = TaskItemModel(
        id: 't1',
        taskListId: 'l1',
        title: 'Beli susu',
        notes: 'Catatan lama',
        priority: TaskPriority.low,
        isCompleted: false,
        due: DateTime(2027, 1, 2),
        dueTime: '09:00',
      );
      final edited = base.copyWith(
        title: 'Beli susu oat',
      );

      final diff = OfflineSyncQueue.diffTaskFields(base, edited);
      expect(diff, {'title': 'Beli susu oat'});

      final noChange = OfflineSyncQueue.diffTaskFields(base, base);
      expect(noChange, isEmpty);

      final toggled = base.copyWith(isCompleted: true);
      expect(
        OfflineSyncQueue.diffTaskFields(base, toggled),
        {'status': 'done', 'isCompleted': true},
      );
    });

    test('isTaskMutation isolates tasks from non-task domain buckets', () {
      PendingMutation make(String op, String bucket) => PendingMutation(
        id: 1,
        mutationId: 'm-1',
        userId: 'u-1',
        operation: op,
        entityId: 'e-1',
        taskListId: bucket,
        payloadJson: '{}',
        status: 'pending',
        retryCount: 0,
        createdAt: DateTime(2026),
        updatedAt: DateTime(2026),
      );

      expect(OfflineSyncQueue.isTaskMutation(make('create', 'list-1')), isTrue);
      expect(OfflineSyncQueue.isTaskMutation(make('update', 'list-1')), isTrue);
      expect(OfflineSyncQueue.isTaskMutation(make('delete', 'list-1')), isTrue);
      expect(
        OfflineSyncQueue.isTaskMutation(make('create_list', 'local_1')),
        isTrue,
      );

      // Non-task domain buckets must NEVER be touched by OfflineSyncQueue.
      expect(
        OfflineSyncQueue.isTaskMutation(make('note_upsert', '__notes__')),
        isFalse,
      );
      expect(
        OfflineSyncQueue.isTaskMutation(make('journal_upsert', '__journals__')),
        isFalse,
      );
      expect(
        OfflineSyncQueue.isTaskMutation(
          make('habit_upsert', '__habits__'),
        ),
        isFalse,
      );
      expect(
        OfflineSyncQueue.isTaskMutation(
          make('focus_upsert', '__focus_sessions__'),
        ),
        isFalse,
      );
      expect(
        OfflineSyncQueue.isTaskMutation(make('create', '__notes__')),
        isFalse,
      );
      expect(
        OfflineSyncQueue.isTaskMutation(make('unknown_op', 'list-1')),
        isFalse,
      );
    });
  });
}
