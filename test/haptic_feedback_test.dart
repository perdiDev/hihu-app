import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/models/haptic_feedback_model.dart';
import 'package:hihuu/providers/haptic_controller.dart';
import 'package:hihuu/services/haptic_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHapticDriver extends HapticDriver {
  _FakeHapticDriver({this.nativeHandled = false});

  final bool nativeHandled;
  final List<String> events = [];

  @override
  Future<bool> playNative({
    required HapticPattern pattern,
    required HapticIntensity intensity,
    required bool vibrate,
    required bool sound,
  }) async {
    if (!nativeHandled) return false;
    events.add('native:${pattern.id}:${intensity.id}:v=$vibrate:s=$sound');
    return true;
  }

  @override
  Future<void> playClickSound() async => events.add('clickSound');

  @override
  Future<void> selectionClick() async => events.add('selectionClick');

  @override
  Future<void> lightImpact() async => events.add('lightImpact');

  @override
  Future<void> mediumImpact() async => events.add('mediumImpact');

  @override
  Future<void> heavyImpact() async => events.add('heavyImpact');

  @override
  Future<void> vibrate() async => events.add('vibrate');

  @override
  Future<void> delay(Duration duration) async =>
      events.add('delay:${duration.inMilliseconds}');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HapticSettings', () {
    test('defaults enable both vibration and sound with distinct patterns', () {
      final settings = HapticSettings.defaults();
      expect(settings.enabled, isTrue);
      expect(settings.vibrationEnabled, isTrue);
      expect(settings.soundEnabled, isTrue);
      expect(settings.intensity, HapticIntensity.medium);
      expect(settings.isDefault, isTrue);
      expect(
        settings.patternFor(HapticCategory.navigation),
        HapticPattern.swipe,
      );
      expect(
        settings.patternFor(HapticCategory.completion),
        HapticPattern.success,
      );
      expect(
        settings.patternFor(HapticCategory.warning),
        HapticPattern.error,
      );
      expect(
        settings.patternFor(HapticCategory.action),
        HapticPattern.lightImpact,
      );
      expect(
        settings.patternFor(HapticCategory.game),
        HapticPattern.mediumImpact,
      );
    });

    test('encode/decode round-trips custom settings including toggles', () {
      final custom = HapticSettings.defaults()
          .copyWith(
            enabled: false,
            vibrationEnabled: false,
            soundEnabled: true,
            intensity: HapticIntensity.heavy,
          )
          .withPattern(HapticCategory.completion, HapticPattern.doubleTap)
          .withPattern(HapticCategory.game, HapticPattern.none);

      expect(custom.isDefault, isFalse);

      final decoded = HapticSettings.decode(custom.encode());
      expect(decoded, equals(custom));
    });

    test('decode falls back to defaults on invalid JSON', () {
      final decoded = HapticSettings.decode('{not valid json');
      expect(decoded, equals(HapticSettings.defaults()));
    });
  });

  group('HapticService (native driver)', () {
    test('delegates vibration and sound flags to native driver', () async {
      final driver = _FakeHapticDriver(nativeHandled: true);
      final service = HapticService(
        driver: driver,
        initialSettings: HapticSettings.defaults(),
      );

      await service.trigger(HapticCategory.completion);
      expect(driver.events, ['native:success:medium:v=true:s=true']);

      driver.events.clear();
      await service.trigger(HapticCategory.navigation);
      expect(driver.events, ['native:swipe:medium:v=true:s=true']);

      driver.events.clear();
      service.updateSettings(
        HapticSettings.defaults().copyWith(
          vibrationEnabled: false,
          soundEnabled: true,
        ),
      );
      await service.trigger(HapticCategory.selection);
      expect(driver.events, ['native:selectionClick:medium:v=false:s=true']);

      driver.events.clear();
      service.updateSettings(
        HapticSettings.defaults().copyWith(
          vibrationEnabled: false,
          soundEnabled: false,
        ),
      );
      await service.trigger(HapticCategory.action);
      expect(driver.events, isEmpty);
    });
  });

  group('HapticService (fallback driver)', () {
    late _FakeHapticDriver driver;
    late HapticService service;

    setUp(() {
      driver = _FakeHapticDriver(nativeHandled: false);
      service = HapticService(
        driver: driver,
        initialSettings: HapticSettings.defaults(),
      );
    });

    test('suppresses all triggers when disabled', () async {
      service.updateSettings(HapticSettings.defaults().copyWith(enabled: false));
      for (final category in HapticCategory.values) {
        await service.trigger(category);
      }
      expect(driver.events, isEmpty);
    });

    test('preview still plays when master toggle is disabled', () async {
      service.updateSettings(HapticSettings.defaults().copyWith(enabled: false));
      await service.preview(HapticPattern.selectionClick);
      expect(driver.events, ['clickSound', 'selectionClick']);
    });

    test('plays composed success, warning, doubleTap, and error patterns',
        () async {
      await service.preview(HapticPattern.success, sound: false);
      expect(driver.events, ['lightImpact', 'delay:70', 'mediumImpact']);

      driver.events.clear();
      await service.preview(HapticPattern.doubleTap, sound: false);
      expect(driver.events, ['lightImpact', 'delay:65', 'lightImpact']);

      driver.events.clear();
      await service.preview(HapticPattern.warning, sound: false);
      expect(driver.events, ['mediumImpact', 'delay:90', 'mediumImpact']);

      driver.events.clear();
      await service.preview(HapticPattern.error, sound: false);
      expect(driver.events, [
        'heavyImpact',
        'delay:65',
        'mediumImpact',
        'delay:65',
        'lightImpact',
      ]);
    });

    test('scales impact intensity globally', () async {
      service.updateSettings(
        HapticSettings.defaults().copyWith(
          intensity: HapticIntensity.light,
          soundEnabled: false,
        ),
      );
      await service.preview(HapticPattern.heavyImpact);
      await service.preview(HapticPattern.mediumImpact);
      expect(driver.events, ['mediumImpact', 'lightImpact']);

      driver.events.clear();
      service.updateSettings(
        HapticSettings.defaults().copyWith(
          intensity: HapticIntensity.heavy,
          soundEnabled: false,
        ),
      );
      await service.preview(HapticPattern.lightImpact);
      await service.preview(HapticPattern.mediumImpact);
      expect(driver.events, ['mediumImpact', 'heavyImpact']);
    });

    test('sound-only fallback plays click sound without vibrating', () async {
      service.updateSettings(
        HapticSettings.defaults().copyWith(
          vibrationEnabled: false,
          soundEnabled: true,
        ),
      );
      await service.trigger(HapticCategory.navigation);
      expect(driver.events, ['clickSound']);
    });
  });

  group('HapticController', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists enabled, vibration, sound, intensity, and pattern changes',
        () async {
      final driver = _FakeHapticDriver(nativeHandled: true);
      final service = HapticService(driver: driver);
      final controller = HapticController(service: service);

      await controller.load();
      expect(controller.enabled, isTrue);
      expect(controller.vibrationEnabled, isTrue);
      expect(controller.soundEnabled, isTrue);
      expect(controller.intensity, HapticIntensity.medium);

      await controller.setEnabled(false);
      await controller.setVibrationEnabled(false);
      await controller.setSoundEnabled(true);
      await controller.setIntensity(HapticIntensity.heavy);
      await controller.setPattern(HapticCategory.action, HapticPattern.vibrate);

      final reloadedService = HapticService(driver: _FakeHapticDriver());
      final reloaded = HapticController(service: reloadedService);
      await reloaded.load();

      expect(reloaded.enabled, isFalse);
      expect(reloaded.vibrationEnabled, isFalse);
      expect(reloaded.soundEnabled, isTrue);
      expect(reloaded.intensity, HapticIntensity.heavy);
      expect(reloaded.patternFor(HapticCategory.action), HapticPattern.vibrate);
      expect(reloadedService.settings, equals(reloaded.settings));

      await reloaded.resetToDefaults();
      expect(reloaded.settings.isDefault, isTrue);
    });
  });
}
