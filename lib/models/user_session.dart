import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Persisted identity and metadata for the currently signed-in Google account.
///
/// Short-lived OAuth2 bearer tokens are never stored in SQLite; they continue
/// to be managed securely by `google_sign_in` (Android Credential Manager).
/// Persisting this lightweight session record allows the app to launch directly
/// into the user's cached workspace in milliseconds and verify the Google
/// session silently in the background.
@immutable
class UserSession {
  const UserSession({
    required this.userId,
    required this.email,
    this.displayName,
    this.photoUrl,
    this.lastActiveListId,
    this.lastSignedInAt,
    this.lastVerifiedAt,
    this.hasCalendarAccess = false,
    this.isActive = true,
  });

  final String userId;
  final String email;
  final String? displayName;
  final String? photoUrl;
  final String? lastActiveListId;
  final DateTime? lastSignedInAt;
  final DateTime? lastVerifiedAt;
  final bool hasCalendarAccess;
  final bool isActive;

  static const String localGuestUserId = 'local_guest';

  bool get isLocalGuest => userId == localGuestUserId;

  String get effectiveDisplayName {
    if (isLocalGuest) return 'Local Mode';
    final trimmed = displayName?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    final atIndex = email.indexOf('@');
    if (atIndex > 0) return email.substring(0, atIndex);
    return 'Google Account';
  }

  factory UserSession.localGuest({String? lastActiveListId}) {
    final now = DateTime.now();
    return UserSession(
      userId: localGuestUserId,
      email: 'local@device',
      displayName: 'Local Mode',
      lastActiveListId: lastActiveListId,
      lastSignedInAt: now,
      lastVerifiedAt: now,
      hasCalendarAccess: false,
      isActive: true,
    );
  }

  factory UserSession.fromGoogleAccount(
    GoogleSignInAccount account, {
    String? lastActiveListId,
    DateTime? lastSignedInAt,
    DateTime? lastVerifiedAt,
    bool hasCalendarAccess = false,
  }) {
    final now = DateTime.now();
    return UserSession(
      userId: account.id,
      email: account.email,
      displayName: account.displayName,
      photoUrl: account.photoUrl,
      lastActiveListId: lastActiveListId,
      lastSignedInAt: lastSignedInAt ?? now,
      lastVerifiedAt: lastVerifiedAt ?? now,
      hasCalendarAccess: hasCalendarAccess,
      isActive: true,
    );
  }

  UserSession copyWith({
    String? userId,
    String? email,
    String? displayName,
    String? photoUrl,
    String? lastActiveListId,
    bool clearLastActiveListId = false,
    DateTime? lastSignedInAt,
    DateTime? lastVerifiedAt,
    bool? hasCalendarAccess,
    bool? isActive,
  }) {
    return UserSession(
      userId: userId ?? this.userId,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      lastActiveListId: clearLastActiveListId
          ? null
          : (lastActiveListId ?? this.lastActiveListId),
      lastSignedInAt: lastSignedInAt ?? this.lastSignedInAt,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
      hasCalendarAccess: hasCalendarAccess ?? this.hasCalendarAccess,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, Object?> toMap() => {
        'user_id': userId,
        'email': email,
        'display_name': displayName,
        'photo_url': photoUrl,
        'last_active_list_id': lastActiveListId,
        'last_signed_in_at': lastSignedInAt?.toIso8601String(),
        'last_verified_at': lastVerifiedAt?.toIso8601String(),
        'has_calendar_access': hasCalendarAccess ? 1 : 0,
        'is_active': isActive ? 1 : 0,
      };

  factory UserSession.fromMap(Map<String, Object?> map) {
    final lastSignedInRaw = map['last_signed_in_at'] as String?;
    final lastVerifiedRaw = map['last_verified_at'] as String?;
    return UserSession(
      userId: map['user_id'] as String,
      email: map['email'] as String,
      displayName: map['display_name'] as String?,
      photoUrl: map['photo_url'] as String?,
      lastActiveListId: map['last_active_list_id'] as String?,
      lastSignedInAt:
          lastSignedInRaw != null ? DateTime.tryParse(lastSignedInRaw) : null,
      lastVerifiedAt:
          lastVerifiedRaw != null ? DateTime.tryParse(lastVerifiedRaw) : null,
      hasCalendarAccess: (map['has_calendar_access'] as int? ?? 0) == 1,
      isActive: (map['is_active'] as int? ?? 1) == 1,
    );
  }
}
