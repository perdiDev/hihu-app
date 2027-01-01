import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import 'app_database.dart';
import 'backend_workspace_client.dart';
import 'google_tasks_service.dart';

/// Result returned after replaying queued offline mutations.
class OfflineSyncReplayResult {
  const OfflineSyncReplayResult({
    required this.replayedCount,
    required this.remainingCount,
    this.deadLetterCount = 0,
    this.stoppedByNetworkError = false,
  });

  final int replayedCount;
  final int remainingCount;
  final int deadLetterCount;
  final bool stoppedByNetworkError;
}

/// Offline-first mutation outbox helper for Google Tasks.
///
/// When a task write fails due to transient connectivity issues, the mutation
/// is persisted in SQLite (`pending_mutations`) and replayed in FIFO order on
/// the next sync. Temporary `local_*` IDs created offline are automatically
/// remapped to the real remote IDs once created.
class OfflineSyncQueue {
  OfflineSyncQueue._();

  static const String localIdPrefix = 'local_';
  static const String localListIdPrefix = 'local_list_';
  static int _localSeq = 0;
  static final Random _secureRandom = Random.secure();

  /// Generates a standard RFC 4122 UUIDv4 (zero external dependencies) for
  /// backend-owned entities and idempotency keys.
  static String newUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10
    String hex(int start, int end) => bytes
        .sublist(start, end)
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return '${hex(0, 4)}-${hex(4, 6)}-${hex(6, 8)}-${hex(8, 10)}-${hex(10, 16)}';
  }

  static String newLocalTaskId() {
    _localSeq += 1;
    return '$localIdPrefix${DateTime.now().microsecondsSinceEpoch}_$_localSeq';
  }

  static String newLocalListId() {
    _localSeq += 1;
    return '$localListIdPrefix${DateTime.now().microsecondsSinceEpoch}_$_localSeq';
  }

  static bool isLocalId(String id) => id.startsWith(localIdPrefix);

  static bool isRetryableNetworkError(Object error) {
    if (error is BackendHttpException) {
      return error.isRetryable;
    }
    if (error is SocketException ||
        error is TimeoutException ||
        error is HandshakeException ||
        error is http.ClientException) {
      return true;
    }
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('connection closed') ||
        msg.contains('timed out') ||
        msg.contains('no address associated with hostname') ||
        msg.contains('network_error');
  }

  /// Returns `true` for non-retryable client errors (e.g. 400, 401, 403, 404,
  /// 409, 422) that should be moved to dead-letter instead of stalling FIFO.
  static bool isPermanentError(Object error) {
    if (error is BackendHttpException) {
      return error.isPermanent;
    }
    final msg = error.toString().toLowerCase();
    return msg.contains('400') ||
        msg.contains('403') ||
        msg.contains('404') ||
        msg.contains('422') ||
        msg.contains('not found');
  }

  /// Exponential backoff delay capped at 5 minutes (`2s, 4s, 8s, ...`).
  static Duration backoffDelay(int retryCount) {
    final shift = retryCount.clamp(0, 8);
    final seconds = (2 << shift).clamp(2, 300);
    return Duration(seconds: seconds);
  }

  /// Returns the Unix epoch timestamp in whole seconds (matching backend LWW).
  static int epochSeconds(DateTime dt) =>
      dt.toUtc().millisecondsSinceEpoch ~/ 1000;

  static String? _formatDateOnly(DateTime? dt) {
    if (dt == null) return null;
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Computes a sparse backend PATCH map containing only the fields that
  /// changed between [previous] and [next] so per-field LWW never overwrites
  /// concurrent offline edits to untouched fields.
  static Map<String, Object?> diffTaskFields(
    TaskItemModel previous,
    TaskItemModel next,
  ) {
    final patch = <String, Object?>{};
    final prevTitle = previous.title.trim();
    final nextTitle = next.title.trim();
    if (prevTitle != nextTitle) patch['title'] = nextTitle;
    if (previous.notes != next.notes) patch['notes'] = next.notes;
    if (previous.priority != next.priority) patch['priority'] = next.priority.name;
    if (previous.status != next.status) patch['status'] = next.status.name;
    if (previous.isCompleted != next.isCompleted) {
      patch['isCompleted'] = next.isCompleted;
    }
    final prevDueDate = _formatDateOnly(previous.due);
    final nextDueDate = _formatDateOnly(next.due);
    if (prevDueDate != nextDueDate) patch['dueDate'] = nextDueDate;
    final prevDueTime = previous.due != null ? previous.dueTime : null;
    final nextDueTime = next.due != null ? next.dueTime : null;
    if (prevDueTime != nextDueTime) patch['dueTime'] = nextDueTime;
    final prevRec = previous.recurrence?.toJsonString();
    final nextRec = next.recurrence?.toJsonString();
    if (prevRec != nextRec) patch['recurrenceJson'] = nextRec;
    if (previous.isStarred != next.isStarred) patch['isStarred'] = next.isStarred;
    if (previous.remindBeforeMinutes != next.remindBeforeMinutes) {
      patch['remindBeforeMinutes'] = next.remindBeforeMinutes;
    }
    if (previous.parent != next.parent) patch['parentId'] = next.parent;
    if (previous.position != next.position) patch['position'] = next.position;
    return patch;
  }

  static Map<String, int>? _parseFieldUpdatedAt(Object? raw) {
    if (raw is! Map) return null;
    final result = <String, int>{};
    for (final entry in raw.entries) {
      final value = entry.value;
      if (value is num && value > 0) {
        result[entry.key.toString()] = value.toInt();
      }
    }
    return result.isEmpty ? null : result;
  }

  static int? _parseClientUpdatedAt(Object? raw) {
    if (raw is num && raw > 0) return raw.toInt();
    return null;
  }

  static Map<String, Object?> serializeTask(TaskItemModel task) {
    return <String, Object?>{
      'id': task.id,
      'taskListId': task.taskListId,
      'title': task.title,
      'notes': task.notes,
      'priority': task.priority.name,
      'status': task.status.name,
      'isCompleted': task.isCompleted,
      'due': task.due?.toIso8601String(),
      'dueTime': task.dueTime,
      'repeatDays': task.repeatDays,
      'recurrenceJson': task.effectiveRecurrence?.toJsonString(),
      'isStarred': task.isStarred,
      'remindBeforeMinutes': task.remindBeforeMinutes,
      'parent': task.parent,
      'position': task.position,
      'updated': task.updated?.toIso8601String(),
      'completedAt': task.completedAt?.toIso8601String(),
    };
  }

  static TaskPriority _parsePriority(String? name) {
    if (name == null || name.isEmpty) return TaskPriority.none;
    return TaskPriority.values.firstWhere(
      (p) => p.name == name,
      orElse: () => TaskPriority.none,
    );
  }

  static TaskItemModel deserializeTask(Map<String, Object?> map) {
    final recRaw = map['recurrenceJson'];
    final repeatDaysRaw = map['repeatDays'];
    final repeatDays = repeatDaysRaw is List
        ? repeatDaysRaw.whereType<num>().map((n) => n.toInt()).toList()
        : const <int>[];

    final isCompleted = map['isCompleted'] as bool? ?? false;
    return TaskItemModel(
      id: map['id'] as String? ?? '',
      taskListId: map['taskListId'] as String? ?? '',
      title: map['title'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      priority: _parsePriority(map['priority'] as String?),
      status: TaskStatus.fromStorageName(
        map['status'] as String?,
        isCompleted: isCompleted,
      ),
      isCompleted: isCompleted,
      due: map['due'] is String ? DateTime.tryParse(map['due'] as String) : null,
      dueTime: map['dueTime'] as String?,
      repeatDays: repeatDays,
      recurrence: recRaw is String && recRaw.isNotEmpty
          ? TaskRecurrence.tryFromJsonString(recRaw)
          : null,
      isStarred: map['isStarred'] as bool? ?? false,
      remindBeforeMinutes: (map['remindBeforeMinutes'] as num?)?.toInt() ?? 60,
      parent: map['parent'] as String?,
      position: map['position'] as String?,
      updated: map['updated'] is String
          ? DateTime.tryParse(map['updated'] as String)
          : null,
      completedAt: map['completedAt'] is String
          ? DateTime.tryParse(map['completedAt'] as String)
          : null,
    );
  }

  /// Operations owned by [OfflineSyncQueue] (Tasks & Task Lists).
  ///
  /// Non-task domains (Notes, Journals, Habits, Focus, Calendar) share the
  /// `pending_mutations` table under reserved `__<domain>__` buckets and are
  /// replayed by their own dedicated sync services.
  static const Set<String> taskOperations = {
    'create_list',
    'rename_list',
    'archive_list',
    'delete_list',
    'create',
    'update',
    'delete',
    'advance_repeat',
    'revert_repeat',
  };

  /// Returns `true` only for mutations belonging to the Tasks domain.
  static bool isTaskMutation(PendingMutation mutation) {
    if (mutation.taskListId.startsWith('__')) return false;
    return taskOperations.contains(mutation.operation);
  }

  /// Replays queued task mutations for [userId] against [tasksService] in FIFO order.
  static Future<OfflineSyncReplayResult> replay({
    required AppDatabase db,
    required String userId,
    required GoogleTasksService tasksService,
    int maxRetries = 5,
  }) async {
    final initial = (await db.getPendingMutations(userId))
        .where(isTaskMutation)
        .toList(growable: false);
    if (initial.isEmpty) {
      final deadLetters = (await db.getFailedMutations(userId))
          .where(isTaskMutation)
          .length;
      return OfflineSyncReplayResult(
        replayedCount: 0,
        remainingCount: 0,
        deadLetterCount: deadLetters,
      );
    }

    var replayed = 0;
    var stoppedByNetwork = false;
    final now = DateTime.now();

    for (final mutation in initial) {
      // Re-read in case an earlier `create` remapped this mutation's entityId/payload.
      final freshList = await db.getPendingMutations(userId);
      final current = freshList.where((m) => m.id == mutation.id).firstOrNull;
      if (current == null || !isTaskMutation(current)) continue;

      // Respect exponential backoff window for previously failed mutations.
      if (current.nextRetryAt != null && current.nextRetryAt!.isAfter(now)) {
        stoppedByNetwork = true;
        break;
      }

      try {
        final executed = await _executeMutation(
          db: db,
          userId: userId,
          tasksService: tasksService,
          mutation: current,
        );
        if (executed) {
          await db.deletePendingMutation(current.id);
          replayed += 1;
        }
      } catch (e) {
        if (isRetryableNetworkError(e)) {
          await db.markPendingMutationFailed(
            current.id,
            e.toString(),
            nextRetryAt: DateTime.now().add(backoffDelay(current.retryCount)),
          );
          stoppedByNetwork = true;
          break;
        }
        // Move permanent errors (400/403/404/422 or exhausted retries) to
        // dead-letter so one bad item never stalls the rest of the FIFO queue.
        final shouldDeadLetter =
            isPermanentError(e) || current.retryCount + 1 >= maxRetries;
        await db.markPendingMutationFailed(
          current.id,
          e.toString(),
          nextRetryAt: shouldDeadLetter
              ? null
              : DateTime.now().add(backoffDelay(current.retryCount)),
          deadLetter: shouldDeadLetter,
        );
      }
    }

    final remaining = (await db.getPendingMutations(userId))
        .where(isTaskMutation)
        .length;
    final deadLetters = (await db.getFailedMutations(userId))
        .where(isTaskMutation)
        .length;
    return OfflineSyncReplayResult(
      replayedCount: replayed,
      remainingCount: remaining,
      deadLetterCount: deadLetters,
      stoppedByNetworkError: stoppedByNetwork,
    );
  }

  static Future<bool> _executeMutation({
    required AppDatabase db,
    required String userId,
    required GoogleTasksService tasksService,
    required PendingMutation mutation,
  }) async {
    final payload = mutation.decodePayload();
    final idempotencyKey = mutation.mutationId;
    switch (mutation.operation) {
      case 'create_list':
        final title = (payload['title'] as String? ?? '').trim();
        if (title.isEmpty) return true;
        final created = await tasksService.createTaskList(
          title,
          id: tasksService.isUsingBackend ? mutation.entityId : null,
          icon: payload['icon'] as String?,
          idempotencyKey: idempotencyKey,
        );
        if (created.id != mutation.entityId) {
          await db.replaceLocalTaskListId(userId, mutation.entityId, created);
          await db.remapPendingMutationTaskListId(
            userId,
            mutation.entityId,
            created.id,
          );
        } else {
          await db.upsertTaskList(userId, created);
        }
      case 'rename_list':
        final title = (payload['title'] as String? ?? '').trim();
        if (title.isEmpty) return true;
        final updated = await tasksService.renameTaskList(
          mutation.entityId,
          title,
          icon: payload['icon'] as String?,
          idempotencyKey: idempotencyKey,
        );
        await db.upsertTaskList(userId, updated);
      case 'archive_list':
        final isArchived = payload['isArchived'] as bool? ?? true;
        final updated = await tasksService.setTaskListArchived(
          mutation.entityId,
          isArchived,
          idempotencyKey: idempotencyKey,
        );
        await db.upsertTaskList(userId, updated);
      case 'delete_list':
        await tasksService.deleteTaskList(
          mutation.entityId,
          idempotencyKey: idempotencyKey,
        );
        await db.deleteTaskListById(userId, mutation.entityId);
      case 'create':
        final task = deserializeTask(payload);
        var created = await tasksService.createTask(
          id: tasksService.isUsingBackend ? mutation.entityId : null,
          taskListId: mutation.taskListId,
          title: task.title,
          notes: task.notes,
          priority: task.priority,
          status: task.status,
          due: task.due,
          dueTime: task.dueTime,
          repeatDays: task.repeatDays,
          recurrence: task.effectiveRecurrence,
          isStarred: task.isStarred,
          remindBeforeMinutes: task.remindBeforeMinutes,
          parentId: task.parent,
          idempotencyKey: idempotencyKey,
        );
        if (task.isCompleted) {
          created = await tasksService.toggleTaskCompletion(
            taskListId: mutation.taskListId,
            taskId: created.id,
            completed: true,
          );
        }
        if (created.id != mutation.entityId) {
          await db.deleteTaskById(userId, mutation.entityId);
          await db.upsertTask(userId, created);
          await db.remapPendingMutationEntityId(
            userId,
            mutation.entityId,
            created.id,
          );
        } else {
          await db.upsertTask(userId, created);
        }
      case 'update':
        final fallbackTs = epochSeconds(mutation.updatedAt);
        final clientUpdatedAt =
            _parseClientUpdatedAt(payload['clientUpdatedAt']) ?? fallbackTs;
        final fieldUpdatedAt = _parseFieldUpdatedAt(payload['fieldUpdatedAt']);
        final patchFieldsRaw = payload['patchFields'];
        if (patchFieldsRaw is Map && patchFieldsRaw.isNotEmpty) {
          final fields = patchFieldsRaw.map(
            (k, v) => MapEntry(k.toString(), v),
          );
          final resolvedFieldTs = fieldUpdatedAt ??
              <String, int>{
                for (final key in fields.keys) key: clientUpdatedAt,
              };
          final updated = await tasksService.patchTaskFields(
            taskListId: mutation.taskListId,
            taskId: mutation.entityId,
            fields: fields,
            idempotencyKey: idempotencyKey,
            clientUpdatedAt: clientUpdatedAt,
            fieldUpdatedAt: resolvedFieldTs,
          );
          await db.upsertTask(userId, updated);
        } else {
          final task = deserializeTask(payload);
          final updated = await tasksService.updateTask(
            task.copyWith(
              id: mutation.entityId,
              taskListId: mutation.taskListId,
            ),
            idempotencyKey: idempotencyKey,
            clientUpdatedAt: clientUpdatedAt,
            fieldUpdatedAt: fieldUpdatedAt,
          );
          await db.upsertTask(userId, updated);
        }
      case 'toggle':
        final completed = payload['completed'] as bool? ?? false;
        final fallbackTs = epochSeconds(mutation.updatedAt);
        final clientUpdatedAt =
            _parseClientUpdatedAt(payload['clientUpdatedAt']) ?? fallbackTs;
        final fieldUpdatedAt = _parseFieldUpdatedAt(payload['fieldUpdatedAt']) ??
            <String, int>{
              'isCompleted': clientUpdatedAt,
              'status': clientUpdatedAt,
            };
        final updated = await tasksService.toggleTaskCompletion(
          taskListId: mutation.taskListId,
          taskId: mutation.entityId,
          completed: completed,
          idempotencyKey: idempotencyKey,
          clientUpdatedAt: clientUpdatedAt,
          fieldUpdatedAt: fieldUpdatedAt,
        );
        await db.upsertTask(userId, updated);
      case 'delete':
        await tasksService.deleteTask(
          taskListId: mutation.taskListId,
          taskId: mutation.entityId,
          idempotencyKey: idempotencyKey,
        );
        await db.deleteTaskById(userId, mutation.entityId);
      case 'advance_repeat':
        final taskMap = payload['task'];
        if (taskMap is Map) {
          final task = deserializeTask(
            taskMap.map((k, v) => MapEntry(k.toString(), v)),
          ).copyWith(id: mutation.entityId, taskListId: mutation.taskListId);
          final nextDue = payload['nextDue'] is String
              ? DateTime.tryParse(payload['nextDue'] as String)
              : null;
          final completedDate = payload['completedDate'] is String
              ? DateTime.tryParse(payload['completedDate'] as String)
              : null;
          final saved = await tasksService.advanceRepeatingTask(
            task,
            nextDue: nextDue,
            completedDate: completedDate,
          );
          if (saved != null) {
            await db.upsertTask(userId, saved);
          }
        }
      case 'revert_repeat':
        final taskMap = payload['task'];
        if (taskMap is Map) {
          final task = deserializeTask(
            taskMap.map((k, v) => MapEntry(k.toString(), v)),
          ).copyWith(id: mutation.entityId, taskListId: mutation.taskListId);
          final restoreDue = payload['restoreDue'] is String
              ? DateTime.tryParse(payload['restoreDue'] as String)
              : DateTime.now();
          final saved = await tasksService.revertRepeatingTaskCompletion(
            task,
            restoreDue: restoreDue ?? DateTime.now(),
          );
          if (saved != null) {
            await db.upsertTask(userId, saved);
          }
        }
      default:
        debugPrint(
          'OfflineSyncQueue: skipping unknown operation "${mutation.operation}" '
          '(bucket: ${mutation.taskListId})',
        );
        return false;
    }
    return true;
  }
}
