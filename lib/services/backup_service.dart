import 'dart:convert';
import '../models/focus_session_model.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../models/journal_entry_model.dart';
import '../models/journal_template_model.dart';
import '../models/note_model.dart';
import 'app_database.dart';

class BackupResult {
  const BackupResult({
    required this.notesCount,
    required this.focusSessionsCount,
    this.habitsCount = 0,
    this.journalsCount = 0,
  });

  final int notesCount;
  final int focusSessionsCount;
  final int habitsCount;
  final int journalsCount;
}

class ParsedBackup {
  const ParsedBackup({
    required this.version,
    required this.notes,
    required this.focusSessions,
    this.habits = const [],
    this.habitLogs = const [],
    this.journalTemplates = const [],
    this.journals = const [],
    this.workspace,
    this.exportedAt,
  });

  final int version;
  final DateTime? exportedAt;
  final List<NoteModel> notes;
  final List<FocusSessionModel> focusSessions;
  final List<HabitModel> habits;
  final List<HabitLogModel> habitLogs;
  final List<JournalTemplateModel> journalTemplates;
  final List<JournalEntryModel> journals;
  final Map<String, Object?>? workspace;
}

/// Local JSON backup & restore for user-owned app data (notes, focus sessions,
/// habits, and journals).
///
/// Validates the backup envelope and every record before performing an atomic
/// transactional write into SQLite so malformed backups never leave partial
/// state behind.
class BackupService {
  BackupService({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  static const String appId = 'hihuu';
  static const int formatVersion = 3;
  static const int minSupportedVersion = 1;

  Future<String> exportBackupJson(
    String userId, {
    Map<String, Object?>? workspace,
    bool includeLocked = false,
  }) async {
    final allNotes = await _db.getNotes(userId);
    final notes = includeLocked
        ? allNotes
        : allNotes.where((n) => !n.isLocked).toList(growable: false);
    final sessions = await _db.getFocusSessionsSince(
      userId,
      DateTime(2000, 1, 1),
    );
    final habits = await _db.getHabits(userId);
    final habitLogs = await _db.getHabitLogs(userId);
    final journalTemplates = await _db.getJournalTemplates(userId);
    final allJournals = await _db.getJournals(userId);
    final journals = includeLocked
        ? allJournals
        : allJournals.where((j) => !j.isLocked).toList(growable: false);

    final payload = <String, Object?>{
      'app': appId,
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'notes': notes.map((n) => n.toMap(userId)).toList(),
      'focusSessions': sessions.map((s) => s.toMap()).toList(),
      'habits': habits.map((h) => h.toMap(overrideUserId: userId)).toList(),
      'habitLogs':
          habitLogs.map((l) => l.toMap(overrideUserId: userId)).toList(),
      'journalTemplates':
          journalTemplates.map((t) => t.toMap(userId)).toList(),
      'journals': journals.map((j) => j.toMap(userId)).toList(),
      if (workspace != null) 'workspace': workspace,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Parses and validates [rawJson] without modifying the database.
  static ParsedBackup parseAndValidateBackupJson(
    String userId,
    String rawJson,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } on FormatException catch (e) {
      throw FormatException('JSON backup tidak dapat dibaca: ${e.message}');
    }
    if (decoded is! Map) {
      throw const FormatException('Format backup JSON tidak valid.');
    }
    final root = decoded.map((k, v) => MapEntry(k.toString(), v));

    final app = root['app'];
    if (app != appId) {
      throw const FormatException(
        'File backup bukan berasal dari aplikasi hihuu.',
      );
    }

    final versionRaw = root['version'];
    if (versionRaw is! int) {
      throw const FormatException('Versi backup tidak valid atau hilang.');
    }
    if (versionRaw < minSupportedVersion || versionRaw > formatVersion) {
      throw FormatException(
        'Versi backup ($versionRaw) tidak didukung. Versi maksimal: $formatVersion.',
      );
    }

    final exportedAtRaw = root['exportedAt'];
    final exportedAt =
        exportedAtRaw is String ? DateTime.tryParse(exportedAtRaw) : null;

    final notes = <NoteModel>[];
    final notesRaw = root['notes'];
    if (notesRaw != null && notesRaw is! List) {
      throw const FormatException('Field "notes" harus berupa array.');
    }
    if (notesRaw is List) {
      for (var i = 0; i < notesRaw.length; i++) {
        final item = notesRaw[i];
        if (item is! Map) {
          throw FormatException('Data note pada indeks $i tidak valid.');
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException('Note pada indeks $i tidak memiliki ID valid.');
        }
        try {
          notes.add(NoteModel.fromMap(map));
        } catch (e) {
          throw FormatException('Gagal membaca note pada indeks $i: $e');
        }
      }
    }

    final sessions = <FocusSessionModel>[];
    final sessionsRaw = root['focusSessions'];
    if (sessionsRaw != null && sessionsRaw is! List) {
      throw const FormatException('Field "focusSessions" harus berupa array.');
    }
    if (sessionsRaw is List) {
      for (var i = 0; i < sessionsRaw.length; i++) {
        final item = sessionsRaw[i];
        if (item is! Map) {
          throw FormatException(
            'Data sesi fokus pada indeks $i tidak valid.',
          );
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException(
            'Sesi fokus pada indeks $i tidak memiliki ID valid.',
          );
        }
        map['user_id'] = userId;
        try {
          sessions.add(FocusSessionModel.fromMap(map));
        } catch (e) {
          throw FormatException('Gagal membaca sesi fokus pada indeks $i: $e');
        }
      }
    }

    final habits = <HabitModel>[];
    final habitsRaw = root['habits'];
    if (habitsRaw != null && habitsRaw is! List) {
      throw const FormatException('Field "habits" harus berupa array.');
    }
    if (habitsRaw is List) {
      for (var i = 0; i < habitsRaw.length; i++) {
        final item = habitsRaw[i];
        if (item is! Map) {
          throw FormatException('Data habit pada indeks $i tidak valid.');
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException('Habit pada indeks $i tidak memiliki ID valid.');
        }
        map['user_id'] = userId;
        try {
          habits.add(HabitModel.fromMap(map));
        } catch (e) {
          throw FormatException('Gagal membaca habit pada indeks $i: $e');
        }
      }
    }

    final habitLogs = <HabitLogModel>[];
    final habitLogsRaw = root['habitLogs'];
    if (habitLogsRaw != null && habitLogsRaw is! List) {
      throw const FormatException('Field "habitLogs" harus berupa array.');
    }
    if (habitLogsRaw is List) {
      for (var i = 0; i < habitLogsRaw.length; i++) {
        final item = habitLogsRaw[i];
        if (item is! Map) {
          throw FormatException('Data log habit pada indeks $i tidak valid.');
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException(
            'Log habit pada indeks $i tidak memiliki ID valid.',
          );
        }
        map['user_id'] = userId;
        try {
          habitLogs.add(HabitLogModel.fromMap(map));
        } catch (e) {
          throw FormatException('Gagal membaca log habit pada indeks $i: $e');
        }
      }
    }

    final journalTemplates = <JournalTemplateModel>[];
    final templatesRaw = root['journalTemplates'];
    if (templatesRaw != null && templatesRaw is! List) {
      throw const FormatException(
        'Field "journalTemplates" harus berupa array.',
      );
    }
    if (templatesRaw is List) {
      for (var i = 0; i < templatesRaw.length; i++) {
        final item = templatesRaw[i];
        if (item is! Map) {
          throw FormatException(
            'Data template journal pada indeks $i tidak valid.',
          );
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException(
            'Template journal pada indeks $i tidak memiliki ID valid.',
          );
        }
        try {
          journalTemplates.add(JournalTemplateModel.fromMap(map));
        } catch (e) {
          throw FormatException(
            'Gagal membaca template journal pada indeks $i: $e',
          );
        }
      }
    }

    final journals = <JournalEntryModel>[];
    final journalsRaw = root['journals'];
    if (journalsRaw != null && journalsRaw is! List) {
      throw const FormatException('Field "journals" harus berupa array.');
    }
    if (journalsRaw is List) {
      for (var i = 0; i < journalsRaw.length; i++) {
        final item = journalsRaw[i];
        if (item is! Map) {
          throw FormatException('Data journal pada indeks $i tidak valid.');
        }
        final map = item.map((k, v) => MapEntry(k.toString(), v));
        final id = map['id'];
        if (id is! String || id.trim().isEmpty) {
          throw FormatException(
            'Journal pada indeks $i tidak memiliki ID valid.',
          );
        }
        try {
          journals.add(JournalEntryModel.fromMap(map));
        } catch (e) {
          throw FormatException('Gagal membaca journal pada indeks $i: $e');
        }
      }
    }

    final workspaceRaw = root['workspace'];
    final workspace = workspaceRaw is Map
        ? workspaceRaw.map((k, v) => MapEntry(k.toString(), v))
        : null;

    return ParsedBackup(
      version: versionRaw,
      exportedAt: exportedAt,
      notes: notes,
      focusSessions: sessions,
      habits: habits,
      habitLogs: habitLogs,
      journalTemplates: journalTemplates,
      journals: journals,
      workspace: workspace,
    );
  }

  Future<BackupResult> importBackupJson(String userId, String rawJson) async {
    final parsed = parseAndValidateBackupJson(userId, rawJson);
    await _db.importBackupData(
      userId,
      notes: parsed.notes,
      focusSessions: parsed.focusSessions,
      habits: parsed.habits,
      habitLogs: parsed.habitLogs,
      journalTemplates: parsed.journalTemplates,
      journals: parsed.journals,
    );
    return BackupResult(
      notesCount: parsed.notes.length,
      focusSessionsCount: parsed.focusSessions.length,
      habitsCount: parsed.habits.length,
      journalsCount: parsed.journals.length,
    );
  }
}
