import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_font_preset.dart';
import '../models/app_theme_preset.dart';
import '../services/widget_bridge_service.dart';

/// Persists and broadcasts the active app theme preset, light/dark mode, and
/// optional custom color overrides.
class ThemeController extends ChangeNotifier {
  static const String _keyPreset = 'app_theme_preset';
  static const String _keyMode = 'app_theme_mode';
  static const String _keyFont = 'app_theme_font';
  static const String _keyShowDefaultMascot = 'app_theme_show_default_mascot';
  static const String _keyAccent = 'app_theme_custom_accent';
  static const String _keyCanvas = 'app_theme_custom_canvas';
  static const String _keySurface = 'app_theme_custom_surface';
  static const String _keyBorder = 'app_theme_custom_border';

  AppThemeConfig _config = const AppThemeConfig();
  bool _loaded = false;

  AppThemeConfig get config => _config;
  bool get isLoaded => _loaded;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final preset = AppThemePreset.fromId(prefs.getString(_keyPreset));
    final fontPreset = AppFontPreset.fromId(prefs.getString(_keyFont));
    final modeName = prefs.getString(_keyMode);
    final themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => ThemeMode.system,
    );

    final showDefaultMascot = prefs.getBool(_keyShowDefaultMascot) ?? false;

    _config = AppThemeConfig(
      preset: preset,
      themeMode: themeMode,
      fontPreset: fontPreset,
      showDefaultMascot: showDefaultMascot,
      customAccentHex: prefs.getString(_keyAccent),
      customCanvasHex: prefs.getString(_keyCanvas),
      customSurfaceHex: prefs.getString(_keySurface),
      customBorderHex: prefs.getString(_keyBorder),
    );
    _loaded = true;
    notifyListeners();
  }

  Future<void> selectPreset(
    AppThemePreset preset, {
    bool resetCustomColors = true,
  }) async {
    if (_config.preset == preset && !resetCustomColors) return;
    _config = resetCustomColors
        ? AppThemeConfig(
            preset: preset,
            themeMode: _config.themeMode,
            fontPreset: _config.fontPreset,
            showDefaultMascot: _config.showDefaultMascot,
          )
        : _config.copyWith(preset: preset);
    notifyListeners();
    await _persist();
  }

  Future<void> setShowDefaultMascot(bool enabled) async {
    if (_config.showDefaultMascot == enabled) return;
    _config = _config.copyWith(showDefaultMascot: enabled);
    notifyListeners();
    await _persist();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    if (_config.themeMode == mode) return;
    _config = _config.copyWith(themeMode: mode);
    notifyListeners();
    await _persist();
  }

  Future<void> setFontPreset(AppFontPreset fontPreset) async {
    if (_config.fontPreset == fontPreset) return;
    _config = _config.copyWith(fontPreset: fontPreset);
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomAccent(String? hex) async {
    _config = hex == null
        ? _config.copyWith(clearCustomAccent: true)
        : _config.copyWith(customAccentHex: hex);
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomCanvas(String? hex) async {
    _config = hex == null
        ? _config.copyWith(clearCustomCanvas: true)
        : _config.copyWith(customCanvasHex: hex);
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomSurface(String? hex) async {
    _config = hex == null
        ? _config.copyWith(clearCustomSurface: true)
        : _config.copyWith(customSurfaceHex: hex);
    notifyListeners();
    await _persist();
  }

  Future<void> setCustomBorder(String? hex) async {
    _config = hex == null
        ? _config.copyWith(clearCustomBorder: true)
        : _config.copyWith(customBorderHex: hex);
    notifyListeners();
    await _persist();
  }

  Future<void> resetCustomColors() async {
    if (!_config.hasCustomColors) return;
    _config = _config.clearAllCustomColors();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyPreset, _config.preset.id);
    await prefs.setString(_keyMode, _config.themeMode.name);
    await prefs.setString(_keyFont, _config.fontPreset.id);
    await prefs.setBool(_keyShowDefaultMascot, _config.showDefaultMascot);
    await _setOrRemove(prefs, _keyAccent, _config.customAccentHex);
    await _setOrRemove(prefs, _keyCanvas, _config.customCanvasHex);
    await _setOrRemove(prefs, _keySurface, _config.customSurfaceHex);
    await _setOrRemove(prefs, _keyBorder, _config.customBorderHex);
    await WidgetBridgeService.syncThemePreset(
      _config.preset.id,
      showDefaultMascot: _config.showDefaultMascot,
    );
  }

  Future<void> _setOrRemove(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    if (value == null || value.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, value);
    }
  }
}
