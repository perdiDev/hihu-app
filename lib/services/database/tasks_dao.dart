part of '../app_database.dart';

extension AppDatabaseTasksDao on AppDatabase {
  // ---------------------------------------------------------------------------
  // Task Lists
  // ---------------------------------------------------------------------------

  Future<List<TaskListModel>> getTaskLists(String userId) async {
    final db = await database;
    final rows = await db.query(
      'task_lists',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'rowid ASC',
    );
    return rows.map((row) {
      final updatedRaw = row['updated_at'] as String?;
      return TaskListModel(
        id: row['id'] as String,
        title: row['title'] as String,
        updated: updatedRaw != null ? DateTime.tryParse(updatedRaw) : null,
      );
    }).toList();
  }

  Future<void> replaceTaskLists(
    String userId,
    List<TaskListModel> lists, {
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    final keepIds = lists.map((l) => l.id).toSet();

    await db.transaction((txn) async {
      if (keepIds.isEmpty) {
        await txn.delete('task_lists', where: 'user_id = ?', whereArgs: [userId]);
      } else {
        final placeholders = List.filled(keepIds.length, '?').join(',');
        await txn.delete(
          'task_lists',
          where: 'user_id = ? AND id NOT IN ($placeholders)',
          whereArgs: [userId, ...keepIds],
        );
      }

      final batch = txn.batch();
      for (final list in lists) {
        batch.insert(
          'task_lists',
          {
            'id': list.id,
            'user_id': userId,
            'title': list.title,
            'updated_at': list.updated?.toIso8601String(),
            'synced_at': syncIso,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      batch.insert(
        'sync_meta',
        {
          'key': '$userId:task_lists',
          'value': syncIso,
          'updated_at': syncIso,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertTaskList(String userId, TaskListModel list) async {
    final db = await database;
    final syncIso = DateTime.now().toIso8601String();
    await db.insert(
      'task_lists',
      {
        'id': list.id,
        'user_id': userId,
        'title': list.title,
        'updated_at': list.updated?.toIso8601String(),
        'synced_at': syncIso,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTaskListById(String userId, String listId) async {
    final db = await database;
    await db.delete(
      'task_lists',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, listId],
    );
  }

  // ---------------------------------------------------------------------------
  // Tasks & Subtasks
  // ---------------------------------------------------------------------------

  Future<List<TaskItemModel>> getTasksForList(
    String userId,
    String taskListId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      where: 'user_id = ? AND task_list_id = ?',
      whereArgs: [userId, taskListId],
    );
    if (rows.isEmpty) return const [];
    final flat = rows.map(_taskFromRow).toList();
    return GoogleTasksService.buildHierarchy(flat);
  }

  /// Returns cached tasks across all lists for [userId], grouped into
  /// parent/subtask hierarchies per list.
  Future<List<TaskItemModel>> getAllTasks(String userId) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    if (rows.isEmpty) return const [];
    final byList = <String, List<TaskItemModel>>{};
    for (final row in rows) {
      final task = _taskFromRow(row);
      byList.putIfAbsent(task.taskListId, () => <TaskItemModel>[]).add(task);
    }
    final result = <TaskItemModel>[];
    for (final flat in byList.values) {
      result.addAll(GoogleTasksService.buildHierarchy(flat));
    }
    return result;
  }

  /// Replaces all cached tasks for a single [taskListId] atomically.
  /// Accepts hierarchical tasks (with nested `subtasks`) or a flat list.
  Future<void> replaceTasksForList(
    String userId,
    String taskListId,
    List<TaskItemModel> tasks, {
    DateTime? syncedAt,
    bool preserveLocalTasks = true,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    final flat = _flattenTasks(tasks);

    await db.transaction((txn) async {
      await txn.delete(
        'tasks',
        where: preserveLocalTasks
            ? "user_id = ? AND task_list_id = ? AND id NOT LIKE 'local_%'"
            : 'user_id = ? AND task_list_id = ?',
        whereArgs: [userId, taskListId],
      );
      final batch = txn.batch();
      for (final task in flat) {
        batch.insert(
          'tasks',
          _taskToRow(userId, task, syncIso),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      batch.insert(
        'sync_meta',
        {
          'key': '$userId:tasks:$taskListId',
          'value': syncIso,
          'updated_at': syncIso,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertTask(String userId, TaskItemModel task) async {
    final db = await database;
    final syncIso = DateTime.now().toIso8601String();
    await db.insert(
      'tasks',
      _taskToRow(userId, task, syncIso),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTaskById(String userId, String taskId) async {
    final db = await database;
    await db.delete(
      'tasks',
      where: 'user_id = ? AND (id = ? OR parent_id = ?)',
      whereArgs: [userId, taskId, taskId],
    );
  }

  // ---------------------------------------------------------------------------
  // Trashed Tasks (30-Day Soft-Delete Trash)
  // ---------------------------------------------------------------------------

  Future<List<TrashedTaskModel>> getTrashedTasks(String userId) async {
    final db = await database;
    final rows = await db.query(
      'trashed_tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'trashed_at DESC',
    );
    return rows.map(TrashedTaskModel.fromMap).toList();
  }

  Future<void> upsertTrashedTask(
    String userId,
    TrashedTaskModel item,
  ) async {
    final db = await database;
    await db.insert(
      'trashed_tasks',
      item.toMap(userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteTrashedTaskPermanently(
    String userId,
    String taskId,
  ) async {
    final db = await database;
    await db.delete(
      'trashed_tasks',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, taskId],
    );
  }

  Future<void> emptyTaskTrash(String userId) async {
    final db = await database;
    await db.delete(
      'trashed_tasks',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> purgeExpiredTrashedTasks(
    String userId,
    DateTime cutoff,
  ) async {
    final db = await database;
    return db.delete(
      'trashed_tasks',
      where: 'user_id = ? AND trashed_at < ?',
      whereArgs: [userId, cutoff.toIso8601String()],
    );
  }

  Future<List<DateTime>> getCompletedTaskTimestampsSince(
    String userId,
    DateTime since,
  ) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      columns: ['completed_at'],
      where:
          'user_id = ? AND is_completed = 1 AND completed_at IS NOT NULL AND completed_at >= ?',
      whereArgs: [userId, since.toIso8601String()],
    );
    return rows
        .map((r) => DateTime.tryParse(r['completed_at'] as String? ?? ''))
        .whereType<DateTime>()
        .toList();
  }
}

List<TaskItemModel> _flattenTasks(List<TaskItemModel> tasks) {
  final result = <TaskItemModel>[];
  for (final task in tasks) {
    result.add(task);
    if (task.subtasks.isNotEmpty) {
      result.addAll(task.subtasks);
    }
  }
  return result;
}

Map<String, Object?> _taskToRow(
  String userId,
  TaskItemModel task,
  String syncIso,
) {
  final dueDateStr = task.due != null
      ? '${task.due!.year.toString().padLeft(4, '0')}-'
          '${task.due!.month.toString().padLeft(2, '0')}-'
          '${task.due!.day.toString().padLeft(2, '0')}'
      : null;
  return {
    'id': task.id,
    'user_id': userId,
    'task_list_id': task.taskListId,
    'title': task.title,
    'notes': task.notes,
    'priority': task.priority.name,
    'status': task.status.name,
    'is_completed': task.isCompleted ? 1 : 0,
    'due_date': dueDateStr,
    'due_time': task.due != null ? task.dueTime : null,
    'repeat_days': task.effectiveRepeatDays.join(','),
    'recurrence_json': task.effectiveRecurrence?.toJsonString(),
    'is_starred': task.isStarred ? 1 : 0,
    'remind_before_minutes': task.remindBeforeMinutes,
    'parent_id': task.parent,
    'position': task.position,
    'updated_at': task.updated?.toIso8601String(),
    'completed_at': task.completedAt?.toIso8601String(),
    'synced_at': syncIso,
  };
}

TaskItemModel _taskFromRow(Map<String, Object?> row) {
  final priorityRaw = row['priority'] as String? ?? 'none';
  final priority = TaskPriority.values.firstWhere(
    (p) => p.name == priorityRaw,
    orElse: () => TaskPriority.none,
  );

  final dueRaw = row['due_date'] as String?;
  DateTime? due;
  if (dueRaw != null && dueRaw.isNotEmpty) {
    final parts = dueRaw.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) {
        due = DateTime(y, m, d);
      }
    }
  }

  final repeatRaw = row['repeat_days'] as String? ?? '';
  final repeatDays = repeatRaw.isEmpty
      ? const <int>[]
      : repeatRaw
          .split(',')
          .map(int.tryParse)
          .whereType<int>()
          .where((d) => d >= 1 && d <= 7)
          .toList();
  final recurrence =
      TaskRecurrence.tryFromJsonString(row['recurrence_json'] as String?) ??
          TaskRecurrence.fromLegacyDays(repeatDays);

  final updatedRaw = row['updated_at'] as String?;
  final completedRaw = row['completed_at'] as String?;
  final isCompleted = (row['is_completed'] as int? ?? 0) == 1;
  final status = TaskStatus.fromStorageName(
    row['status'] as String?,
    isCompleted: isCompleted,
  );

  return TaskItemModel(
    id: row['id'] as String,
    taskListId: row['task_list_id'] as String,
    title: row['title'] as String,
    notes: row['notes'] as String? ?? '',
    priority: priority,
    status: status,
    isCompleted: isCompleted,
    due: due,
    dueTime: due != null ? row['due_time'] as String? : null,
    repeatDays: recurrence?.legacyRepeatDays ?? repeatDays,
    recurrence: recurrence,
    isStarred: (row['is_starred'] as int? ?? 0) == 1,
    remindBeforeMinutes: row['remind_before_minutes'] as int? ?? 60,
    parent: row['parent_id'] as String?,
    position: row['position'] as String?,
    updated: updatedRaw != null ? DateTime.tryParse(updatedRaw) : null,
    completedAt: completedRaw != null ? DateTime.tryParse(completedRaw) : null,
  );
}
