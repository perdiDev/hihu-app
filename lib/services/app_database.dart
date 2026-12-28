import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/calendar_event_model.dart';
import '../models/focus_session_model.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/user_session.dart';
import 'google_tasks_service.dart';

/// Singleton local SQLite database for offline-first session, task, and calendar
/// persistence.
///
/// Uses WAL journaling, foreign keys, indexed queries, and transactional batch
/// upserts so startup reads and single-task updates complete in a few
/// milliseconds without waiting for the network.
class AppDatabase {
  AppDatabase._({DatabaseFactory? factory, String? customPath})
      : _factory = factory,
        _customPath = customPath;

  /// Creates an isolated instance suitable for tests (e.g. with in-memory DB).
  factory AppDatabase.forTesting({
    required DatabaseFactory factory,
    String path = inMemoryDatabasePath,
  }) {
    return AppDatabase._(factory: factory, customPath: path);
  }

  static final AppDatabase instance = AppDatabase._();

  static const String databaseName = 'hihuu.db';
  static const int schemaVersion = 4;

  final DatabaseFactory? _factory;
  final String? _customPath;

  Database? _db;
  Future<Database>? _openFuture;

  Future<Database> get database {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return Future.value(existing);
    }
    return _openFuture ??= _open();
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final dbPath = _customPath ?? p.join(await getDatabasesPath(), databaseName);

    final db = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          try {
            await db.rawQuery('PRAGMA journal_mode = WAL');
            await db.execute('PRAGMA synchronous = NORMAL');
          } catch (_) {
            // In-memory or restricted SQLite builds may ignore WAL mode.
          }
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
    _db = db;
    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE sessions (
        user_id TEXT PRIMARY KEY,
        email TEXT NOT NULL,
        display_name TEXT,
        photo_url TEXT,
        last_active_list_id TEXT,
        last_signed_in_at TEXT,
        last_verified_at TEXT,
        has_calendar_access INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    batch.execute('''
      CREATE TABLE task_lists (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        updated_at TEXT,
        synced_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE tasks (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        task_list_id TEXT NOT NULL,
        title TEXT NOT NULL,
        notes TEXT NOT NULL DEFAULT '',
        priority TEXT NOT NULL DEFAULT 'none',
        is_completed INTEGER NOT NULL DEFAULT 0,
        due_date TEXT,
        due_time TEXT,
        repeat_days TEXT NOT NULL DEFAULT '',
        recurrence_json TEXT,
        is_starred INTEGER NOT NULL DEFAULT 0,
        remind_before_minutes INTEGER NOT NULL DEFAULT 60,
        parent_id TEXT,
        position TEXT,
        updated_at TEXT,
        completed_at TEXT,
        synced_at TEXT NOT NULL,
        FOREIGN KEY (task_list_id) REFERENCES task_lists(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE calendars (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        summary TEXT NOT NULL,
        is_primary INTEGER NOT NULL DEFAULT 0,
        background_color_hex TEXT,
        access_role TEXT NOT NULL DEFAULT 'reader',
        selected INTEGER NOT NULL DEFAULT 1,
        synced_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE calendar_events (
        id TEXT NOT NULL,
        calendar_id TEXT NOT NULL,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        start_at TEXT NOT NULL,
        end_at TEXT NOT NULL,
        is_all_day INTEGER NOT NULL DEFAULT 0,
        description TEXT NOT NULL DEFAULT '',
        location TEXT NOT NULL DEFAULT '',
        calendar_summary TEXT NOT NULL DEFAULT '',
        color_hex TEXT,
        html_link TEXT,
        is_read_only INTEGER NOT NULL DEFAULT 0,
        synced_at TEXT NOT NULL,
        PRIMARY KEY (id, calendar_id),
        FOREIGN KEY (calendar_id) REFERENCES calendars(id) ON DELETE CASCADE
      )
    ''');

    batch.execute('''
      CREATE TABLE sync_meta (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE notes (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL DEFAULT '',
        content TEXT NOT NULL DEFAULT '',
        checklist_json TEXT NOT NULL DEFAULT '[]',
        tags_json TEXT NOT NULL DEFAULT '[]',
        color TEXT NOT NULL DEFAULT 'none',
        is_pinned INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0,
        is_trashed INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE focus_sessions (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        task_id TEXT,
        task_title TEXT,
        duration_minutes INTEGER NOT NULL,
        mode TEXT NOT NULL DEFAULT 'focus',
        completed_at TEXT NOT NULL
      )
    ''');

    // Indexes tuned for startup reads, list switches, and month calendar queries.
    batch.execute(
      'CREATE INDEX idx_task_lists_user ON task_lists(user_id)',
    );
    batch.execute(
      'CREATE INDEX idx_tasks_list_user ON tasks(user_id, task_list_id, is_completed)',
    );
    batch.execute(
      'CREATE INDEX idx_tasks_parent ON tasks(parent_id)',
    );
    batch.execute(
      'CREATE INDEX idx_calendars_user ON calendars(user_id)',
    );
    batch.execute(
      'CREATE INDEX idx_events_user_range ON calendar_events(user_id, start_at, end_at)',
    );
    batch.execute(
      'CREATE INDEX idx_events_calendar ON calendar_events(calendar_id)',
    );
    batch.execute(
      'CREATE INDEX idx_notes_user_status ON notes(user_id, is_trashed, is_archived, is_pinned, updated_at)',
    );
    batch.execute(
      'CREATE INDEX idx_focus_sessions_user_date ON focus_sessions(user_id, completed_at)',
    );

    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS notes (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          title TEXT NOT NULL DEFAULT '',
          content TEXT NOT NULL DEFAULT '',
          checklist_json TEXT NOT NULL DEFAULT '[]',
          tags_json TEXT NOT NULL DEFAULT '[]',
          color TEXT NOT NULL DEFAULT 'none',
          is_pinned INTEGER NOT NULL DEFAULT 0,
          is_archived INTEGER NOT NULL DEFAULT 0,
          is_trashed INTEGER NOT NULL DEFAULT 0,
          created_at TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_notes_user_status ON notes(user_id, is_trashed, is_archived, is_pinned, updated_at)',
      );
    }
    if (oldVersion < 3) {
      await db.execute(
        'ALTER TABLE tasks ADD COLUMN recurrence_json TEXT',
      );
    }
    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS focus_sessions (
          id TEXT PRIMARY KEY,
          user_id TEXT NOT NULL,
          task_id TEXT,
          task_title TEXT,
          duration_minutes INTEGER NOT NULL,
          mode TEXT NOT NULL DEFAULT 'focus',
          completed_at TEXT NOT NULL
        )
      ''');
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_focus_sessions_user_date ON focus_sessions(user_id, completed_at)',
      );
    }
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    _openFuture = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }

  // ---------------------------------------------------------------------------
  // Sessions
  // ---------------------------------------------------------------------------

  Future<UserSession?> getActiveSession() async {
    final db = await database;
    final rows = await db.query(
      'sessions',
      where: 'is_active = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UserSession.fromMap(rows.first);
  }

  Future<void> saveSession(UserSession session) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.update('sessions', {'is_active': 0});
      await txn.insert(
        'sessions',
        session.copyWith(isActive: true).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<void> updateSessionLastActiveList(String userId, String listId) async {
    final db = await database;
    await db.update(
      'sessions',
      {'last_active_list_id': listId},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> updateSessionCalendarAccess(String userId, bool granted) async {
    final db = await database;
    await db.update(
      'sessions',
      {'has_calendar_access': granted ? 1 : 0},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> touchSessionVerified(String userId, DateTime verifiedAt) async {
    final db = await database;
    await db.update(
      'sessions',
      {'last_verified_at': verifiedAt.toIso8601String()},
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> clearSessionAndUserData({String? userId}) async {
    final db = await database;
    await db.transaction((txn) async {
      if (userId != null) {
        await txn.delete('tasks', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('task_lists', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'calendar_events',
          where: 'user_id = ?',
          whereArgs: [userId],
        );
        await txn.delete('calendars', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('notes', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('focus_sessions', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete('sessions', where: 'user_id = ?', whereArgs: [userId]);
        await txn.delete(
          'sync_meta',
          where: 'key LIKE ?',
          whereArgs: ['$userId:%'],
        );
      } else {
        await txn.delete('tasks');
        await txn.delete('task_lists');
        await txn.delete('calendar_events');
        await txn.delete('calendars');
        await txn.delete('notes');
        await txn.delete('focus_sessions');
        await txn.delete('sessions');
        await txn.delete('sync_meta');
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Sync Metadata
  // ---------------------------------------------------------------------------

  Future<DateTime?> getLastSyncTime(String key) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final raw = rows.first['value'] as String?;
    return raw != null ? DateTime.tryParse(raw) : null;
  }

  Future<void> setLastSyncTime(String key, DateTime syncedAt) async {
    final db = await database;
    final iso = syncedAt.toIso8601String();
    await db.insert(
      'sync_meta',
      {'key': key, 'value': iso, 'updated_at': iso},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<String>> getIdOrder(String key) async {
    final db = await database;
    final rows = await db.query(
      'sync_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return const [];
    final raw = rows.first['value'] as String?;
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<String>().toList();
      }
    } catch (_) {
      // Ignore malformed order cache.
    }
    return const [];
  }

  Future<void> setIdOrder(String key, List<String> ids) async {
    final db = await database;
    final iso = DateTime.now().toIso8601String();
    await db.insert(
      'sync_meta',
      {'key': key, 'value': jsonEncode(ids), 'updated_at': iso},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteSyncMetaKey(String key) async {
    final db = await database;
    await db.delete(
      'sync_meta',
      where: 'key = ?',
      whereArgs: [key],
    );
  }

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

  /// Replaces all cached tasks for a single [taskListId] atomically.
  /// Accepts hierarchical tasks (with nested `subtasks`) or a flat list.
  Future<void> replaceTasksForList(
    String userId,
    String taskListId,
    List<TaskItemModel> tasks, {
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    final flat = _flattenTasks(tasks);

    await db.transaction((txn) async {
      await txn.delete(
        'tasks',
        where: 'user_id = ? AND task_list_id = ?',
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

    return TaskItemModel(
      id: row['id'] as String,
      taskListId: row['task_list_id'] as String,
      title: row['title'] as String,
      notes: row['notes'] as String? ?? '',
      priority: priority,
      isCompleted: (row['is_completed'] as int? ?? 0) == 1,
      due: due,
      dueTime: due != null ? row['due_time'] as String? : null,
      repeatDays: recurrence?.legacyRepeatDays ?? repeatDays,
      recurrence: recurrence,
      isStarred: (row['is_starred'] as int? ?? 0) == 1,
      remindBeforeMinutes: row['remind_before_minutes'] as int? ?? 60,
      parent: row['parent_id'] as String?,
      position: row['position'] as String?,
      updated: updatedRaw != null ? DateTime.tryParse(updatedRaw) : null,
      completedAt:
          completedRaw != null ? DateTime.tryParse(completedRaw) : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Calendars & Events
  // ---------------------------------------------------------------------------

  Future<List<CalendarInfoModel>> getCalendars(String userId) async {
    final db = await database;
    final rows = await db.query(
      'calendars',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_primary DESC, summary ASC',
    );
    return rows.map((row) {
      return CalendarInfoModel(
        id: row['id'] as String,
        summary: row['summary'] as String,
        primary: (row['is_primary'] as int? ?? 0) == 1,
        backgroundColorHex: row['background_color_hex'] as String?,
        accessRole: row['access_role'] as String? ?? 'reader',
        selected: (row['selected'] as int? ?? 1) == 1,
      );
    }).toList();
  }

  Future<void> replaceCalendars(
    String userId,
    List<CalendarInfoModel> calendars, {
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();
    final keepIds = calendars.map((c) => c.id).toSet();

    await db.transaction((txn) async {
      if (keepIds.isEmpty) {
        await txn.delete('calendars', where: 'user_id = ?', whereArgs: [userId]);
      } else {
        final placeholders = List.filled(keepIds.length, '?').join(',');
        await txn.delete(
          'calendars',
          where: 'user_id = ? AND id NOT IN ($placeholders)',
          whereArgs: [userId, ...keepIds],
        );
      }

      final batch = txn.batch();
      for (final cal in calendars) {
        batch.insert(
          'calendars',
          {
            'id': cal.id,
            'user_id': userId,
            'summary': cal.summary,
            'is_primary': cal.primary ? 1 : 0,
            'background_color_hex': cal.backgroundColorHex,
            'access_role': cal.accessRole,
            'selected': cal.selected ? 1 : 0,
            'synced_at': syncIso,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      batch.insert(
        'sync_meta',
        {
          'key': '$userId:calendars',
          'value': syncIso,
          'updated_at': syncIso,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await batch.commit(noResult: true);
    });
  }

  Future<List<CalendarEventModel>> getEventsInRange(
    String userId, {
    required DateTime timeMin,
    required DateTime timeMax,
  }) async {
    final db = await database;
    final rows = await db.query(
      'calendar_events',
      where: 'user_id = ? AND start_at < ? AND end_at >= ?',
      whereArgs: [
        userId,
        timeMax.toIso8601String(),
        timeMin.toIso8601String(),
      ],
      orderBy: 'is_all_day DESC, start_at ASC',
    );
    return rows.map(_eventFromRow).toList();
  }

  Future<void> replaceEventsInRange(
    String userId, {
    required DateTime timeMin,
    required DateTime timeMax,
    required List<CalendarEventModel> events,
    DateTime? syncedAt,
  }) async {
    final db = await database;
    final syncIso = (syncedAt ?? DateTime.now()).toIso8601String();

    await db.transaction((txn) async {
      await txn.delete(
        'calendar_events',
        where: 'user_id = ? AND start_at < ? AND end_at >= ?',
        whereArgs: [
          userId,
          timeMax.toIso8601String(),
          timeMin.toIso8601String(),
        ],
      );
      final batch = txn.batch();
      for (final event in events) {
        batch.insert(
          'calendar_events',
          _eventToRow(userId, event, syncIso),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> upsertCalendarEvent(
    String userId,
    CalendarEventModel event,
  ) async {
    final db = await database;
    final syncIso = DateTime.now().toIso8601String();
    await db.insert(
      'calendar_events',
      _eventToRow(userId, event, syncIso),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteCalendarEvent(
    String userId, {
    required String calendarId,
    required String eventId,
  }) async {
    final db = await database;
    await db.delete(
      'calendar_events',
      where: 'user_id = ? AND calendar_id = ? AND id = ?',
      whereArgs: [userId, calendarId, eventId],
    );
  }

  Map<String, Object?> _eventToRow(
    String userId,
    CalendarEventModel event,
    String syncIso,
  ) {
    return {
      'id': event.id,
      'calendar_id': event.calendarId,
      'user_id': userId,
      'title': event.title,
      'start_at': event.start.toIso8601String(),
      'end_at': event.end.toIso8601String(),
      'is_all_day': event.isAllDay ? 1 : 0,
      'description': event.description,
      'location': event.location,
      'calendar_summary': event.calendarSummary,
      'color_hex': event.colorHex,
      'html_link': event.htmlLink,
      'is_read_only': event.isReadOnly ? 1 : 0,
      'synced_at': syncIso,
    };
  }

  CalendarEventModel _eventFromRow(Map<String, Object?> row) {
    return CalendarEventModel(
      id: row['id'] as String,
      calendarId: row['calendar_id'] as String,
      title: row['title'] as String,
      start: DateTime.parse(row['start_at'] as String),
      end: DateTime.parse(row['end_at'] as String),
      isAllDay: (row['is_all_day'] as int? ?? 0) == 1,
      description: row['description'] as String? ?? '',
      location: row['location'] as String? ?? '',
      calendarSummary: row['calendar_summary'] as String? ?? '',
      colorHex: row['color_hex'] as String?,
      htmlLink: row['html_link'] as String?,
      isReadOnly: (row['is_read_only'] as int? ?? 0) == 1,
    );
  }

  // ---------------------------------------------------------------------------
  // Notes
  // ---------------------------------------------------------------------------

  Future<List<NoteModel>> getNotes(String userId) async {
    final db = await database;
    final rows = await db.query(
      'notes',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_pinned DESC, updated_at DESC',
    );
    return rows.map(NoteModel.fromMap).toList();
  }

  Future<void> upsertNote(String userId, NoteModel note) async {
    final db = await database;
    await db.insert(
      'notes',
      note.toMap(userId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteNotePermanently(String userId, String noteId) async {
    final db = await database;
    await db.delete(
      'notes',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, noteId],
    );
  }

  Future<void> emptyNoteTrash(String userId) async {
    final db = await database;
    await db.delete(
      'notes',
      where: 'user_id = ? AND is_trashed = 1',
      whereArgs: [userId],
    );
  }

  // ---------------------------------------------------------------------------
  // Focus Sessions (Pomodoro & Productivity Stats)
  // ---------------------------------------------------------------------------

  Future<void> insertFocusSession(FocusSessionModel session) async {
    final db = await database;
    await db.insert(
      'focus_sessions',
      session.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<FocusSessionModel>> getFocusSessionsSince(
    String userId,
    DateTime since,
  ) async {
    final db = await database;
    final rows = await db.query(
      'focus_sessions',
      where: 'user_id = ? AND completed_at >= ?',
      whereArgs: [userId, since.toIso8601String()],
      orderBy: 'completed_at DESC',
    );
    return rows.map(FocusSessionModel.fromMap).toList();
  }

  Future<List<DateTime>> getCompletedTaskTimestampsSince(
    String userId,
    DateTime since,
  ) async {
    final db = await database;
    final rows = await db.query(
      'tasks',
      columns: ['completed_at'],
      where: 'user_id = ? AND is_completed = 1 AND completed_at IS NOT NULL AND completed_at >= ?',
      whereArgs: [userId, since.toIso8601String()],
    );
    return rows
        .map((r) => DateTime.tryParse(r['completed_at'] as String? ?? ''))
        .whereType<DateTime>()
        .toList();
  }
}
