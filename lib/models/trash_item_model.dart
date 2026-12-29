import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../services/offline_sync_queue.dart';
import 'task_item_model.dart';

/// Shared 30-day retention policy helpers for the unified Trash Bin.
class TrashRetention {
  TrashRetention._();

  static const int retentionDays = 30;
  static const Duration retentionDuration = Duration(days: retentionDays);

  /// Cutoff timestamp: items with `trashedAt` strictly before this timestamp
  /// are expired and eligible for permanent auto-deletion.
  static DateTime cutoffDate({DateTime? now}) {
    return (now ?? DateTime.now()).subtract(retentionDuration);
  }

  /// Returns `true` when an item trashed at [trashedAt] has exceeded 30 days.
  static bool isExpired(DateTime trashedAt, {DateTime? now}) {
    return trashedAt.isBefore(cutoffDate(now: now));
  }

  /// Returns the remaining whole days (1..30) before permanent auto-deletion,
  /// or `0` if already expired.
  static int remainingDays(DateTime trashedAt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final expiresAt = trashedAt.add(retentionDuration);
    final diff = expiresAt.difference(current);
    if (diff.isNegative || diff == Duration.zero) return 0;
    final days = (diff.inSeconds / Duration.secondsPerDay).ceil();
    return days.clamp(1, retentionDays);
  }
}

/// Filter chips for the unified Trash Bin screen.
enum TrashCategory {
  all,
  note,
  todo,
  habit,
  journal,
}

/// Snapshot of a soft-deleted [TaskItemModel] (including its subtasks) stored
/// locally in `trashed_tasks` for 30 days so Google Tasks sync never wipes it
/// out and the user can restore it with all metadata intact.
@immutable
class TrashedTaskModel {
  const TrashedTaskModel({
    required this.id,
    required this.taskListId,
    this.taskListTitle = '',
    required this.task,
    required this.trashedAt,
  });

  final String id;
  final String taskListId;
  final String taskListTitle;
  final TaskItemModel task;
  final DateTime trashedAt;

  String get title => task.title;

  int remainingDays({DateTime? now}) =>
      TrashRetention.remainingDays(trashedAt, now: now);

  bool isExpired({DateTime? now}) =>
      TrashRetention.isExpired(trashedAt, now: now);

  Map<String, Object?> toMap(String userId) {
    final payload = <String, Object?>{
      'task': OfflineSyncQueue.serializeTask(task),
      'subtasks': task.subtasks
          .map(OfflineSyncQueue.serializeTask)
          .toList(growable: false),
    };
    return {
      'id': id,
      'user_id': userId,
      'task_list_id': taskListId,
      'task_list_title': taskListTitle,
      'title': task.title,
      'payload_json': jsonEncode(payload),
      'trashed_at': trashedAt.toIso8601String(),
    };
  }

  factory TrashedTaskModel.fromMap(Map<String, Object?> row) {
    final id = row['id'] as String;
    final taskListId = row['task_list_id'] as String? ?? '';
    final taskListTitle = row['task_list_title'] as String? ?? '';
    final fallbackTitle = row['title'] as String? ?? '';
    final trashedRaw = row['trashed_at'] as String?;
    final trashedAt =
        (trashedRaw != null ? DateTime.tryParse(trashedRaw) : null) ??
            DateTime.now();

    TaskItemModel task = TaskItemModel(
      id: id,
      taskListId: taskListId,
      title: fallbackTitle,
    );

    final payloadRaw = row['payload_json'] as String? ?? '';
    if (payloadRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(payloadRaw);
        if (decoded is Map) {
          final taskMap = decoded['task'];
          final subtasksRaw = decoded['subtasks'];
          final subtasks = <TaskItemModel>[];
          if (subtasksRaw is List) {
            for (final item in subtasksRaw) {
              if (item is Map) {
                subtasks.add(
                  OfflineSyncQueue.deserializeTask(
                    item.cast<String, Object?>(),
                  ),
                );
              }
            }
          }
          if (taskMap is Map) {
            task = OfflineSyncQueue.deserializeTask(
              taskMap.cast<String, Object?>(),
            ).copyWith(subtasks: subtasks);
          }
        }
      } catch (_) {
        // Keep fallback task if payload JSON is malformed.
      }
    }

    return TrashedTaskModel(
      id: id,
      taskListId: taskListId,
      taskListTitle: taskListTitle,
      task: task,
      trashedAt: trashedAt,
    );
  }
}
