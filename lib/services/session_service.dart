import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_session.dart';
import 'app_database.dart';

/// Manages the persisted local user session backed by [AppDatabase].
///
/// The session record lets the app boot straight into cached tasks and calendar
/// data without blocking on network calls or Google Sign-In dialogs.
class SessionService {
  SessionService({AppDatabase? database})
      : _db = database ?? AppDatabase.instance;

  final AppDatabase _db;

  Future<UserSession?> loadActiveSession() => _db.getActiveSession();

  Future<UserSession> saveFromGoogleAccount(
    GoogleSignInAccount account, {
    String? lastActiveListId,
    bool hasCalendarAccess = false,
  }) async {
    final existing = await _db.getActiveSession();
    final sameUser = existing != null && existing.userId == account.id;
    final now = DateTime.now();

    final session = UserSession.fromGoogleAccount(
      account,
      lastActiveListId:
          lastActiveListId ?? (sameUser ? existing.lastActiveListId : null),
      lastSignedInAt: sameUser ? (existing.lastSignedInAt ?? now) : now,
      lastVerifiedAt: now,
      hasCalendarAccess:
          hasCalendarAccess || (sameUser && existing.hasCalendarAccess),
    );

    await _db.saveSession(session);
    return session;
  }

  Future<UserSession> saveLocalGuest({String? lastActiveListId}) async {
    final session = UserSession.localGuest(lastActiveListId: lastActiveListId);
    await _db.saveSession(session);
    return session;
  }

  Future<void> setLastActiveList(String userId, String listId) {
    return _db.updateSessionLastActiveList(userId, listId);
  }

  Future<void> setCalendarAccess(String userId, bool granted) {
    return _db.updateSessionCalendarAccess(userId, granted);
  }

  Future<void> markVerified(String userId) {
    return _db.touchSessionVerified(userId, DateTime.now());
  }

  static const List<String> _syncCursorPrefixes = [
    'notes_sync_cursor_',
    'journals_sync_cursor_',
    'journal_templates_sync_cursor_',
    'habits_sync_cursor_',
    'habit_logs_sync_cursor_',
    'focus_sync_cursor_',
    'native_workspace_tasks_cursor_v1:',
  ];

  Future<void> clearSession({String? userId}) async {
    await _db.clearSessionAndUserData(userId: userId);
    await _clearSyncCursors(userId: userId);
  }

  static Future<void> _clearSyncCursors({String? userId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (userId != null && userId.isNotEmpty) {
        for (final prefix in _syncCursorPrefixes) {
          await prefs.remove('$prefix$userId');
        }
      } else {
        final keys = prefs.getKeys().toList(growable: false);
        for (final key in keys) {
          if (_syncCursorPrefixes.any(key.startsWith)) {
            await prefs.remove(key);
          }
        }
      }
    } catch (e) {
      debugPrint('SessionService._clearSyncCursors failed: $e');
    }
  }
}
