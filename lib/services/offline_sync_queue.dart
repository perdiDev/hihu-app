import 'dart:async';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import 'app_database.dart';
import 'google_tasks_service.dart';

/// Result returned after replaying queued offline mutations.
class OfflineSyncReplayResult {
  const OfflineSyncReplayResult({
    required this.replayedCount,
    required this.remainingCount,
    this.stoppedByNetworkError = false,
  });

  final int replayedCount;
  final int remainingCount;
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
  static int _localSeq = 0;

  static String newLocalTaskId() {
    _localSeq += 1;
    return '$localIdPrefix${DateTime.now().microsecondsSinceEpoch}_$_localSeq';
  }

  static bool isLocalId(String id) => id.startsWith(localIdPrefix);

  static bool isRetryableNetworkError(Object error) {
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

  /// Replays queued mutations for [userId] against [tasksService] in FIFO order.
  static Future<OfflineSyncReplayResult> replay({
    required AppDatabase db,
    required String userId,
    required GoogleTasksService tasksService,
    int maxRetries = 5,
  }) async {
    final initial = await db.getPendingMutations(userId);
    if (initial.isEmpty) {
      return const OfflineSyncReplayResult(replayedCount: 0, remainingCount: 0);
    }

    var replayed = 0;
    var stoppedByNetwork = false;

    for (final mutation in initial) {
      // Re-read in case an earlier `create` remapped this mutation's entityId/payload.
      final freshList = await db.getPendingMutations(userId);
      final current = freshList.where((m) => m.id == mutation.id).firstOrNull;
      if (current == null) continue;

      try {
        await _executeMutation(
          db: db,
          userId: userId,
          tasksService: tasksService,
          mutation: current,
        );
        await db.deletePendingMutation(current.id);
        replayed += 1;
      } catch (e) {
        if (isRetryableNetworkError(e)) {
          await db.markPendingMutationFailed(current.id, e.toString());
          stoppedByNetwork = true;
          break;
        }
        // Drop permanent errors (e.g. deleted task 404 or exceeded max retries)
        // so one bad item never permanently stalls the entire queue.
        final msg = e.toString().toLowerCase();
        final isNotFound = msg.contains('404') || msg.contains('not found');
        if (isNotFound || current.retryCount + 1 >= maxRetries) {
          await db.deletePendingMutation(current.id);
        } else {
          await db.markPendingMutationFailed(current.id, e.toString());
        }
      }
    }

    final remaining = await db.getPendingMutationCount(userId);
    return OfflineSyncReplayResult(
      replayedCount: replayed,
      remainingCount: remaining,
      stoppedByNetworkError: stoppedByNetwork,
    );
  }

  static Future<void> _executeMutation({
    required AppDatabase db,
    required String userId,
    required GoogleTasksService tasksService,
    required PendingMutation mutation,
  }) async {
    final payload = mutation.decodePayload();
    switch (mutation.operation) {
      case 'create':
        final task = deserializeTask(payload);
        var created = await tasksService.createTask(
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
        );
        if (task.isCompleted) {
          created = await tasksService.toggleTaskCompletion(
            taskListId: mutation.taskListId,
            taskId: created.id,
            completed: true,
          );
        }
        await db.deleteTaskById(userId, mutation.entityId);
        await db.upsertTask(userId, created);
        await db.remapPendingMutationEntityId(
          userId,
          mutation.entityId,
          created.id,
        );
      case 'update':
        final task = deserializeTask(payload);
        final updated = await tasksService.updateTask(
          task.copyWith(id: mutation.entityId, taskListId: mutation.taskListId),
        );
        await db.upsertTask(userId, updated);
      case 'toggle':
        final completed = payload['completed'] as bool? ?? false;
        final updated = await tasksService.toggleTaskCompletion(
          taskListId: mutation.taskListId,
          taskId: mutation.entityId,
          completed: completed,
        );
        await db.upsertTask(userId, updated);
      case 'delete':
        await tasksService.deleteTask(
          taskListId: mutation.taskListId,
          taskId: mutation.entityId,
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
        break;
    }
  }
}
