import 'dart:convert';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/calendar_event_model.dart';
import '../models/focus_session_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_list_model.dart';
import '../models/task_priority.dart';
import '../models/task_recurrence.dart';
import '../models/task_status.dart';
import '../models/trash_item_model.dart';
import '../models/user_session.dart';
import 'google_tasks_service.dart';

part 'database/app_database_schema.dart';
part 'database/session_dao.dart';
part 'database/tasks_dao.dart';
part 'database/calendar_dao.dart';
part 'database/notes_and_focus_dao.dart';
part 'database/journals_dao.dart';
part 'database/habits_dao.dart';
part 'database/pending_mutations_dao.dart';

/// Singleton local SQLite database for offline-first session, task, calendar,
/// notes, and focus persistence.
///
/// Uses WAL journaling, foreign keys, indexed queries, and transactional batch
/// upserts so startup reads and single-task updates complete in a few
/// milliseconds without waiting for the network.
///
/// Domain queries are split into focused DAO extensions under
/// `lib/services/database/`.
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
  static const int schemaVersion = 16;

  final DatabaseFactory? _factory;
  final String? _customPath;

  Database? _db;
  Future<Database>? _openFuture;

  Future<Database> get database {
    final existing = _db;
    if (existing != null && existing.isOpen) {
      return Future.value(existing);
    }
    return _openFuture ??= _open().catchError((Object error, StackTrace stack) {
      _openFuture = null;
      Error.throwWithStackTrace(error, stack);
    });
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
            await db.rawQuery('PRAGMA busy_timeout = 5000');
            await db.rawQuery('PRAGMA journal_mode = WAL');
            await db.execute('PRAGMA synchronous = NORMAL');
          } catch (_) {
            // In-memory or restricted SQLite builds may ignore WAL mode.
          }
        },
        onCreate: _createAppDatabaseSchema,
        onUpgrade: _upgradeAppDatabaseSchema,
      ),
    );
    _db = db;
    return db;
  }

  Future<void> close() async {
    final db = _db;
    _db = null;
    _openFuture = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}
