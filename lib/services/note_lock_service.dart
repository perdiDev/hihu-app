import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Local PIN lock service for protecting private Notes.
class NoteLockService {
  NoteLockService._();

  static const String _enabledKey = 'notes_lock_enabled_v1';
  static const String _pinHashKey = 'notes_lock_pin_v1';

  static String _obfuscate(String pin) {
    final bytes = utf8.encode('hihuu_note_lock::$pin');
    return base64UrlEncode(bytes);
  }

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  static Future<void> setPin(String pin) async {
    final trimmed = pin.trim();
    if (trimmed.length < 4) {
      throw ArgumentError('PIN minimal 4 digit.');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pinHashKey, _obfuscate(trimmed));
    await prefs.setBool(_enabledKey, true);
  }

  static Future<bool> verifyPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_pinHashKey);
    if (stored == null || stored.isEmpty) return false;
    return stored == _obfuscate(pin.trim());
  }

  static Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, false);
    await prefs.remove(_pinHashKey);
  }
}
