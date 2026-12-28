import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Storage abstraction for the opaque `hhu_` backend session token.
abstract interface class SecureTokenStore {
  Future<String?> readSessionToken();
  Future<void> writeSessionToken(String token);
  Future<void> deleteSessionToken();
}

/// Production [SecureTokenStore] backed by Android Keystore / iOS Keychain
/// via `flutter_secure_storage`.
class FlutterSecureTokenStore implements SecureTokenStore {
  FlutterSecureTokenStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  static const String _sessionTokenKey = 'hihuu_backend_session_token_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readSessionToken() async {
    try {
      final token = await _storage.read(key: _sessionTokenKey);
      if (token == null || token.trim().isEmpty) return null;
      return token.trim();
    } catch (_) {
      // Android Keystore can become unreadable after backup/restore; clear the
      // corrupted entry so the user can sign in cleanly instead of crashing.
      await deleteSessionToken();
      return null;
    }
  }

  @override
  Future<void> writeSessionToken(String token) {
    return _storage.write(key: _sessionTokenKey, value: token);
  }

  @override
  Future<void> deleteSessionToken() async {
    try {
      await _storage.delete(key: _sessionTokenKey);
    } catch (_) {
      // Ignore cleanup failures if keystore entry is already missing/corrupted.
    }
  }
}

/// In-memory [SecureTokenStore] intended for unit tests.
@visibleForTesting
class InMemorySecureTokenStore implements SecureTokenStore {
  InMemorySecureTokenStore({String? initialToken}) : _token = initialToken;

  String? _token;

  @override
  Future<String?> readSessionToken() async => _token;

  @override
  Future<void> writeSessionToken(String token) async {
    _token = token;
  }

  @override
  Future<void> deleteSessionToken() async {
    _token = null;
  }
}
