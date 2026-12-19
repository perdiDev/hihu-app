import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/user_session.dart';

void main() {
  group('UserSession', () {
    test('round-trips through toMap and fromMap', () {
      final signedInAt = DateTime(2026, 12, 19, 10, 30);
      final verifiedAt = DateTime(2026, 12, 19, 12, 45);
      final session = UserSession(
        userId: 'google-123',
        email: 'user@example.com',
        displayName: 'Test User',
        photoUrl: 'https://example.com/photo.png',
        lastActiveListId: 'list-1',
        lastSignedInAt: signedInAt,
        lastVerifiedAt: verifiedAt,
        hasCalendarAccess: true,
        isActive: true,
      );

      final restored = UserSession.fromMap(session.toMap());

      expect(restored.userId, 'google-123');
      expect(restored.email, 'user@example.com');
      expect(restored.displayName, 'Test User');
      expect(restored.photoUrl, 'https://example.com/photo.png');
      expect(restored.lastActiveListId, 'list-1');
      expect(restored.lastSignedInAt, signedInAt);
      expect(restored.lastVerifiedAt, verifiedAt);
      expect(restored.hasCalendarAccess, isTrue);
      expect(restored.isActive, isTrue);
    });

    test('effectiveDisplayName falls back to email prefix when blank', () {
      const session = UserSession(
        userId: 'u1',
        email: 'perdidev@gmail.com',
        displayName: '   ',
      );
      expect(session.effectiveDisplayName, 'perdidev');
    });

    test('copyWith can clear lastActiveListId', () {
      const session = UserSession(
        userId: 'u1',
        email: 'a@b.com',
        lastActiveListId: 'list-1',
      );
      final cleared = session.copyWith(clearLastActiveListId: true);
      expect(cleared.lastActiveListId, isNull);
    });
  });
}
