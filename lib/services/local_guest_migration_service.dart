import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../models/focus_session_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/user_session.dart';
import 'app_database.dart';
import 'focus_sync_service.dart';
import 'habits_sync_service.dart';
import 'notes_journals_sync_service.dart';
import 'offline_sync_queue.dart';

/// User's decision when signing in from Local Mode with existing local data.
enum LocalGuestDataResolution {
  merge,
  discard,
  cancel,
}

/// Summary of unsynced data currently stored under [UserSession.localGuestUserId].
class LocalGuestDataSummary {
  const LocalGuestDataSummary({
    this.taskLists = 0,
    this.tasks = 0,
    this.notes = 0,
    this.journals = 0,
    this.journalTemplates = 0,
    this.habits = 0,
    this.habitLogs = 0,
    this.focusSessions = 0,
  });

  final int taskLists;
  final int tasks;
  final int notes;
  final int journals;
  final int journalTemplates;
  final int habits;
  final int habitLogs;
  final int focusSessions;

  /// Count of primary user-created records (excluding habit logs and the
  /// auto-created empty default list).
  int get totalCount =>
      tasks +
      taskLists +
      notes +
      journals +
      journalTemplates +
      habits +
      focusSessions;

  bool get isEmpty => totalCount == 0 && habitLogs == 0;

  /// Builds a concise Indonesian summary string such as
  /// `"12 tugas · 3 catatan · 2 kebiasaan"`.
  String formatBreakdown() {
    final parts = <String>[];
    if (tasks > 0) parts.add('$tasks tugas');
    if (taskLists > 0) parts.add('$taskLists daftar');
    if (notes > 0) parts.add('$notes catatan');
    if (journals > 0) parts.add('$journals jurnal');
    if (habits > 0) parts.add('$habits kebiasaan');
    if (focusSessions > 0) parts.add('$focusSessions sesi fokus');
    if (journalTemplates > 0) parts.add('$journalTemplates template jurnal');
    if (parts.isEmpty && habitLogs > 0) {
      parts.add('$habitLogs log kebiasaan');
    }
    return parts.join(' · ');
  }
}

/// Handles inspecting, merging, or discarding SQLite records created while
/// the user was in Local Mode (`user_id == 'local_guest'`) when they later
/// sign in to a real backend account.
class LocalGuestMigrationService {
  LocalGuestMigrationService({AppDatabase? db})
      : _db = db ?? AppDatabase.instance;

  final AppDatabase _db;

  static const String _guestId = UserSession.localGuestUserId;

  Future<int> _count(
    Database db,
    String table, {
    String extraWhere = '',
    List<Object?> extraArgs = const [],
  }) async {
    final where = extraWhere.isEmpty
        ? 'user_id = ?'
        : 'user_id = ? AND $extraWhere';
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM $table WHERE $where',
      [_guestId, ...extraArgs],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  /// Counts all user-created data currently stored under `local_guest`.
  ///
  /// The auto-created empty `'local_default'` list is ignored unless the user
  /// actually has tasks inside it.
  Future<LocalGuestDataSummary> inspect() async {
    final db = await _db.database;
    final tasks = await _count(db, 'tasks');
    final nonDefaultLists = await _count(
      db,
      'task_lists',
      extraWhere: 'id != ?',
      extraArgs: const ['local_default'],
    );
    final notes = await _count(db, 'notes');
    final journals = await _count(db, 'journals');
    final journalTemplates = await _count(db, 'journal_templates');
    final habits = await _count(db, 'habits');
    final habitLogs = await _count(db, 'habit_logs');
    final focusSessions = await _count(db, 'focus_sessions');

    return LocalGuestDataSummary(
      taskLists: nonDefaultLists,
      tasks: tasks,
      notes: notes,
      journals: journals,
      journalTemplates: journalTemplates,
      habits: habits,
      habitLogs: habitLogs,
      focusSessions: focusSessions,
    );
  }

  /// Atomically reassigns all `local_guest` rows to [targetUserId] and
  /// enqueues upsert mutations into `pending_mutations` so they are uploaded
  /// to the backend on the next sync (and remain safe if currently offline).
  ///
  /// Returns the total number of queued entities.
  Future<int> mergeIntoAccount(String targetUserId) async {
    if (targetUserId.isEmpty || targetUserId == _guestId) {
      return 0;
    }

    final db = await _db.database;
    final nowIso = DateTime.now().toIso8601String();
    var queuedCount = 0;

    final taskLists = await _db.getTaskLists(_guestId);
    final tasks = await _db.getAllTasks(_guestId);
    final notes = await _db.getNotes(_guestId);
    final journals = await _db.getJournals(_guestId);
    final journalTemplates = await _db.getJournalTemplates(_guestId);
    final habits = await _db.getHabits(_guestId);
    final habitLogs = await _db.getHabitLogs(_guestId);
    final focusSessions = await _db.getFocusSessionsSince(
      _guestId,
      DateTime.fromMillisecondsSinceEpoch(0),
    );

    final hasTasksInDefault =
        tasks.any((t) => t.taskListId == 'local_default');
    final remappedDefaultListId =
        hasTasksInDefault ? OfflineSyncQueue.newUuidV4() : null;

    await db.transaction((txn) async {
      // 1. Reassign ownership in every domain table inside one transaction.
      const tables = [
        'task_lists',
        'tasks',
        'trashed_tasks',
        'notes',
        'journals',
        'journal_templates',
        'habits',
        'habit_logs',
        'focus_sessions',
      ];
      for (final table in tables) {
        await txn.update(
          table,
          {'user_id': targetUserId},
          where: 'user_id = ?',
          whereArgs: const [_guestId],
        );
      }

      // 1b. Remap `local_default` to a fresh UUIDv4 so backend never rejects
      //     or collides on a shared non-UUID list ID. FK-safe order: insert new
      //     list row -> reparent child tasks/trash -> delete old list row.
      if (remappedDefaultListId != null) {
        final defaultListRow = await txn.query(
          'task_lists',
          where: 'id = ? AND user_id = ?',
          whereArgs: ['local_default', targetUserId],
          limit: 1,
        );
        if (defaultListRow.isNotEmpty) {
          final cloned = Map<String, Object?>.from(defaultListRow.first)
            ..['id'] = remappedDefaultListId;
          await txn.insert('task_lists', cloned);
          await txn.update(
            'tasks',
            {'task_list_id': remappedDefaultListId},
            where: 'user_id = ? AND task_list_id = ?',
            whereArgs: [targetUserId, 'local_default'],
          );
          await txn.update(
            'trashed_tasks',
            {'task_list_id': remappedDefaultListId},
            where: 'user_id = ? AND task_list_id = ?',
            whereArgs: [targetUserId, 'local_default'],
          );
          await txn.delete(
            'task_lists',
            where: 'id = ? AND user_id = ?',
            whereArgs: ['local_default', targetUserId],
          );
        }
      }

      // Drop any stale local_guest pending mutations & session row.
      await txn.delete(
        'pending_mutations',
        where: 'user_id = ?',
        whereArgs: const [_guestId],
      );
      await txn.delete(
        'sessions',
        where: 'user_id = ?',
        whereArgs: const [_guestId],
      );

      Future<void> enqueue({
        required String operation,
        required String entityId,
        required String taskListId,
        required Map<String, Object?> payload,
      }) async {
        await txn.insert('pending_mutations', {
          'user_id': targetUserId,
          'mutation_id': OfflineSyncQueue.newUuidV4(),
          'operation': operation,
          'entity_id': entityId,
          'task_list_id': taskListId,
          'payload_json': jsonEncode(payload),
          'status': 'pending',
          'retry_count': 0,
          'last_error': null,
          'next_retry_at': null,
          'created_at': nowIso,
          'updated_at': nowIso,
        });
        queuedCount += 1;
      }

      // 2. Enqueue Task Lists before Tasks so FIFO replay creates parents first.
      for (final TaskListModel list in taskLists) {
        if (list.id == 'local_default' && remappedDefaultListId == null) {
          continue;
        }
        final targetListId = list.id == 'local_default'
            ? remappedDefaultListId!
            : list.id;
        await enqueue(
          operation: 'create_list',
          entityId: targetListId,
          taskListId: targetListId,
          payload: {
            'title': list.title,
            if (list.icon != null) 'icon': list.icon,
          },
        );
      }

      for (final TaskItemModel task in tasks) {
        final targetListId =
            task.taskListId == 'local_default' && remappedDefaultListId != null
                ? remappedDefaultListId
                : task.taskListId;
        final payload = OfflineSyncQueue.serializeTask(task)
          ..['taskListId'] = targetListId;
        await enqueue(
          operation: 'create',
          entityId: task.id,
          taskListId: targetListId,
          payload: payload,
        );
      }

      // 3. Notes, Journals & Templates.
      for (final NoteModel note in notes) {
        await enqueue(
          operation: NotesJournalsSyncService.opNoteUpsert,
          entityId: note.id,
          taskListId: NotesJournalsSyncService.notesBucket,
          payload: NotesJournalsSyncService.serializeNote(note),
        );
      }
      for (final JournalEntryModel entry in journals) {
        await enqueue(
          operation: NotesJournalsSyncService.opJournalUpsert,
          entityId: entry.id,
          taskListId: NotesJournalsSyncService.journalsBucket,
          payload: NotesJournalsSyncService.serializeJournal(entry),
        );
      }
      for (final JournalTemplateModel template in journalTemplates) {
        await enqueue(
          operation: NotesJournalsSyncService.opJournalTemplateUpsert,
          entityId: template.id,
          taskListId: NotesJournalsSyncService.journalTemplatesBucket,
          payload: NotesJournalsSyncService.serializeJournalTemplate(template),
        );
      }

      // 4. Habits & Habit Logs (habits first for FK safety on backend).
      for (final HabitModel habit in habits) {
        await enqueue(
          operation: HabitsSyncService.opHabitUpsert,
          entityId: habit.id,
          taskListId: HabitsSyncService.habitsBucket,
          payload: habit.copyWith(userId: targetUserId).toMap(),
        );
      }
      for (final HabitLogModel log in habitLogs) {
        await enqueue(
          operation: HabitsSyncService.opHabitLogUpsert,
          entityId: '${log.habitId}:${log.dateKey}',
          taskListId: HabitsSyncService.habitLogsBucket,
          payload: log.copyWith(userId: targetUserId).toMap(),
        );
      }

      // 5. Focus Sessions.
      for (final FocusSessionModel session in focusSessions) {
        final payload = Map<String, Object?>.from(session.toMap())
          ..['user_id'] = targetUserId;
        await enqueue(
          operation: FocusSyncService.opFocusUpsert,
          entityId: session.id,
          taskListId: FocusSyncService.focusBucket,
          payload: payload,
        );
      }
    });

    return queuedCount;
  }

  /// Permanently deletes all SQLite records owned by `local_guest`.
  Future<void> discardLocalGuestData() async {
    final db = await _db.database;
    await db.transaction((txn) async {
      const tables = [
        'tasks',
        'task_lists',
        'trashed_tasks',
        'notes',
        'journals',
        'journal_templates',
        'habit_logs',
        'habits',
        'focus_sessions',
        'pending_mutations',
        'sessions',
      ];
      for (final table in tables) {
        await txn.delete(
          table,
          where: 'user_id = ?',
          whereArgs: const [_guestId],
        );
      }
    });
  }
}
