import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Abstraction for device biometric hardware checks and prompts.
abstract interface class BiometricAuthenticator {
  Future<bool> isAvailable();
  Future<bool> authenticate({required String reason});
}

class _LocalBiometricAuthenticator implements BiometricAuthenticator {
  _LocalBiometricAuthenticator({LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? LocalAuthentication();

  final LocalAuthentication _localAuth;

  @override
  Future<bool> isAvailable() async {
    try {
      final supported = await _localAuth.canCheckBiometrics;
      if (!supported) return false;
      final enrolled = await _localAuth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}

/// Storage abstraction for PIN lock secrets and lockout metadata.
abstract interface class NoteLockStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class _SecureNoteLockStore implements NoteLockStore {
  _SecureNoteLockStore({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
            );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) {
    return _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Ignore missing/corrupted keystore entries during cleanup.
    }
  }
}

@visibleForTesting
class InMemoryNoteLockStore implements NoteLockStore {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

enum PinVerifyStatus {
  success,
  wrongPin,
  lockedOut,
  notConfigured,
}

@immutable
class PinVerifyResult {
  const PinVerifyResult({
    required this.status,
    this.remainingAttempts,
    this.lockedFor,
  });

  final PinVerifyStatus status;
  final int? remainingAttempts;
  final Duration? lockedFor;

  bool get isSuccess => status == PinVerifyStatus.success;
}

/// Local PIN lock service for protecting private Notes.
///
/// Stores a salted PBKDF2-HMAC-SHA256 digest inside [FlutterSecureStorage]
/// (Android Keystore / iOS Keychain), migrates legacy Base64 SharedPreferences
/// entries automatically, and enforces progressive brute-force cooldowns.
class NoteLockService {
  NoteLockService._();

  static const String _recordKey = 'notes_lock_record_v2';
  static const String _attemptsKey = 'notes_lock_failed_attempts_v2';
  static const String _lockUntilKey = 'notes_lock_until_ms_v2';
  static const String _biometricEnabledKey = 'notes_lock_biometric_enabled_v2';
  static const String _configuredFlagKey = 'notes_lock_configured_v2';

  // Legacy SharedPreferences keys from v1 (Base64 obfuscation).
  static const String _legacyEnabledKey = 'notes_lock_enabled_v1';
  static const String _legacyPinKey = 'notes_lock_pin_v1';
  static const String _legacyPrefix = 'hihuu_note_lock::';

  static const int _currentVersion = 2;
  static const int _defaultIterations = 10000;
  static const int _saltLengthBytes = 16;
  static const int _derivedKeyLengthBytes = 32;
  static const int maxFailedAttempts = 5;
  static const int _baseLockoutSeconds = 30;
  static const int _maxLockoutSeconds = 15 * 60;

  static NoteLockStore _store = _SecureNoteLockStore();
  static BiometricAuthenticator _biometrics = _LocalBiometricAuthenticator();
  static DateTime Function() _nowFn = DateTime.now;
  static bool _skipLegacyMigrationForTesting = false;
  static bool _sessionUnlocked = false;
  static bool _biometricAuthInProgress = false;

  /// Incremented whenever lock configuration or session unlock state changes.
  static final ValueNotifier<int> stateVersion = ValueNotifier<int>(0);

  /// Whether the current in-memory app session has already verified the PIN
  /// or biometrics.
  static bool get isSessionUnlocked => _sessionUnlocked;

  /// Whether a system biometric authentication prompt is currently active.
  /// Used by lifecycle observers to avoid auto-locking mid-prompt.
  static bool get isBiometricAuthInProgress => _biometricAuthInProgress;

  /// Clears the in-memory unlock state so Notes require verification again.
  static void lockSession() {
    if (!_sessionUnlocked) return;
    _sessionUnlocked = false;
    stateVersion.value++;
  }

  /// Marks the current in-memory session as unlocked after verification.
  static void unlockSession() {
    if (_sessionUnlocked) return;
    _sessionUnlocked = true;
    stateVersion.value++;
  }

  @visibleForTesting
  static void configureForTesting({
    required NoteLockStore store,
    BiometricAuthenticator? biometrics,
    DateTime Function()? nowFn,
    bool skipLegacyMigration = true,
  }) {
    _store = store;
    _biometrics = biometrics ?? _LocalBiometricAuthenticator();
    _nowFn = nowFn ?? DateTime.now;
    _skipLegacyMigrationForTesting = skipLegacyMigration;
    _sessionUnlocked = false;
    _biometricAuthInProgress = false;
  }

  @visibleForTesting
  static void resetForTesting() {
    _store = _SecureNoteLockStore();
    _biometrics = _LocalBiometricAuthenticator();
    _nowFn = DateTime.now;
    _skipLegacyMigrationForTesting = false;
    _sessionUnlocked = false;
    _biometricAuthInProgress = false;
  }

  static Future<bool> isBiometricAvailable() => _biometrics.isAvailable();

  static Future<bool> isBiometricEnabled() async {
    final raw = await _store.read(_biometricEnabledKey);
    return raw == '1';
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled) {
      await _store.write(_biometricEnabledKey, '1');
    } else {
      await _store.delete(_biometricEnabledKey);
    }
    stateVersion.value++;
  }

  /// Prompts the user for biometric authentication when enabled and available.
  ///
  /// Returns `true` and unlocks the session on success. Returns `false` if
  /// disabled, unavailable, canceled, or failed so callers can fall back to
  /// the Notes PIN.
  static Future<bool> authenticateWithBiometrics({
    String reason = 'Verifikasi biometrik untuk membuka Notes',
    bool requireEnabled = true,
  }) async {
    if (requireEnabled && !await isBiometricEnabled()) return false;
    if (!await isBiometricAvailable()) return false;
    _biometricAuthInProgress = true;
    try {
      final ok = await _biometrics.authenticate(reason: reason);
      if (ok && requireEnabled) {
        await _resetLockout();
        _sessionUnlocked = true;
        stateVersion.value++;
      }
      return ok;
    } finally {
      _biometricAuthInProgress = false;
    }
  }

  static Future<bool> isEnabled() async {
    final existing = await _store.read(_recordKey);
    if (existing != null && existing.isNotEmpty) return true;
    if (await _migrateLegacyIfNeeded()) return true;
    // Fail-closed: if the non-secret configured flag is set but Keystore
    // returned null (e.g. transient Keystore error), keep Notes locked.
    return _isConfiguredFlagSet();
  }

  static Future<void> setPin(String pin) async {
    final trimmed = pin.trim();
    if (trimmed.length < 4 || !RegExp(r'^\d+$').hasMatch(trimmed)) {
      throw ArgumentError('PIN minimal 4 digit angka.');
    }
    final salt = _randomBytes(_saltLengthBytes);
    final hash = _pbkdf2HmacSha256(
      utf8.encode(trimmed),
      salt,
      _defaultIterations,
      _derivedKeyLengthBytes,
    );
    final record = jsonEncode(<String, Object>{
      'v': _currentVersion,
      'iter': _defaultIterations,
      'salt': base64UrlEncode(salt),
      'hash': base64UrlEncode(hash),
    });
    await _store.write(_recordKey, record);
    await _setConfiguredFlag(true);
    await _resetLockout();
    await _clearLegacyPrefs();
    _sessionUnlocked = true;
    stateVersion.value++;
  }

  static Future<bool> verifyPin(String pin) async {
    final result = await verifyPinDetailed(pin);
    return result.isSuccess;
  }

  static Future<Duration?> remainingLockout() async {
    final raw = await _store.read(_lockUntilKey);
    if (raw == null || raw.isEmpty) return null;
    final untilMs = int.tryParse(raw);
    if (untilMs == null) return null;
    final nowMs = _nowFn().millisecondsSinceEpoch;
    final diff = untilMs - nowMs;
    if (diff <= 0) return null;
    return Duration(milliseconds: diff);
  }

  static Future<PinVerifyResult> verifyPinDetailed(String pin) async {
    final lockout = await remainingLockout();
    if (lockout != null) {
      return PinVerifyResult(
        status: PinVerifyStatus.lockedOut,
        lockedFor: lockout,
        remainingAttempts: 0,
      );
    }

    var rawRecord = await _store.read(_recordKey);
    if (rawRecord == null || rawRecord.isEmpty) {
      final migrated = await _migrateLegacyIfNeeded();
      if (!migrated) {
        if (await _isConfiguredFlagSet()) {
          return const PinVerifyResult(status: PinVerifyStatus.wrongPin);
        }
        return const PinVerifyResult(status: PinVerifyStatus.notConfigured);
      }
      rawRecord = await _store.read(_recordKey);
      if (rawRecord == null || rawRecord.isEmpty) {
        return const PinVerifyResult(status: PinVerifyStatus.wrongPin);
      }
    }

    Map<String, Object?>? decoded;
    try {
      final parsed = jsonDecode(rawRecord);
      if (parsed is Map) {
        decoded = parsed.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      return const PinVerifyResult(status: PinVerifyStatus.notConfigured);
    }

    final saltB64 = decoded?['salt'] as String?;
    final hashB64 = decoded?['hash'] as String?;
    final iter = (decoded?['iter'] as num?)?.toInt() ?? _defaultIterations;
    if (saltB64 == null || hashB64 == null || iter <= 0) {
      return const PinVerifyResult(status: PinVerifyStatus.notConfigured);
    }

    final Uint8List salt;
    final Uint8List expectedHash;
    try {
      salt = base64Url.decode(saltB64);
      expectedHash = base64Url.decode(hashB64);
    } on FormatException {
      return const PinVerifyResult(status: PinVerifyStatus.notConfigured);
    }
    if (salt.isEmpty || expectedHash.isEmpty) {
      return const PinVerifyResult(status: PinVerifyStatus.notConfigured);
    }
    final actualHash = _pbkdf2HmacSha256(
      utf8.encode(pin.trim()),
      salt,
      iter,
      expectedHash.length,
    );

    if (_constantTimeEquals(actualHash, expectedHash)) {
      await _resetLockout();
      _sessionUnlocked = true;
      stateVersion.value++;
      return const PinVerifyResult(status: PinVerifyStatus.success);
    }

    final prevAttempts = int.tryParse(await _store.read(_attemptsKey) ?? '') ?? 0;
    final nextAttempts = prevAttempts + 1;
    await _store.write(_attemptsKey, '$nextAttempts');

    if (nextAttempts >= maxFailedAttempts) {
      final exponent = nextAttempts - maxFailedAttempts;
      final seconds = (_baseLockoutSeconds * (1 << exponent.clamp(0, 6)))
          .clamp(_baseLockoutSeconds, _maxLockoutSeconds);
      final lockUntilMs =
          _nowFn().millisecondsSinceEpoch + seconds * 1000;
      await _store.write(_lockUntilKey, '$lockUntilMs');
      return PinVerifyResult(
        status: PinVerifyStatus.lockedOut,
        remainingAttempts: 0,
        lockedFor: Duration(seconds: seconds),
      );
    }

    return PinVerifyResult(
      status: PinVerifyStatus.wrongPin,
      remainingAttempts: maxFailedAttempts - nextAttempts,
    );
  }

  static Future<void> disable() async {
    await _store.delete(_recordKey);
    await _store.delete(_biometricEnabledKey);
    await _setConfiguredFlag(false);
    await _resetLockout();
    await _clearLegacyPrefs();
    _sessionUnlocked = false;
    stateVersion.value++;
  }

  static Future<bool> _isConfiguredFlagSet() async {
    if (_skipLegacyMigrationForTesting) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_configuredFlagKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _setConfiguredFlag(bool configured) async {
    if (_skipLegacyMigrationForTesting) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (configured) {
        await prefs.setBool(_configuredFlagKey, true);
      } else {
        await prefs.remove(_configuredFlagKey);
      }
    } catch (_) {
      // Non-fatal flag persistence error.
    }
  }

  static Future<void> _resetLockout() async {
    await _store.delete(_attemptsKey);
    await _store.delete(_lockUntilKey);
  }

  static Future<bool> _migrateLegacyIfNeeded() async {
    if (_skipLegacyMigrationForTesting) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_legacyEnabledKey) ?? false;
      final encoded = prefs.getString(_legacyPinKey);
      if (!enabled || encoded == null || encoded.isEmpty) return false;

      final decoded = utf8.decode(base64Url.decode(encoded));
      if (!decoded.startsWith(_legacyPrefix)) {
        await _clearLegacyPrefs();
        return false;
      }
      final pin = decoded.substring(_legacyPrefix.length).trim();
      if (pin.length < 4 || !RegExp(r'^\d+$').hasMatch(pin)) {
        await _clearLegacyPrefs();
        return false;
      }
      await setPin(pin);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _clearLegacyPrefs() async {
    if (_skipLegacyMigrationForTesting) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_legacyEnabledKey);
      await prefs.remove(_legacyPinKey);
    } catch (_) {
      // Ignore SharedPreferences cleanup failures.
    }
  }

  static Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  /// Standard PBKDF2 (RFC 2898) using HMAC-SHA256.
  static Uint8List _pbkdf2HmacSha256(
    List<int> password,
    List<int> salt,
    int iterations,
    int keyLength,
  ) {
    final hmac = Hmac(sha256, password);
    const blockLen = 32; // SHA-256 digest length in bytes
    final blocks = (keyLength + blockLen - 1) ~/ blockLen;
    final output = BytesBuilder(copy: false);

    for (var blockIndex = 1; blockIndex <= blocks; blockIndex++) {
      final blockBytes = Uint8List(salt.length + 4)
        ..setRange(0, salt.length, salt)
        ..[salt.length] = (blockIndex >> 24) & 0xff
        ..[salt.length + 1] = (blockIndex >> 16) & 0xff
        ..[salt.length + 2] = (blockIndex >> 8) & 0xff
        ..[salt.length + 3] = blockIndex & 0xff;

      var u = Uint8List.fromList(hmac.convert(blockBytes).bytes);
      final t = Uint8List.fromList(u);

      for (var i = 1; i < iterations; i++) {
        u = Uint8List.fromList(hmac.convert(u).bytes);
        for (var j = 0; j < blockLen; j++) {
          t[j] ^= u[j];
        }
      }
      output.add(t);
    }

    return Uint8List.fromList(output.toBytes().sublist(0, keyLength));
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
