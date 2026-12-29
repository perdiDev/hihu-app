import 'package:google_sign_in/google_sign_in.dart';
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

  Future<void> clearSession({String? userId}) {
    return _db.clearSessionAndUserData(userId: userId);
  }
}
