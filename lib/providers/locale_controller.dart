import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and broadcasts the active app locale.
///
/// A `null` [locale] means the app follows the device's system language.
class LocaleController extends ChangeNotifier {
  static const String _keyLocale = 'app_locale';

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('id'),
  ];

  static const Set<String> _supportedCodes = {'en', 'id'};

  Locale? _locale;
  bool _loaded = false;

  Locale? get locale => _locale;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString(_keyLocale);
    if (savedCode != null && _supportedCodes.contains(savedCode)) {
      _locale = Locale(savedCode);
    } else {
      _locale = null;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setLocale(Locale? locale) async {
    final normalized =
        locale != null && _supportedCodes.contains(locale.languageCode)
            ? Locale(locale.languageCode)
            : null;
    if (_locale == normalized) return;
    _locale = normalized;
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    if (normalized == null) {
      await prefs.remove(_keyLocale);
    } else {
      await prefs.setString(_keyLocale, normalized.languageCode);
    }
  }
}
