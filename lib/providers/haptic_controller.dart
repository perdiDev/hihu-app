import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/haptic_feedback_model.dart';
import '../services/haptic_service.dart';

/// Persists and broadcasts user haptic feedback preferences and keeps
/// [HapticService.instance] synchronized.
class HapticController extends ChangeNotifier {
  HapticController({HapticService? service})
      : _service = service ?? HapticService.instance;

  static const String storageKey = 'haptic_settings_v1';

  final HapticService _service;

  HapticSettings _settings = HapticSettings.defaults();
  bool _loaded = false;

  HapticSettings get settings => _settings;
  bool get isLoaded => _loaded;
  bool get enabled => _settings.enabled;
  bool get vibrationEnabled => _settings.vibrationEnabled;
  bool get soundEnabled => _settings.soundEnabled;
  HapticIntensity get intensity => _settings.intensity;

  HapticPattern patternFor(HapticCategory category) =>
      _settings.patternFor(category);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      _settings = HapticSettings.decode(raw);
    } else {
      _settings = HapticSettings.defaults();
    }
    _service.updateSettings(_settings);
    _loaded = true;
    notifyListeners();
  }

  Future<void> setEnabled(bool enabled) async {
    if (_settings.enabled == enabled) return;
    await _apply(_settings.copyWith(enabled: enabled));
    if (enabled) {
      unawaited(_service.preview(HapticPattern.lightImpact));
    }
  }

  Future<void> setVibrationEnabled(bool vibrationEnabled) async {
    if (_settings.vibrationEnabled == vibrationEnabled) return;
    await _apply(_settings.copyWith(vibrationEnabled: vibrationEnabled));
    if (vibrationEnabled) {
      unawaited(
        _service.preview(
          HapticPattern.mediumImpact,
          vibrate: true,
          sound: false,
        ),
      );
    }
  }

  Future<void> setSoundEnabled(bool soundEnabled) async {
    if (_settings.soundEnabled == soundEnabled) return;
    await _apply(_settings.copyWith(soundEnabled: soundEnabled));
    if (soundEnabled) {
      unawaited(
        _service.preview(
          HapticPattern.success,
          vibrate: false,
          sound: true,
        ),
      );
    }
  }

  Future<void> setIntensity(HapticIntensity intensity) async {
    if (_settings.intensity == intensity) return;
    await _apply(_settings.copyWith(intensity: intensity));
    unawaited(_service.preview(HapticPattern.mediumImpact, intensity: intensity));
  }

  Future<void> setPattern(
    HapticCategory category,
    HapticPattern pattern,
  ) async {
    if (_settings.patternFor(category) == pattern) return;
    await _apply(_settings.withPattern(category, pattern));
    if (pattern != HapticPattern.none) {
      unawaited(_service.preview(pattern));
    }
  }

  Future<void> resetToDefaults() async {
    final defaults = HapticSettings.defaults();
    await _apply(defaults);
    unawaited(_service.preview(HapticPattern.success));
  }

  Future<void> trigger(HapticCategory category) => _service.trigger(category);

  Future<void> preview(HapticPattern pattern) => _service.preview(pattern);

  Future<void> _apply(HapticSettings next) async {
    _settings = next;
    _service.updateSettings(next);
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, next.encode());
  }
}
