import 'dart:convert';
import '../models/focus_session_model.dart';
import '../models/note_model.dart';
import 'app_database.dart';

class BackupResult {
  const BackupResult({
    required this.notesCount,
    required this.focusSessionsCount,
  });

  final int notesCount;
  final int focusSessionsCount;
}

/// Local JSON backup & restore for user-owned app data (notes & focus sessions).
class BackupService {
  BackupService({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  static const int formatVersion = 1;

  Future<String> exportBackupJson(String userId) async {
    final notes = await _db.getNotes(userId);
    final sessions = await _db.getFocusSessionsSince(
      userId,
      DateTime(2000, 1, 1),
    );

    final payload = <String, Object?>{
      'app': 'hihuu',
      'version': formatVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'notes': notes.map((n) => n.toMap(userId)).toList(),
      'focusSessions': sessions.map((s) => s.toMap()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<BackupResult> importBackupJson(String userId, String rawJson) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Format backup JSON tidak valid.');
    }

    var notesCount = 0;
    final notesList = decoded['notes'];
    if (notesList is List) {
      for (final item in notesList) {
        if (item is Map) {
          final map = item.cast<String, Object?>();
          final note = NoteModel.fromMap(map);
          await _db.upsertNote(userId, note);
          notesCount++;
        }
      }
    }

    var sessionsCount = 0;
    final sessionsList = decoded['focusSessions'];
    if (sessionsList is List) {
      for (final item in sessionsList) {
        if (item is Map) {
          final map = Map<String, Object?>.from(item.cast<String, Object?>());
          map['user_id'] = userId;
          final session = FocusSessionModel.fromMap(map);
          await _db.insertFocusSession(session);
          sessionsCount++;
        }
      }
    }

    return BackupResult(
      notesCount: notesCount,
      focusSessionsCount: sessionsCount,
    );
  }
}
