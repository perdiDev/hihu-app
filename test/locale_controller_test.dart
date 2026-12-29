import 'package:flutter_test/flutter_test.dart';
import 'package:hihuu/providers/locale_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults to null (system) when no preference saved', () async {
    final controller = LocaleController();
    await controller.load();

    expect(controller.isLoaded, isTrue);
    expect(controller.locale, isNull);
  });

  test('persists and loads supported locale', () async {
    final controller = LocaleController();
    await controller.load();

    await controller.setLocale(const Locale('id'));
    expect(controller.locale, const Locale('id'));

    final reloaded = LocaleController();
    await reloaded.load();
    expect(reloaded.locale, const Locale('id'));
  });

  test('normalizes unsupported locale to system default', () async {
    SharedPreferences.setMockInitialValues({'app_locale': 'fr'});
    final controller = LocaleController();
    await controller.load();
    expect(controller.locale, isNull);

    await controller.setLocale(const Locale('en'));
    expect(controller.locale, const Locale('en'));

    await controller.setLocale(const Locale('de'));
    expect(controller.locale, isNull);
  });
}
