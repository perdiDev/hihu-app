import 'dart:async';
import 'package:flutter/services.dart';
import '../models/haptic_feedback_model.dart';

/// Abstraction over platform haptic and sound primitives so feedback is easy to test.
abstract class HapticDriver {
  Future<void> selectionClick();
  Future<void> lightImpact();
  Future<void> mediumImpact();
  Future<void> heavyImpact();
  Future<void> vibrate();
  Future<void> delay(Duration duration);

  /// Optional native shortcut that plays both vibration and synthesized UI
  /// sound effects in one call. Returns `true` if handled natively.
  Future<bool> playNative({
    required HapticPattern pattern,
    required HapticIntensity intensity,
    required bool vibrate,
    required bool sound,
  }) async =>
      false;

  /// Plays a subtle fallback click sound when native audio is unavailable.
  Future<void> playClickSound() async {}
}

class MethodChannelHapticDriver extends HapticDriver {
  MethodChannelHapticDriver({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('com.perdidev.hihuu/haptics');

  final MethodChannel _channel;

  @override
  Future<bool> playNative({
    required HapticPattern pattern,
    required HapticIntensity intensity,
    required bool vibrate,
    required bool sound,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>('playPattern', {
        'pattern': pattern.id,
        'intensity': intensity.id,
        'vibrate': vibrate,
        'sound': sound,
      });
      return ok == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> playClickSound() => SystemSound.play(SystemSoundType.click);

  @override
  Future<void> selectionClick() => HapticFeedback.selectionClick();

  @override
  Future<void> lightImpact() => HapticFeedback.lightImpact();

  @override
  Future<void> mediumImpact() => HapticFeedback.mediumImpact();

  @override
  Future<void> heavyImpact() => HapticFeedback.heavyImpact();

  @override
  Future<void> vibrate() => HapticFeedback.vibrate();

  @override
  Future<void> delay(Duration duration) => Future<void>.delayed(duration);
}

/// Central haptic & tactile sound effect dispatcher respecting user preferences.
///
/// Widgets and callbacks can call [HapticService.selection],
/// [HapticService.completion], etc. directly without needing a [BuildContext].
class HapticService {
  HapticService({
    HapticDriver? driver,
    HapticSettings? initialSettings,
  })  : _driver = driver ?? MethodChannelHapticDriver(),
        _settings = initialSettings ?? HapticSettings.defaults();

  static HapticService instance = HapticService();

  HapticDriver _driver;
  HapticSettings _settings;

  HapticSettings get settings => _settings;

  void updateSettings(HapticSettings settings) {
    _settings = settings;
  }

  void setDriver(HapticDriver driver) {
    _driver = driver;
  }

  /// Convenience static helpers for semantic interactions.
  static Future<void> navigation() => instance.trigger(HapticCategory.navigation);
  static Future<void> selection() => instance.trigger(HapticCategory.selection);
  static Future<void> completion() => instance.trigger(HapticCategory.completion);
  static Future<void> action() => instance.trigger(HapticCategory.action);
  static Future<void> warning() => instance.trigger(HapticCategory.warning);
  static Future<void> game() => instance.trigger(HapticCategory.game);

  /// Fires the configured haptic/sound pattern for [category] if enabled.
  Future<void> trigger(HapticCategory category) async {
    if (!_settings.enabled) return;
    if (!_settings.vibrationEnabled && !_settings.soundEnabled) return;
    final pattern = _settings.patternFor(category);
    if (pattern == HapticPattern.none) return;
    await _play(
      pattern,
      intensity: _settings.intensity,
      vibrate: _settings.vibrationEnabled,
      sound: _settings.soundEnabled,
    );
  }

  /// Plays [pattern] immediately regardless of the master toggle (used in Settings).
  Future<void> preview(
    HapticPattern pattern, {
    HapticIntensity? intensity,
    bool? vibrate,
    bool? sound,
  }) async {
    if (pattern == HapticPattern.none) return;
    final useVibrate = vibrate ?? _settings.vibrationEnabled;
    final useSound = sound ?? _settings.soundEnabled;
    if (!useVibrate && !useSound) return;
    await _play(
      pattern,
      intensity: intensity ?? _settings.intensity,
      vibrate: useVibrate,
      sound: useSound,
    );
  }

  Future<void> _play(
    HapticPattern pattern, {
    required HapticIntensity intensity,
    required bool vibrate,
    required bool sound,
  }) async {
    try {
      final handledNatively = await _driver.playNative(
        pattern: pattern,
        intensity: intensity,
        vibrate: vibrate,
        sound: sound,
      );
      if (handledNatively) return;

      if (sound) {
        unawaited(_driver.playClickSound());
      }
      if (!vibrate) return;

      switch (pattern) {
        case HapticPattern.none:
          return;
        case HapticPattern.swipe:
          await _scaledImpact(HapticIntensity.light, intensity);
          return;
        case HapticPattern.selectionClick:
          await _driver.selectionClick();
          return;
        case HapticPattern.lightImpact:
          await _scaledImpact(HapticIntensity.light, intensity);
          return;
        case HapticPattern.mediumImpact:
          await _scaledImpact(HapticIntensity.medium, intensity);
          return;
        case HapticPattern.heavyImpact:
          await _scaledImpact(HapticIntensity.heavy, intensity);
          return;
        case HapticPattern.vibrate:
          await _driver.vibrate();
          return;
        case HapticPattern.doubleTap:
          await _scaledImpact(HapticIntensity.light, intensity);
          await _driver.delay(const Duration(milliseconds: 65));
          await _scaledImpact(HapticIntensity.light, intensity);
          return;
        case HapticPattern.success:
          await _scaledImpact(HapticIntensity.light, intensity);
          await _driver.delay(const Duration(milliseconds: 70));
          await _scaledImpact(HapticIntensity.medium, intensity);
          return;
        case HapticPattern.warning:
          await _scaledImpact(HapticIntensity.medium, intensity);
          await _driver.delay(const Duration(milliseconds: 90));
          await _scaledImpact(HapticIntensity.medium, intensity);
          return;
        case HapticPattern.error:
          await _scaledImpact(HapticIntensity.heavy, intensity);
          await _driver.delay(const Duration(milliseconds: 65));
          await _scaledImpact(HapticIntensity.medium, intensity);
          await _driver.delay(const Duration(milliseconds: 65));
          await _scaledImpact(HapticIntensity.light, intensity);
          return;
      }
    } catch (_) {
      // Haptics & sounds are best-effort; never crash on unsupported devices.
    }
  }

  /// Adjusts a base impact level according to the user's global [HapticIntensity].
  Future<void> _scaledImpact(
    HapticIntensity base,
    HapticIntensity global,
  ) async {
    final effective = switch (global) {
      HapticIntensity.light => switch (base) {
          HapticIntensity.light => HapticIntensity.light,
          HapticIntensity.medium => HapticIntensity.light,
          HapticIntensity.heavy => HapticIntensity.medium,
        },
      HapticIntensity.medium => base,
      HapticIntensity.heavy => switch (base) {
          HapticIntensity.light => HapticIntensity.medium,
          HapticIntensity.medium => HapticIntensity.heavy,
          HapticIntensity.heavy => HapticIntensity.heavy,
        },
    };

    switch (effective) {
      case HapticIntensity.light:
        await _driver.lightImpact();
      case HapticIntensity.medium:
        await _driver.mediumImpact();
      case HapticIntensity.heavy:
        await _driver.heavyImpact();
    }
  }
}
