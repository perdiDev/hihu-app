import 'package:material_ui/material_ui.dart';
import 'app_font_preset.dart';

/// How task checkboxes are shaped per theme.
enum AppCheckShape {
  circle,
  square,
  roundedSquare,
  diamond,
  heart,
  paw,
  glowCircle,
  clayCircle,
  flower,
  pixel,
  leaf,
  dinoFoot,
  star,
}

/// How the bottom navigation bar is laid out per theme.
enum AppNavStyle {
  dockedBar,
  floatingPill,
}

/// Surface framing style used by cards, tiles, and grouped containers.
enum AppCardStyle {
  hairline,
  hardShadow,
  elevated,
  squishy,
  beveled,
  flatBordered,
  frosted,
  clay,
  bloom,
  pixel,
  petal,
  aurora,
  retro,
}

/// Curated app themes that transform both colors AND physical shape/geometry.
enum AppThemePreset {
  dino(
    id: 'dino',
    name: 'Dino',
    badge: 'Mascot',
    subtitle: 'Playful Hihuu dino, party hat & soft bubbly cards',
    defaultAccentLight: Color(0xFF4CAF1F),
    defaultAccentDark: Color(0xFF83D936),
  ),
  minimal(
    id: 'minimal',
    name: 'Minimal',
    badge: 'Balanced',
    subtitle: 'Calm rounded edges & clean hairlines',
    defaultAccentLight: Color(0xFF4F8CFF),
    defaultAccentDark: Color(0xFF6EA2FF),
  ),
  brutalist(
    id: 'brutalist',
    name: 'Brutalist',
    badge: 'Sharp',
    subtitle: 'Crisp corners, thick borders & hard shadows',
    defaultAccentLight: Color(0xFFFF5436),
    defaultAccentDark: Color(0xFFFF7258),
  ),
  pill(
    id: 'pill',
    name: 'Pill',
    badge: 'Fluid',
    subtitle: 'Soft capsule buttons & floating nav bar',
    defaultAccentLight: Color(0xFF0E9F6E),
    defaultAccentDark: Color(0xFF34D399),
  ),
  mochi(
    id: 'mochi',
    name: 'Mochi',
    badge: 'Cute',
    subtitle: 'Puffy marshmallow cards & heart checks',
    defaultAccentLight: Color(0xFFEC4899),
    defaultAccentDark: Color(0xFFF472B6),
  ),
  neko(
    id: 'neko',
    name: 'Neko',
    badge: 'Cute Cat',
    subtitle: 'Cozy peeking kitten & paw checkboxes',
    defaultAccentLight: Color(0xFFFF8A5B),
    defaultAccentDark: Color(0xFFFFA57F),
  ),
  cutCorner(
    id: 'cutCorner',
    name: 'Bevel',
    badge: 'Geometric',
    subtitle: 'Chamfered corners & diamond checkboxes',
    defaultAccentLight: Color(0xFFD97706),
    defaultAccentDark: Color(0xFFFBBF24),
  ),
  notebook(
    id: 'notebook',
    name: 'Notebook',
    badge: 'Editorial',
    subtitle: 'Warm paper grain & serif headings',
    defaultAccentLight: Color(0xFF2D6A4F),
    defaultAccentDark: Color(0xFF52B788),
  ),
  frosted(
    id: 'frosted',
    name: 'Frosted',
    badge: 'Glass',
    subtitle: 'Translucent frosted glass & soft highlights',
    defaultAccentLight: Color(0xFF0EA5E9),
    defaultAccentDark: Color(0xFF38BDF8),
  ),
  clay(
    id: 'clay',
    name: 'Clay',
    badge: 'Tactile',
    subtitle: 'Soft neumorphic depth & raised buttons',
    defaultAccentLight: Color(0xFF6366F1),
    defaultAccentDark: Color(0xFF818CF8),
  ),
  bloom(
    id: 'bloom',
    name: 'Bloom ✿',
    badge: 'Floral',
    subtitle: 'Soft petals, double borders & blossom checks',
    defaultAccentLight: Color(0xFFF472B6),
    defaultAccentDark: Color(0xFFF9A8D4),
  ),
  pixel(
    id: 'pixel',
    name: 'Pixel',
    badge: '8-Bit',
    subtitle: 'Stepped pixel corners & crisp hard shadows',
    defaultAccentLight: Color(0xFF8B5CF6),
    defaultAccentDark: Color(0xFFA78BFA),
  ),
  petal(
    id: 'petal',
    name: 'Petal',
    badge: 'Organic',
    subtitle: 'Asymmetric leaf curves & calm sage borders',
    defaultAccentLight: Color(0xFF4D7C0F),
    defaultAccentDark: Color(0xFF84CC16),
  ),
  aurora(
    id: 'aurora',
    name: 'Aurora',
    badge: 'Cosmic',
    subtitle: 'Iridescent twilight glow & starlight checks',
    defaultAccentLight: Color(0xFF7C3AED),
    defaultAccentDark: Color(0xFFA78BFA),
  ),
  retro(
    id: 'retro',
    name: 'Retro',
    badge: 'Vintage',
    subtitle: 'Warm cassette cream, bold borders & offset shadows',
    defaultAccentLight: Color(0xFFEA580C),
    defaultAccentDark: Color(0xFFFB923C),
  );

  const AppThemePreset({
    required this.id,
    required this.name,
    required this.badge,
    required this.subtitle,
    required this.defaultAccentLight,
    required this.defaultAccentDark,
  });

  final String id;
  final String name;
  final String badge;
  final String subtitle;
  final Color defaultAccentLight;
  final Color defaultAccentDark;

  bool get isCute =>
      this == AppThemePreset.dino ||
      this == AppThemePreset.mochi ||
      this == AppThemePreset.neko;

  bool get hasDino => this == AppThemePreset.dino;

  bool get hasCat => this == AppThemePreset.neko;

  bool get hasFlower => this == AppThemePreset.bloom;

  /// Whether this theme inherently owns a dedicated mascot character.
  bool get hasCharacterMascot =>
      this == AppThemePreset.dino ||
      this == AppThemePreset.neko ||
      this == AppThemePreset.mochi ||
      this == AppThemePreset.bloom ||
      this == AppThemePreset.petal;

  bool get isFrosted => this == AppThemePreset.frosted;

  bool get isClay => this == AppThemePreset.clay;

  bool get isPixel => this == AppThemePreset.pixel;

  bool get isPetal => this == AppThemePreset.petal;

  bool get isAurora => this == AppThemePreset.aurora;

  bool get isRetro => this == AppThemePreset.retro;

  Color defaultAccent(bool isDark) =>
      isDark ? defaultAccentDark : defaultAccentLight;

  static AppThemePreset fromId(String? id) {
    if (id == null) return AppThemePreset.minimal;
    for (final preset in AppThemePreset.values) {
      if (preset.id == id) return preset;
    }
    return AppThemePreset.minimal;
  }
}

/// Persisted theme configuration including preset, light/dark mode, and optional
/// per-color overrides set by the user in the Theme Customizer.
@immutable
class AppThemeConfig {
  const AppThemeConfig({
    this.preset = AppThemePreset.minimal,
    this.themeMode = ThemeMode.system,
    this.fontPreset = AppFontPreset.system,
    this.showDefaultMascot = false,
    this.customAccentHex,
    this.customCanvasHex,
    this.customSurfaceHex,
    this.customBorderHex,
  });

  final AppThemePreset preset;
  final ThemeMode themeMode;
  final AppFontPreset fontPreset;

  /// When `true` on a non-character theme, displays the default Dino mascot
  /// across the app shell and widgets. Defaults to `false`.
  final bool showDefaultMascot;
  final String? customAccentHex;
  final String? customCanvasHex;
  final String? customSurfaceHex;
  final String? customBorderHex;

  bool get hasCustomColors =>
      customAccentHex != null ||
      customCanvasHex != null ||
      customSurfaceHex != null ||
      customBorderHex != null;

  Color? get customAccentColor => tryParseHexColor(customAccentHex);
  Color? get customCanvasColor => tryParseHexColor(customCanvasHex);
  Color? get customSurfaceColor => tryParseHexColor(customSurfaceHex);
  Color? get customBorderColor => tryParseHexColor(customBorderHex);

  AppThemeConfig copyWith({
    AppThemePreset? preset,
    ThemeMode? themeMode,
    AppFontPreset? fontPreset,
    bool? showDefaultMascot,
    String? customAccentHex,
    bool clearCustomAccent = false,
    String? customCanvasHex,
    bool clearCustomCanvas = false,
    String? customSurfaceHex,
    bool clearCustomSurface = false,
    String? customBorderHex,
    bool clearCustomBorder = false,
  }) {
    return AppThemeConfig(
      preset: preset ?? this.preset,
      themeMode: themeMode ?? this.themeMode,
      fontPreset: fontPreset ?? this.fontPreset,
      showDefaultMascot: showDefaultMascot ?? this.showDefaultMascot,
      customAccentHex:
          clearCustomAccent ? null : (customAccentHex ?? this.customAccentHex),
      customCanvasHex:
          clearCustomCanvas ? null : (customCanvasHex ?? this.customCanvasHex),
      customSurfaceHex: clearCustomSurface
          ? null
          : (customSurfaceHex ?? this.customSurfaceHex),
      customBorderHex:
          clearCustomBorder ? null : (customBorderHex ?? this.customBorderHex),
    );
  }

  AppThemeConfig clearAllCustomColors() => AppThemeConfig(
        preset: preset,
        themeMode: themeMode,
        fontPreset: fontPreset,
        showDefaultMascot: showDefaultMascot,
      );

  static Color? tryParseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    final cleaned = hex.trim().replaceFirst('#', '');
    if (cleaned.length == 6) {
      final value = int.tryParse('FF$cleaned', radix: 16);
      return value == null ? null : Color(value);
    }
    if (cleaned.length == 8) {
      final value = int.tryParse(cleaned, radix: 16);
      return value == null ? null : Color(value);
    }
    return null;
  }

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}
