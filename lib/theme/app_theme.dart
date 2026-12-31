import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/app_font_preset.dart';
import '../models/app_theme_preset.dart';
import '../widgets/theme_shape_art.dart';

/// Design tokens for the color palette of each theme.
/// Kept as a [ThemeExtension] so screens never scatter raw surface hex codes.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.canvas,
    required this.surface,
    required this.surfaceSubtle,
    required this.hairline,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.onAccent,
    required this.danger,
    required this.dangerSurface,
    required this.warning,
    required this.success,
    required this.shadowColor,
    required this.isDark,
  });

  final Color canvas;
  final Color surface;
  final Color surfaceSubtle;
  final Color hairline;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color onAccent;
  final Color danger;
  final Color dangerSurface;
  final Color warning;
  final Color success;
  final Color shadowColor;
  final bool isDark;

  static AppPalette forPreset(
    AppThemePreset preset, {
    required bool isDark,
    Color? accentOverride,
    Color? canvasOverride,
    Color? surfaceOverride,
    Color? borderOverride,
  }) {
    final base = isDark ? _baseDark(preset) : _baseLight(preset);
    final accent = accentOverride ?? preset.defaultAccent(isDark);
    final canvas = canvasOverride ?? base.canvas;
    final surface = surfaceOverride ?? base.surface;
    final hairline = borderOverride ?? base.hairline;

    // Derive subtle surface gently from custom surface when overridden
    final surfaceSubtle = surfaceOverride != null
        ? _deriveSubtle(surface, isDark)
        : base.surfaceSubtle;

    // Ensure readable text if user picks a dramatically different canvas/surface
    final effectiveIsDark = surfaceOverride != null
        ? surface.computeLuminance() < 0.45
        : isDark;
    final textPrimary = surfaceOverride != null && effectiveIsDark != isDark
        ? (effectiveIsDark ? const Color(0xFFF4F4F2) : const Color(0xFF161615))
        : base.textPrimary;
    final textSecondary = surfaceOverride != null && effectiveIsDark != isDark
        ? (effectiveIsDark ? const Color(0xFFB1B5C0) : const Color(0xFF5A5954))
        : base.textSecondary;
    final textMuted = surfaceOverride != null && effectiveIsDark != isDark
        ? (effectiveIsDark ? const Color(0xFF7B808C) : const Color(0xFF8A8882))
        : base.textMuted;

    // Shadow color dynamically follows active border/accent/surface tokens
    final shadowColor = (preset == AppThemePreset.brutalist ||
            preset == AppThemePreset.pixel ||
            preset == AppThemePreset.retro)
        ? hairline
        : (preset == AppThemePreset.dino ||
                preset == AppThemePreset.mochi ||
                preset == AppThemePreset.neko ||
                preset == AppThemePreset.bloom ||
                preset == AppThemePreset.aurora)
            ? (borderOverride ?? accent.withValues(alpha: isDark ? 0.35 : 0.28))
            : preset == AppThemePreset.frosted
                ? accent.withValues(alpha: isDark ? 0.16 : 0.10)
                : preset == AppThemePreset.clay
                    ? shiftColorLightness(canvas, isDark ? -0.09 : -0.14)
                    : base.shadowColor;

    return base.copyWith(
      canvas: canvas,
      surface: surface,
      surfaceSubtle: surfaceSubtle,
      hairline: hairline,
      textPrimary: textPrimary,
      textSecondary: textSecondary,
      textMuted: textMuted,
      accent: accent,
      onAccent: _contrastText(accent),
      shadowColor: shadowColor,
    );
  }

  static AppPalette light(Color accent) => forPreset(
        AppThemePreset.minimal,
        isDark: false,
        accentOverride: accent,
      );

  static AppPalette dark(Color accent) => forPreset(
        AppThemePreset.minimal,
        isDark: true,
        accentOverride: accent,
      );

  static AppPalette _baseLight(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.dino:
        return AppPalette(
          canvas: const Color(0xFFF4FBEF),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFE7F6DC),
          hairline: const Color(0xFFC5E6B0),
          textPrimary: const Color(0xFF1A2B12),
          textSecondary: const Color(0xFF4B643D),
          textMuted: const Color(0xFF7B946B),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFE03E36),
          dangerSurface: const Color(0xFFFFECEA),
          warning: const Color(0xFFE5951A),
          success: const Color(0xFF3FA31B),
          shadowColor: const Color(0x334CAF1F),
          isDark: false,
        );
      case AppThemePreset.minimal:
        return AppPalette(
          canvas: const Color(0xFFF6F6F3),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFEFEFED),
          hairline: const Color(0xFFE4E2DC),
          textPrimary: const Color(0xFF151514),
          textSecondary: const Color(0xFF5E5D58),
          textMuted: const Color(0xFF8C8A83),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD14343),
          dangerSurface: const Color(0xFFFDF0F0),
          warning: const Color(0xFFC77D1A),
          success: const Color(0xFF1E8E62),
          shadowColor: Colors.transparent,
          isDark: false,
        );
      case AppThemePreset.brutalist:
        return AppPalette(
          canvas: const Color(0xFFF4F1EA),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFECE7DC),
          hairline: const Color(0xFF141414),
          textPrimary: const Color(0xFF111111),
          textSecondary: const Color(0xFF424240),
          textMuted: const Color(0xFF6B6A66),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD92626),
          dangerSurface: const Color(0xFFFFE4E4),
          warning: const Color(0xFFB45309),
          success: const Color(0xFF15803D),
          shadowColor: const Color(0xFF141414),
          isDark: false,
        );
      case AppThemePreset.pill:
        return AppPalette(
          canvas: const Color(0xFFF2F5F7),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFE8EEF2),
          hairline: const Color(0xFFDCE4EA),
          textPrimary: const Color(0xFF122026),
          textSecondary: const Color(0xFF4D6069),
          textMuted: const Color(0xFF7D9099),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFDC3B4A),
          dangerSurface: const Color(0xFFFDEEEF),
          warning: const Color(0xFFD9822B),
          success: const Color(0xFF0E9F6E),
          shadowColor: const Color(0x140F172A),
          isDark: false,
        );
      case AppThemePreset.mochi:
        return AppPalette(
          canvas: const Color(0xFFFFF6F8),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFFEEAF0),
          hairline: const Color(0xFFF5C9D8),
          textPrimary: const Color(0xFF3E2632),
          textSecondary: const Color(0xFF785364),
          textMuted: const Color(0xFFA98395),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFE14B68),
          dangerSurface: const Color(0xFFFFEBF0),
          warning: const Color(0xFFD97D3A),
          success: const Color(0xFF2FA37A),
          shadowColor: const Color(0x3DF472B6),
          isDark: false,
        );
      case AppThemePreset.neko:
        return AppPalette(
          canvas: const Color(0xFFFFF9F2),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFFBF0E4),
          hairline: const Color(0xFFF0D8C4),
          textPrimary: const Color(0xFF3A2A20),
          textSecondary: const Color(0xFF7A6254),
          textMuted: const Color(0xFFAA9182),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFDF4F59),
          dangerSurface: const Color(0xFFFFECEE),
          warning: const Color(0xFFE0872D),
          success: const Color(0xFF2F9E75),
          shadowColor: const Color(0x38FF8A5B),
          isDark: false,
        );
      case AppThemePreset.cutCorner:
        return AppPalette(
          canvas: const Color(0xFFEEF1F5),
          surface: const Color(0xFFFAFBFC),
          surfaceSubtle: const Color(0xFFE2E6EC),
          hairline: const Color(0xFFC5CCD6),
          textPrimary: const Color(0xFF131921),
          textSecondary: const Color(0xFF475261),
          textMuted: const Color(0xFF768292),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFCF3A3A),
          dangerSurface: const Color(0xFFFCECEC),
          warning: const Color(0xFFD97706),
          success: const Color(0xFF1D8C5E),
          shadowColor: Colors.transparent,
          isDark: false,
        );
      case AppThemePreset.notebook:
        return AppPalette(
          canvas: const Color(0xFFF9F6EE),
          surface: const Color(0xFFFFFDF8),
          surfaceSubtle: const Color(0xFFF0ECE0),
          hairline: const Color(0xFFDAD2BF),
          textPrimary: const Color(0xFF23201A),
          textSecondary: const Color(0xFF5D5649),
          textMuted: const Color(0xFF8C8473),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFB83A3A),
          dangerSurface: const Color(0xFFFAEEEE),
          warning: const Color(0xFFB46B1E),
          success: const Color(0xFF2D6A4F),
          shadowColor: Colors.transparent,
          isDark: false,
        );
      case AppThemePreset.frosted:
        return AppPalette(
          canvas: const Color(0xFFEAF2F8),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFDCEBF5),
          hairline: const Color(0xFFB8D4E6),
          textPrimary: const Color(0xFF0F1E2B),
          textSecondary: const Color(0xFF425B70),
          textMuted: const Color(0xFF728BA0),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD93F50),
          dangerSurface: const Color(0xFFFCEEEF),
          warning: const Color(0xFFD4811C),
          success: const Color(0xFF0D9488),
          shadowColor: const Color(0x1A0EA5E9),
          isDark: false,
        );
      case AppThemePreset.clay:
        return AppPalette(
          canvas: const Color(0xFFE6EAF2),
          surface: const Color(0xFFE9EDF5),
          surfaceSubtle: const Color(0xFFDDE2EC),
          hairline: const Color(0xFFD3DAE7),
          textPrimary: const Color(0xFF1F2433),
          textSecondary: const Color(0xFF555E75),
          textMuted: const Color(0xFF848DA3),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD6455D),
          dangerSurface: const Color(0xFFF8E8EC),
          warning: const Color(0xFFC97A22),
          success: const Color(0xFF21966F),
          shadowColor: const Color(0xFFC2C9D6),
          isDark: false,
        );
      case AppThemePreset.bloom:
        return AppPalette(
          canvas: const Color(0xFFFFF5F9),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFFDE8F1),
          hairline: const Color(0xFFF2C6DA),
          textPrimary: const Color(0xFF3A1E2B),
          textSecondary: const Color(0xFF7A4B61),
          textMuted: const Color(0xFFAD7D93),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFE04462),
          dangerSurface: const Color(0xFFFFEBF0),
          warning: const Color(0xFFD98032),
          success: const Color(0xFF2B9E76),
          shadowColor: const Color(0x38F472B6),
          isDark: false,
        );
      case AppThemePreset.pixel:
        return AppPalette(
          canvas: const Color(0xFFF0ECF7),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFE4DDF0),
          hairline: const Color(0xFF1E1B2E),
          textPrimary: const Color(0xFF181526),
          textSecondary: const Color(0xFF4A4463),
          textMuted: const Color(0xFF746D8F),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD93250),
          dangerSurface: const Color(0xFFFFE8EE),
          warning: const Color(0xFFC7780C),
          success: const Color(0xFF16A34A),
          shadowColor: const Color(0xFF1E1B2E),
          isDark: false,
        );
      case AppThemePreset.petal:
        return AppPalette(
          canvas: const Color(0xFFF4F6F0),
          surface: const Color(0xFFFBFDF8),
          surfaceSubtle: const Color(0xFFE8EDE0),
          hairline: const Color(0xFFC5D0B8),
          textPrimary: const Color(0xFF1E2617),
          textSecondary: const Color(0xFF525F46),
          textMuted: const Color(0xFF818E74),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFC84343),
          dangerSurface: const Color(0xFFF9ECEC),
          warning: const Color(0xFFB8741E),
          success: const Color(0xFF4D7C0F),
          shadowColor: Colors.transparent,
          isDark: false,
        );
      case AppThemePreset.aurora:
        return AppPalette(
          canvas: const Color(0xFFF3F1FF),
          surface: const Color(0xFFFFFFFF),
          surfaceSubtle: const Color(0xFFE9E4FF),
          hairline: const Color(0xFFD2C7FA),
          textPrimary: const Color(0xFF1A1433),
          textSecondary: const Color(0xFF52487A),
          textMuted: const Color(0xFF857BA8),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFE13D65),
          dangerSurface: const Color(0xFFFFEBF1),
          warning: const Color(0xFFD9861F),
          success: const Color(0xFF0D9488),
          shadowColor: const Color(0x337C3AED),
          isDark: false,
        );
      case AppThemePreset.retro:
        return AppPalette(
          canvas: const Color(0xFFFAF3E3),
          surface: const Color(0xFFFFFCF4),
          surfaceSubtle: const Color(0xFFF2E6CD),
          hairline: const Color(0xFF3E2F23),
          textPrimary: const Color(0xFF2B1F16),
          textSecondary: const Color(0xFF644E3D),
          textMuted: const Color(0xFF947D6A),
          accent: preset.defaultAccentLight,
          onAccent: Colors.white,
          danger: const Color(0xFFD63B2F),
          dangerSurface: const Color(0xFFFDECE9),
          warning: const Color(0xFFD97706),
          success: const Color(0xFF2B7A4B),
          shadowColor: const Color(0xFF3E2F23),
          isDark: false,
        );
    }
  }

  static AppPalette _baseDark(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.dino:
        return AppPalette(
          canvas: const Color(0xFF0E160B),
          surface: const Color(0xFF172412),
          surfaceSubtle: const Color(0xFF21331A),
          hairline: const Color(0xFF345229),
          textPrimary: const Color(0xFFEEF7E8),
          textSecondary: const Color(0xFFA5BD98),
          textMuted: const Color(0xFF6F8763),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF122109),
          danger: const Color(0xFFFF7268),
          dangerSurface: const Color(0xFF311918),
          warning: const Color(0xFFF7B948),
          success: const Color(0xFF83D936),
          shadowColor: const Color(0x4583D936),
          isDark: true,
        );
      case AppThemePreset.minimal:
        return AppPalette(
          canvas: const Color(0xFF0E0F12),
          surface: const Color(0xFF16181D),
          surfaceSubtle: const Color(0xFF1F2229),
          hairline: const Color(0xFF282B33),
          textPrimary: const Color(0xFFF2F2F0),
          textSecondary: const Color(0xFF9EA3AE),
          textMuted: const Color(0xFF6B707B),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF151514),
          danger: const Color(0xFFEF6B6B),
          dangerSurface: const Color(0xFF2B181A),
          warning: const Color(0xFFE8A849),
          success: const Color(0xFF3CC48D),
          shadowColor: Colors.transparent,
          isDark: true,
        );
      case AppThemePreset.brutalist:
        return AppPalette(
          canvas: const Color(0xFF111111),
          surface: const Color(0xFF1B1B1B),
          surfaceSubtle: const Color(0xFF262626),
          hairline: const Color(0xFFEAE8E1),
          textPrimary: const Color(0xFFF7F5EF),
          textSecondary: const Color(0xFFB7B4AA),
          textMuted: const Color(0xFF838078),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF111111),
          danger: const Color(0xFFFF6B6B),
          dangerSurface: const Color(0xFF331818),
          warning: const Color(0xFFFBBF24),
          success: const Color(0xFF4ADE80),
          shadowColor: const Color(0xFFEAE8E1),
          isDark: true,
        );
      case AppThemePreset.pill:
        return AppPalette(
          canvas: const Color(0xFF0C1216),
          surface: const Color(0xFF141D24),
          surfaceSubtle: const Color(0xFF1D2932),
          hairline: const Color(0xFF263642),
          textPrimary: const Color(0xFFEEF3F6),
          textSecondary: const Color(0xFF9BB0BC),
          textMuted: const Color(0xFF677C8A),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF0C1216),
          danger: const Color(0xFFF26D7A),
          dangerSurface: const Color(0xFF2B181D),
          warning: const Color(0xFFF0AD4E),
          success: const Color(0xFF34D399),
          shadowColor: const Color(0x66000000),
          isDark: true,
        );
      case AppThemePreset.mochi:
        return AppPalette(
          canvas: const Color(0xFF1B1418),
          surface: const Color(0xFF261C22),
          surfaceSubtle: const Color(0xFF33252D),
          hairline: const Color(0xFF4F3643),
          textPrimary: const Color(0xFFFDEEF3),
          textSecondary: const Color(0xFFCFA7B9),
          textMuted: const Color(0xFF967183),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF24131B),
          danger: const Color(0xFFFA7A92),
          dangerSurface: const Color(0xFF351921),
          warning: const Color(0xFFF3AA6E),
          success: const Color(0xFF5AD1A4),
          shadowColor: const Color(0x4DF472B6),
          isDark: true,
        );
      case AppThemePreset.neko:
        return AppPalette(
          canvas: const Color(0xFF171311),
          surface: const Color(0xFF221C19),
          surfaceSubtle: const Color(0xFF2F2622),
          hairline: const Color(0xFF4A3A32),
          textPrimary: const Color(0xFFFDF3E8),
          textSecondary: const Color(0xFFCBB5A3),
          textMuted: const Color(0xFF937D6E),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF261710),
          danger: const Color(0xFFFA7D85),
          dangerSurface: const Color(0xFF351B1E),
          warning: const Color(0xFFF5B26B),
          success: const Color(0xFF5AD1A4),
          shadowColor: const Color(0x4DFF9B71),
          isDark: true,
        );
      case AppThemePreset.cutCorner:
        return AppPalette(
          canvas: const Color(0xFF0C1016),
          surface: const Color(0xFF141A24),
          surfaceSubtle: const Color(0xFF1C2432),
          hairline: const Color(0xFF334054),
          textPrimary: const Color(0xFFF0F4F8),
          textSecondary: const Color(0xFF9BA8B8),
          textMuted: const Color(0xFF697687),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF15120A),
          danger: const Color(0xFFEF6B6B),
          dangerSurface: const Color(0xFF2B181A),
          warning: const Color(0xFFFBBF24),
          success: const Color(0xFF3CC48D),
          shadowColor: Colors.transparent,
          isDark: true,
        );
      case AppThemePreset.notebook:
        return AppPalette(
          canvas: const Color(0xFF171511),
          surface: const Color(0xFF201D17),
          surfaceSubtle: const Color(0xFF2A261F),
          hairline: const Color(0xFF3B352B),
          textPrimary: const Color(0xFFF3EFE6),
          textSecondary: const Color(0xFFB4AB9A),
          textMuted: const Color(0xFF817867),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF121814),
          danger: const Color(0xFFEA7070),
          dangerSurface: const Color(0xFF2E1A1A),
          warning: const Color(0xFFE4A254),
          success: const Color(0xFF52B788),
          shadowColor: Colors.transparent,
          isDark: true,
        );
      case AppThemePreset.frosted:
        return AppPalette(
          canvas: const Color(0xFF0A141D),
          surface: const Color(0xFF162636),
          surfaceSubtle: const Color(0xFF1E3245),
          hairline: const Color(0xFF36536E),
          textPrimary: const Color(0xFFEDF6FD),
          textSecondary: const Color(0xFF9EB9CE),
          textMuted: const Color(0xFF6B879E),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF09141C),
          danger: const Color(0xFFF26D7A),
          dangerSurface: const Color(0xFF2B1820),
          warning: const Color(0xFFF2AD4E),
          success: const Color(0xFF2DD4BF),
          shadowColor: const Color(0x2938BDF8),
          isDark: true,
        );
      case AppThemePreset.clay:
        return AppPalette(
          canvas: const Color(0xFF1E212B),
          surface: const Color(0xFF212530),
          surfaceSubtle: const Color(0xFF1A1D26),
          hairline: const Color(0xFF2C3140),
          textPrimary: const Color(0xFFEEF1F8),
          textSecondary: const Color(0xFFA0A8BD),
          textMuted: const Color(0xFF6E768C),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF131524),
          danger: const Color(0xFFF06E82),
          dangerSurface: const Color(0xFF2E1B24),
          warning: const Color(0xFFE8A452),
          success: const Color(0xFF3EC495),
          shadowColor: const Color(0xFF12141B),
          isDark: true,
        );
      case AppThemePreset.bloom:
        return AppPalette(
          canvas: const Color(0xFF1B1218),
          surface: const Color(0xFF261922),
          surfaceSubtle: const Color(0xFF33212D),
          hairline: const Color(0xFF523447),
          textPrimary: const Color(0xFFFDEFF5),
          textSecondary: const Color(0xFFD1A4B9),
          textMuted: const Color(0xFF996E83),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF24111A),
          danger: const Color(0xFFFA7A92),
          dangerSurface: const Color(0xFF351921),
          warning: const Color(0xFFF3AA6E),
          success: const Color(0xFF5AD1A4),
          shadowColor: const Color(0x47F9A8D4),
          isDark: true,
        );
      case AppThemePreset.pixel:
        return AppPalette(
          canvas: const Color(0xFF13111E),
          surface: const Color(0xFF1E1A2E),
          surfaceSubtle: const Color(0xFF29243E),
          hairline: const Color(0xFFE2DCF5),
          textPrimary: const Color(0xFFF4F1FC),
          textSecondary: const Color(0xFFB5ACCF),
          textMuted: const Color(0xFF7D7499),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF151026),
          danger: const Color(0xFFFF6B84),
          dangerSurface: const Color(0xFF331824),
          warning: const Color(0xFFFBBF24),
          success: const Color(0xFF4ADE80),
          shadowColor: const Color(0xFFE2DCF5),
          isDark: true,
        );
      case AppThemePreset.petal:
        return AppPalette(
          canvas: const Color(0xFF10150E),
          surface: const Color(0xFF182015),
          surfaceSubtle: const Color(0xFF222D1D),
          hairline: const Color(0xFF36452E),
          textPrimary: const Color(0xFFEDF2E8),
          textSecondary: const Color(0xFFA6B49B),
          textMuted: const Color(0xFF707E66),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF141E09),
          danger: const Color(0xFFEA7070),
          dangerSurface: const Color(0xFF2D1919),
          warning: const Color(0xFFE4A254),
          success: const Color(0xFF84CC16),
          shadowColor: Colors.transparent,
          isDark: true,
        );
      case AppThemePreset.aurora:
        return AppPalette(
          canvas: const Color(0xFF0C0A1D),
          surface: const Color(0xFF151230),
          surfaceSubtle: const Color(0xFF1F1B44),
          hairline: const Color(0xFF39306E),
          textPrimary: const Color(0xFFF2EEFF),
          textSecondary: const Color(0xFFAEA4D6),
          textMuted: const Color(0xFF766B9E),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF160E2E),
          danger: const Color(0xFFFF6E92),
          dangerSurface: const Color(0xFF321626),
          warning: const Color(0xFFF7B955),
          success: const Color(0xFF2DD4BF),
          shadowColor: const Color(0x4DA78BFA),
          isDark: true,
        );
      case AppThemePreset.retro:
        return AppPalette(
          canvas: const Color(0xFF1B1510),
          surface: const Color(0xFF261E17),
          surfaceSubtle: const Color(0xFF33281F),
          hairline: const Color(0xFFD8B892),
          textPrimary: const Color(0xFFFAF0E0),
          textSecondary: const Color(0xFFCBB59C),
          textMuted: const Color(0xFF947E67),
          accent: preset.defaultAccentDark,
          onAccent: const Color(0xFF1F1208),
          danger: const Color(0xFFFF7A6B),
          dangerSurface: const Color(0xFF3A1D18),
          warning: const Color(0xFFF5B041),
          success: const Color(0xFF52B788),
          shadowColor: const Color(0xFF0D0906),
          isDark: true,
        );
    }
  }

  static Color _deriveSubtle(Color surface, bool isDark) {
    final target = isDark ? Colors.white : Colors.black;
    return Color.alphaBlend(target.withValues(alpha: isDark ? 0.06 : 0.05), surface);
  }

  static Color _contrastText(Color background) {
    return background.computeLuminance() > 0.56
        ? const Color(0xFF151514)
        : Colors.white;
  }

  @override
  AppPalette copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceSubtle,
    Color? hairline,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? onAccent,
    Color? danger,
    Color? dangerSurface,
    Color? warning,
    Color? success,
    Color? shadowColor,
    bool? isDark,
  }) {
    return AppPalette(
      canvas: canvas ?? this.canvas,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      hairline: hairline ?? this.hairline,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      danger: danger ?? this.danger,
      dangerSurface: dangerSurface ?? this.dangerSurface,
      warning: warning ?? this.warning,
      success: success ?? this.success,
      shadowColor: shadowColor ?? this.shadowColor,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSurface: Color.lerp(dangerSurface, other.dangerSurface, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      success: Color.lerp(success, other.success, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

/// Physical shape, border, shadow, checkbox, and navigation tokens per theme.
@immutable
class AppShapeTokens extends ThemeExtension<AppShapeTokens> {
  const AppShapeTokens({
    required this.preset,
    required this.cardRadius,
    required this.inputRadius,
    required this.buttonRadius,
    required this.sheetRadius,
    required this.chipRadius,
    required this.navIndicatorRadius,
    required this.borderWidth,
    required this.shadowOffset,
    required this.shadowBlur,
    required this.shadowSpread,
    required this.cardStyle,
    required this.checkShape,
    required this.navStyle,
    required this.navHeight,
    required this.beveled,
    required this.labelLetterSpacing,
    this.headingFontFamily,
    this.showDefaultMascot = false,
  });

  final AppThemePreset preset;
  final double cardRadius;
  final double inputRadius;
  final double buttonRadius;
  final double sheetRadius;
  final double chipRadius;
  final double navIndicatorRadius;
  final double borderWidth;
  final Offset shadowOffset;
  final double shadowBlur;
  final double shadowSpread;
  final AppCardStyle cardStyle;
  final AppCheckShape checkShape;
  final AppNavStyle navStyle;
  final double navHeight;
  final bool beveled;
  final double labelLetterSpacing;
  final String? headingFontFamily;

  /// When `true`, displays the Misa mascot across all themes (empty states,
  /// focus timer, dynamic indicators, lock header, and widgets).
  final bool showDefaultMascot;

  /// Whether the Misa mascot should be shown for the current theme config.
  bool get showsMisa => showDefaultMascot;

  /// Whether the Dino mascot should be shown on the bottom navigation bar.
  /// Disabled because the Dino mascot has been replaced by Misa.
  bool get showsDino => false;

  /// Resolves which mascot preset should be drawn (if any).
  AppThemePreset? get activeMascotPreset {
    if (preset.hasCharacterMascot) return preset;
    if (showDefaultMascot) return AppThemePreset.dino;
    return null;
  }

  /// Extra vertical space above the floating bottom navigation bar occupied by
  /// overflowing decorative art (e.g. Neko's peeking cat, or Bloom's flower).
  double get navTopOverhang {
    if (navStyle != AppNavStyle.floatingPill) return 0;
    if (preset.hasCat) return 32;
    if (preset.hasFlower) return 16;
    return 0;
  }

  static AppShapeTokens forPreset(
    AppThemePreset preset, {
    bool showDefaultMascot = false,
  }) {
    final base = _baseForPreset(preset);
    return showDefaultMascot
        ? base.copyWith(showDefaultMascot: true)
        : base;
  }

  static AppShapeTokens _baseForPreset(AppThemePreset preset) {
    switch (preset) {
      case AppThemePreset.dino:
        return const AppShapeTokens(
          preset: AppThemePreset.dino,
          cardRadius: 24,
          inputRadius: 20,
          buttonRadius: 999,
          sheetRadius: 30,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.5,
          shadowOffset: Offset(0, 4),
          shadowBlur: 14,
          shadowSpread: -3,
          cardStyle: AppCardStyle.squishy,
          checkShape: AppCheckShape.dinoFoot,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.45,
        );
      case AppThemePreset.minimal:
        return const AppShapeTokens(
          preset: AppThemePreset.minimal,
          cardRadius: 14,
          inputRadius: 12,
          buttonRadius: 12,
          sheetRadius: 24,
          chipRadius: 8,
          navIndicatorRadius: 10,
          borderWidth: 1.0,
          shadowOffset: Offset.zero,
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.hairline,
          checkShape: AppCheckShape.circle,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.75,
        );
      case AppThemePreset.brutalist:
        return const AppShapeTokens(
          preset: AppThemePreset.brutalist,
          cardRadius: 2,
          inputRadius: 2,
          buttonRadius: 2,
          sheetRadius: 4,
          chipRadius: 2,
          navIndicatorRadius: 2,
          borderWidth: 2.0,
          shadowOffset: Offset(3, 3),
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.hardShadow,
          checkShape: AppCheckShape.square,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 64,
          beveled: false,
          labelLetterSpacing: 1.0,
        );
      case AppThemePreset.pill:
        return const AppShapeTokens(
          preset: AppThemePreset.pill,
          cardRadius: 24,
          inputRadius: 28,
          buttonRadius: 999,
          sheetRadius: 32,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.0,
          shadowOffset: Offset(0, 5),
          shadowBlur: 16,
          shadowSpread: -4,
          cardStyle: AppCardStyle.elevated,
          checkShape: AppCheckShape.circle,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.65,
        );
      case AppThemePreset.mochi:
        return const AppShapeTokens(
          preset: AppThemePreset.mochi,
          cardRadius: 26,
          inputRadius: 22,
          buttonRadius: 999,
          sheetRadius: 34,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.8,
          shadowOffset: Offset(0, 3),
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.squishy,
          checkShape: AppCheckShape.heart,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 66,
          beveled: false,
          labelLetterSpacing: 0.55,
        );
      case AppThemePreset.neko:
        return const AppShapeTokens(
          preset: AppThemePreset.neko,
          cardRadius: 24,
          inputRadius: 20,
          buttonRadius: 999,
          sheetRadius: 32,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.6,
          shadowOffset: Offset(0, 3),
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.squishy,
          checkShape: AppCheckShape.paw,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 66,
          beveled: false,
          labelLetterSpacing: 0.5,
        );
      case AppThemePreset.cutCorner:
        return const AppShapeTokens(
          preset: AppThemePreset.cutCorner,
          cardRadius: 11,
          inputRadius: 8,
          buttonRadius: 9,
          sheetRadius: 20,
          chipRadius: 6,
          navIndicatorRadius: 6,
          borderWidth: 1.25,
          shadowOffset: Offset.zero,
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.beveled,
          checkShape: AppCheckShape.diamond,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 62,
          beveled: true,
          labelLetterSpacing: 1.1,
        );
      case AppThemePreset.notebook:
        return const AppShapeTokens(
          preset: AppThemePreset.notebook,
          cardRadius: 6,
          inputRadius: 6,
          buttonRadius: 6,
          sheetRadius: 16,
          chipRadius: 4,
          navIndicatorRadius: 6,
          borderWidth: 1.0,
          shadowOffset: Offset.zero,
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.flatBordered,
          checkShape: AppCheckShape.roundedSquare,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 60,
          beveled: false,
          labelLetterSpacing: 0.9,
          headingFontFamily: 'serif',
        );
      case AppThemePreset.frosted:
        return const AppShapeTokens(
          preset: AppThemePreset.frosted,
          cardRadius: 20,
          inputRadius: 16,
          buttonRadius: 16,
          sheetRadius: 28,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.0,
          shadowOffset: Offset(0, 4),
          shadowBlur: 12,
          shadowSpread: -2,
          cardStyle: AppCardStyle.frosted,
          checkShape: AppCheckShape.glowCircle,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.6,
        );
      case AppThemePreset.clay:
        return const AppShapeTokens(
          preset: AppThemePreset.clay,
          cardRadius: 22,
          inputRadius: 18,
          buttonRadius: 18,
          sheetRadius: 28,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 0.6,
          shadowOffset: Offset(4, 4),
          shadowBlur: 8,
          shadowSpread: 0,
          cardStyle: AppCardStyle.clay,
          checkShape: AppCheckShape.clayCircle,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 64,
          beveled: false,
          labelLetterSpacing: 0.55,
        );
      case AppThemePreset.bloom:
        return const AppShapeTokens(
          preset: AppThemePreset.bloom,
          cardRadius: 24,
          inputRadius: 20,
          buttonRadius: 999,
          sheetRadius: 32,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.2,
          shadowOffset: Offset(0, 2),
          shadowBlur: 0,
          shadowSpread: 1.0,
          cardStyle: AppCardStyle.bloom,
          checkShape: AppCheckShape.flower,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 66,
          beveled: false,
          labelLetterSpacing: 0.5,
        );
      case AppThemePreset.pixel:
        return const AppShapeTokens(
          preset: AppThemePreset.pixel,
          cardRadius: 4,
          inputRadius: 4,
          buttonRadius: 4,
          sheetRadius: 4,
          chipRadius: 2,
          navIndicatorRadius: 2,
          borderWidth: 2.0,
          shadowOffset: Offset(3, 3),
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.pixel,
          checkShape: AppCheckShape.pixel,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 64,
          beveled: false,
          labelLetterSpacing: 1.05,
        );
      case AppThemePreset.petal:
        return const AppShapeTokens(
          preset: AppThemePreset.petal,
          cardRadius: 24,
          inputRadius: 18,
          buttonRadius: 999,
          sheetRadius: 28,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.2,
          shadowOffset: Offset.zero,
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.petal,
          checkShape: AppCheckShape.leaf,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.55,
        );
      case AppThemePreset.aurora:
        return const AppShapeTokens(
          preset: AppThemePreset.aurora,
          cardRadius: 22,
          inputRadius: 18,
          buttonRadius: 999,
          sheetRadius: 28,
          chipRadius: 999,
          navIndicatorRadius: 999,
          borderWidth: 1.2,
          shadowOffset: Offset(0, 6),
          shadowBlur: 20,
          shadowSpread: -4,
          cardStyle: AppCardStyle.aurora,
          checkShape: AppCheckShape.star,
          navStyle: AppNavStyle.floatingPill,
          navHeight: 62,
          beveled: false,
          labelLetterSpacing: 0.7,
        );
      case AppThemePreset.retro:
        return const AppShapeTokens(
          preset: AppThemePreset.retro,
          cardRadius: 10,
          inputRadius: 8,
          buttonRadius: 10,
          sheetRadius: 18,
          chipRadius: 8,
          navIndicatorRadius: 8,
          borderWidth: 1.75,
          shadowOffset: Offset(3, 3),
          shadowBlur: 0,
          shadowSpread: 0,
          cardStyle: AppCardStyle.retro,
          checkShape: AppCheckShape.roundedSquare,
          navStyle: AppNavStyle.dockedBar,
          navHeight: 64,
          beveled: false,
          labelLetterSpacing: 0.9,
          headingFontFamily: 'monospace',
        );
    }
  }

  /// Border radius helper capped safely for inner nested shapes.
  BorderRadius borderRadiusOf(double radius) {
    if (cardStyle == AppCardStyle.petal) {
      return leafBorderRadius(major: radius);
    }
    return BorderRadius.circular(radius);
  }

  /// Asymmetric leaf border radius for the Petal theme.
  static BorderRadius leafBorderRadius({
    double major = 24,
    double minor = 6,
  }) {
    return BorderRadius.only(
      topLeft: Radius.circular(major),
      bottomRight: Radius.circular(major),
      topRight: Radius.circular(minor),
      bottomLeft: Radius.circular(minor),
    );
  }

  /// Returns the theme's custom [OutlinedBorder] (beveled, pixel, petal leaf,
  /// or rounded rectangle).
  OutlinedBorder outlinedBorder(
    double radius, {
    BorderSide side = BorderSide.none,
  }) {
    if (beveled) {
      return BeveledRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: side,
      );
    }
    if (cardStyle == AppCardStyle.pixel) {
      return PixelCornerBorder(
        step: radius.clamp(2.0, 4.0),
        side: side,
      );
    }
    if (cardStyle == AppCardStyle.petal) {
      final minor = (radius * 0.25).clamp(3.0, 8.0);
      return RoundedRectangleBorder(
        borderRadius: leafBorderRadius(major: radius, minor: minor),
        side: side,
      );
    }
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: side,
    );
  }

  /// Returns the themed shape for the primary '+' / FAB button.
  OutlinedBorder fabShape({double radius = 16, BorderSide side = BorderSide.none}) {
    if (cardStyle == AppCardStyle.bloom) {
      return ScallopedFlowerBorder(petals: 8, depth: 0.16, side: side);
    }
    if (cardStyle == AppCardStyle.pixel) {
      return PixelCornerBorder(step: 3.5, side: side);
    }
    if (cardStyle == AppCardStyle.petal) {
      return RoundedRectangleBorder(
        borderRadius: leafBorderRadius(major: 18, minor: 5),
        side: side,
      );
    }
    return outlinedBorder(radius, side: side);
  }

  /// Top-rounded sheet shape matching the active theme.
  ShapeBorder sheetShape() {
    if (beveled) {
      return BeveledRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
      );
    }
    if (cardStyle == AppCardStyle.pixel) {
      return const PixelCornerBorder(step: 4);
    }
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(sheetRadius)),
    );
  }

  /// Input border matching the active theme's geometry.
  InputBorder inputBorder(Color color, {double? width}) {
    final side = BorderSide(color: color, width: width ?? borderWidth);
    if (cardStyle == AppCardStyle.petal) {
      return OutlineInputBorder(
        borderRadius: leafBorderRadius(major: inputRadius, minor: 5),
        borderSide: side,
      );
    }
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(inputRadius),
      borderSide: side,
    );
  }

  /// Builds a ready-to-use card/container [Decoration] for the active theme.
  Decoration cardDecoration(
    AppPalette palette, {
    double? radiusOverride,
    Color? colorOverride,
    Color? borderColorOverride,
    double? borderWidthOverride,
    bool showShadow = true,
    bool recessed = false,
  }) {
    final radius = radiusOverride ?? cardRadius;
    final fill = colorOverride ?? palette.surface;
    final border = borderColorOverride ?? palette.hairline;
    final bw = borderWidthOverride ?? borderWidth;

    if (cardStyle == AppCardStyle.frosted) {
      final alpha = palette.isDark ? 0.45 : 0.65;
      final glassFill = colorOverride != null
          ? fill
          : fill.withValues(alpha: alpha);
      final specularBorder = borderColorOverride ??
          (palette.isDark
              ? Colors.white.withValues(alpha: 0.20)
              : Colors.white.withValues(alpha: 0.78));
      return BoxDecoration(
        color: glassFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: specularBorder, width: bw),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: palette.shadowColor,
                  offset: shadowOffset,
                  blurRadius: shadowBlur,
                  spreadRadius: shadowSpread,
                ),
              ]
            : null,
      );
    }

    if (cardStyle == AppCardStyle.clay) {
      final baseFill = colorOverride ??
          (recessed
              ? shiftColorLightness(palette.canvas, palette.isDark ? -0.02 : -0.025)
              : palette.surface);
      final highlightColor = palette.isDark
          ? shiftColorLightness(palette.canvas, 0.085)
          : Colors.white.withValues(alpha: 0.88);
      final darkShadowColor = palette.isDark
          ? Colors.black.withValues(alpha: 0.48)
          : shiftColorLightness(palette.canvas, -0.14).withValues(alpha: 0.75);
      final shadows = !showShadow
          ? null
          : recessed
              ? <BoxShadow>[
                  BoxShadow(
                    color: darkShadowColor.withValues(
                      alpha: palette.isDark ? 0.18 : 0.22,
                    ),
                    offset: const Offset(1, 1),
                    blurRadius: 2,
                  ),
                ]
              : <BoxShadow>[
                  BoxShadow(
                    color: highlightColor,
                    offset: const Offset(-3, -3),
                    blurRadius: 6,
                  ),
                  BoxShadow(
                    color: darkShadowColor,
                    offset: const Offset(4, 4),
                    blurRadius: 8,
                  ),
                ];
      final borderColor = borderColorOverride ??
          (recessed
              ? palette.hairline.withValues(alpha: 0.45)
              : palette.hairline.withValues(alpha: 0.35));
      return BoxDecoration(
        color: baseFill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: bw),
        boxShadow: shadows,
      );
    }

    if (cardStyle == AppCardStyle.bloom) {
      final outerBorder = borderColorOverride ?? palette.hairline;
      final innerTint = palette.accent.withValues(
        alpha: palette.isDark ? 0.22 : 0.14,
      );
      return BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: outerBorder, width: bw),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: innerTint,
                  offset: Offset.zero,
                  blurRadius: 0,
                  spreadRadius: 1.5,
                ),
                BoxShadow(
                  color: palette.shadowColor.withValues(
                    alpha: palette.isDark ? 0.22 : 0.18,
                  ),
                  offset: const Offset(0, 3),
                  blurRadius: 8,
                  spreadRadius: -3,
                ),
              ]
            : null,
      );
    }

    if (cardStyle == AppCardStyle.pixel) {
      final step = (radius.clamp(2.0, 4.0));
      return ShapeDecoration(
        color: fill,
        shape: PixelCornerBorder(
          step: step,
          side: BorderSide(color: border, width: bw),
        ),
        shadows: showShadow
            ? [
                BoxShadow(
                  color: palette.hairline,
                  offset: shadowOffset,
                  blurRadius: 0,
                ),
              ]
            : null,
      );
    }

    if (cardStyle == AppCardStyle.petal) {
      final minor = (radius * 0.25).clamp(3.0, 7.0);
      return BoxDecoration(
        color: fill,
        borderRadius: leafBorderRadius(major: radius, minor: minor),
        border: Border.all(color: border, width: bw),
      );
    }

    if (cardStyle == AppCardStyle.aurora) {
      final glowColor = borderColorOverride ??
          palette.accent.withValues(alpha: palette.isDark ? 0.34 : 0.22);
      return BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: bw),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: glowColor,
                  offset: shadowOffset,
                  blurRadius: shadowBlur,
                  spreadRadius: shadowSpread,
                ),
              ]
            : null,
      );
    }

    if (cardStyle == AppCardStyle.retro) {
      return BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: bw),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: palette.shadowColor,
                  offset: shadowOffset,
                  blurRadius: 0,
                ),
              ]
            : null,
      );
    }

    final shadows = (showShadow && (shadowBlur > 0 || shadowOffset != Offset.zero))
        ? <BoxShadow>[
            BoxShadow(
              color: palette.shadowColor,
              offset: shadowOffset,
              blurRadius: shadowBlur,
              spreadRadius: shadowSpread,
            ),
          ]
        : null;

    if (beveled) {
      return ShapeDecoration(
        color: fill,
        shape: BeveledRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
          side: BorderSide(color: border, width: bw),
        ),
        shadows: shadows,
      );
    }

    return BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border, width: bw),
      boxShadow: shadows,
    );
  }

  @override
  AppShapeTokens copyWith({
    AppThemePreset? preset,
    double? cardRadius,
    double? inputRadius,
    double? buttonRadius,
    double? sheetRadius,
    double? chipRadius,
    double? navIndicatorRadius,
    double? borderWidth,
    Offset? shadowOffset,
    double? shadowBlur,
    double? shadowSpread,
    AppCardStyle? cardStyle,
    AppCheckShape? checkShape,
    AppNavStyle? navStyle,
    double? navHeight,
    bool? beveled,
    double? labelLetterSpacing,
    String? headingFontFamily,
    bool? showDefaultMascot,
  }) {
    return AppShapeTokens(
      preset: preset ?? this.preset,
      cardRadius: cardRadius ?? this.cardRadius,
      inputRadius: inputRadius ?? this.inputRadius,
      buttonRadius: buttonRadius ?? this.buttonRadius,
      sheetRadius: sheetRadius ?? this.sheetRadius,
      chipRadius: chipRadius ?? this.chipRadius,
      navIndicatorRadius: navIndicatorRadius ?? this.navIndicatorRadius,
      borderWidth: borderWidth ?? this.borderWidth,
      shadowOffset: shadowOffset ?? this.shadowOffset,
      shadowBlur: shadowBlur ?? this.shadowBlur,
      shadowSpread: shadowSpread ?? this.shadowSpread,
      cardStyle: cardStyle ?? this.cardStyle,
      checkShape: checkShape ?? this.checkShape,
      navStyle: navStyle ?? this.navStyle,
      navHeight: navHeight ?? this.navHeight,
      beveled: beveled ?? this.beveled,
      labelLetterSpacing: labelLetterSpacing ?? this.labelLetterSpacing,
      headingFontFamily: headingFontFamily ?? this.headingFontFamily,
      showDefaultMascot: showDefaultMascot ?? this.showDefaultMascot,
    );
  }

  @override
  AppShapeTokens lerp(ThemeExtension<AppShapeTokens>? other, double t) {
    if (other is! AppShapeTokens) return this;
    return AppShapeTokens(
      preset: t < 0.5 ? preset : other.preset,
      cardRadius: _lerpDouble(cardRadius, other.cardRadius, t),
      inputRadius: _lerpDouble(inputRadius, other.inputRadius, t),
      buttonRadius: _lerpDouble(buttonRadius, other.buttonRadius, t),
      sheetRadius: _lerpDouble(sheetRadius, other.sheetRadius, t),
      chipRadius: _lerpDouble(chipRadius, other.chipRadius, t),
      navIndicatorRadius:
          _lerpDouble(navIndicatorRadius, other.navIndicatorRadius, t),
      borderWidth: _lerpDouble(borderWidth, other.borderWidth, t),
      shadowOffset: Offset.lerp(shadowOffset, other.shadowOffset, t)!,
      shadowBlur: _lerpDouble(shadowBlur, other.shadowBlur, t),
      shadowSpread: _lerpDouble(shadowSpread, other.shadowSpread, t),
      cardStyle: t < 0.5 ? cardStyle : other.cardStyle,
      checkShape: t < 0.5 ? checkShape : other.checkShape,
      navStyle: t < 0.5 ? navStyle : other.navStyle,
      navHeight: _lerpDouble(navHeight, other.navHeight, t),
      beveled: t < 0.5 ? beveled : other.beveled,
      labelLetterSpacing:
          _lerpDouble(labelLetterSpacing, other.labelLetterSpacing, t),
      headingFontFamily:
          t < 0.5 ? headingFontFamily : other.headingFontFamily,
      showDefaultMascot:
          t < 0.5 ? showDefaultMascot : other.showDefaultMascot,
    );
  }

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? AppPalette.dark(const Color(0xFF4F8CFF))
          : AppPalette.light(const Color(0xFF4F8CFF)));

  AppShapeTokens get shape =>
      Theme.of(this).extension<AppShapeTokens>() ??
      AppShapeTokens.forPreset(AppThemePreset.minimal);
}

class AppTheme {
  const AppTheme._();

  static ThemeData light(Color accent) => _build(
        palette: AppPalette.light(accent),
        shape: AppShapeTokens.forPreset(AppThemePreset.minimal),
        brightness: Brightness.light,
      );

  static ThemeData dark(Color accent) => _build(
        palette: AppPalette.dark(accent),
        shape: AppShapeTokens.forPreset(AppThemePreset.minimal),
        brightness: Brightness.dark,
      );

  static ThemeData fromConfig(
    AppThemeConfig config, {
    required Brightness brightness,
  }) {
    final isDark = brightness == Brightness.dark;
    final palette = AppPalette.forPreset(
      config.preset,
      isDark: isDark,
      accentOverride: config.customAccentColor,
      canvasOverride: config.customCanvasColor,
      surfaceOverride: config.customSurfaceColor,
      borderOverride: config.customBorderColor,
    );
    final shape = AppShapeTokens.forPreset(
      config.preset,
      showDefaultMascot: config.showDefaultMascot,
    );
    return _build(
      palette: palette,
      shape: shape,
      brightness: brightness,
      fontPreset: config.fontPreset,
    );
  }

  static ThemeData _build({
    required AppPalette palette,
    required AppShapeTokens shape,
    required Brightness brightness,
    AppFontPreset fontPreset = AppFontPreset.system,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: palette.accent,
      onPrimary: palette.onAccent,
      primaryContainer: palette.accent.withValues(alpha: isDark ? 0.18 : 0.12),
      onPrimaryContainer: palette.isDark ? palette.textPrimary : palette.accent,
      secondary: palette.textSecondary,
      onSecondary: palette.surface,
      secondaryContainer: palette.surfaceSubtle,
      onSecondaryContainer: palette.textPrimary,
      tertiary: palette.success,
      onTertiary: Colors.white,
      error: palette.danger,
      onError: Colors.white,
      errorContainer: palette.dangerSurface,
      onErrorContainer: palette.danger,
      surface: palette.surface,
      onSurface: palette.textPrimary,
      onSurfaceVariant: palette.textSecondary,
      surfaceContainerLowest: palette.canvas,
      surfaceContainerLow: palette.surface,
      surfaceContainer: palette.surfaceSubtle,
      surfaceContainerHigh: palette.surfaceSubtle,
      surfaceContainerHighest: palette.hairline,
      outline: palette.textMuted,
      outlineVariant: palette.hairline,
    );

    final rawText = (isDark ? ThemeData.dark() : ThemeData.light()).textTheme;
    final themedText = fontPreset.applyToTextTheme(rawText);
    final baseText = themedText.apply(
      bodyColor: palette.textPrimary,
      displayColor: palette.textPrimary,
    );

    final isBrutalist = shape.preset == AppThemePreset.brutalist;
    final isPixel = shape.preset == AppThemePreset.pixel;
    final isStrongHeading = isBrutalist || isPixel;
    final headingFont = fontPreset == AppFontPreset.system
        ? shape.headingFontFamily
        : null;

    final textTheme = baseText.copyWith(
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontFamily: headingFont,
        fontSize: 32,
        fontWeight: isBrutalist ? FontWeight.w800 : FontWeight.w700,
        letterSpacing: isBrutalist ? -1.1 : -0.9,
        height: 1.12,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontFamily: headingFont,
        fontSize: 26,
        fontWeight: isBrutalist ? FontWeight.w800 : FontWeight.w700,
        letterSpacing: isBrutalist ? -0.8 : -0.65,
        height: 1.16,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontFamily: headingFont,
        fontSize: 20,
        fontWeight: isBrutalist ? FontWeight.w800 : FontWeight.w600,
        letterSpacing: isBrutalist ? -0.5 : -0.4,
        height: 1.25,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 16,
        fontWeight: isBrutalist ? FontWeight.w700 : FontWeight.w600,
        letterSpacing: -0.2,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.05,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.4,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.42,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.38,
        color: palette.textSecondary,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 14,
        fontWeight: isBrutalist ? FontWeight.w700 : FontWeight.w600,
        letterSpacing: isBrutalist ? 0.2 : -0.05,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: isBrutalist ? FontWeight.w700 : FontWeight.w600,
        letterSpacing: shape.labelLetterSpacing,
        color: palette.textMuted,
      ),
    );

    final primaryBtnBg = shape.preset == AppThemePreset.dino ||
            shape.preset == AppThemePreset.mochi ||
            shape.preset == AppThemePreset.brutalist ||
            shape.preset == AppThemePreset.bloom ||
            shape.preset == AppThemePreset.pixel ||
            shape.preset == AppThemePreset.aurora ||
            shape.preset == AppThemePreset.retro
        ? palette.accent
        : palette.textPrimary;
    final primaryBtnFg = shape.preset == AppThemePreset.dino ||
            shape.preset == AppThemePreset.mochi ||
            shape.preset == AppThemePreset.brutalist ||
            shape.preset == AppThemePreset.bloom ||
            shape.preset == AppThemePreset.pixel ||
            shape.preset == AppThemePreset.aurora ||
            shape.preset == AppThemePreset.retro
        ? palette.onAccent
        : palette.surface;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: palette.canvas,
      canvasColor: palette.canvas,
      textTheme: textTheme,
      extensions: [palette, shape],
      appBarTheme: AppBarTheme(
        backgroundColor: palette.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: palette.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: palette.textSecondary, size: 19),
        actionsIconTheme: IconThemeData(color: palette.textSecondary, size: 19),
      ),
      dividerTheme: DividerThemeData(
        color: palette.hairline,
        thickness: shape.borderWidth.clamp(1.0, 1.5),
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape.outlinedBorder(
          shape.cardRadius,
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: palette.surfaceSubtle,
        hintStyle: TextStyle(color: palette.textMuted, fontSize: 14),
        labelStyle: TextStyle(color: palette.textSecondary, fontSize: 13.5),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: shape.inputBorder(palette.hairline),
        enabledBorder: shape.inputBorder(palette.hairline),
        focusedBorder: shape.inputBorder(
          palette.accent,
          width: (shape.borderWidth + 0.5).clamp(1.5, 2.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryBtnBg,
          foregroundColor: primaryBtnFg,
          disabledBackgroundColor: palette.surfaceSubtle,
          disabledForegroundColor: palette.textMuted,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: shape.outlinedBorder(
            shape.buttonRadius,
            side: isStrongHeading
                ? BorderSide(color: palette.hairline, width: shape.borderWidth)
                : BorderSide.none,
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.textPrimary,
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: shape.outlinedBorder(shape.buttonRadius.clamp(0, 24)),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: palette.textSecondary,
          shape: shape.outlinedBorder(shape.chipRadius.clamp(0, 16)),
          textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            shape.outlinedBorder(shape.chipRadius.clamp(0, 18)),
          ),
          side: WidgetStatePropertyAll(
            BorderSide(color: palette.hairline, width: shape.borderWidth),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.accent;
            }
            return palette.surfaceSubtle;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return palette.onAccent;
            }
            return palette.textSecondary;
          }),
          textStyle: WidgetStatePropertyAll(
            textTheme.labelMedium?.copyWith(fontSize: 12.5),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.onAccent;
          }
          return palette.surface;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.accent;
          }
          return palette.hairline;
        }),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: palette.accent,
        inactiveTrackColor: palette.hairline,
        thumbColor: palette.surface,
        overlayColor: palette.accent.withValues(alpha: 0.12),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(
          enabledThumbRadius: 9,
          elevation: 2,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: shape.sheetShape(),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: shape.outlinedBorder(
          shape.cardRadius.clamp(4, 24),
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: isBrutalist ? 0 : 6,
        shadowColor: Colors.black.withValues(alpha: isDark ? 0.5 : 0.12),
        shape: shape.outlinedBorder(
          shape.cardRadius.clamp(4, 18),
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            isDark ? const Color(0xFF252830) : const Color(0xFF1A1B1E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        actionTextColor: palette.accent,
        shape: shape.outlinedBorder(shape.inputRadius.clamp(2, 18)),
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: palette.accent,
        foregroundColor: palette.onAccent,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        disabledElevation: 0,
        shape: shape.fabShape(
          radius: shape.buttonRadius.clamp(12, 18),
          side: isStrongHeading
              ? BorderSide(color: palette.hairline, width: shape.borderWidth)
              : BorderSide.none,
        ),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: palette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        headerBackgroundColor: palette.surfaceSubtle,
        headerForegroundColor: palette.textPrimary,
        headerHeadlineStyle: textTheme.titleLarge,
        headerHelpStyle: textTheme.labelSmall,
        weekdayStyle: textTheme.labelMedium?.copyWith(color: palette.textMuted),
        dayStyle: textTheme.bodyMedium,
        yearStyle: textTheme.bodyMedium,
        dividerColor: palette.hairline,
        shape: shape.outlinedBorder(
          shape.cardRadius.clamp(4, 24),
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
        ),
        dayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return palette.textMuted;
          if (states.contains(WidgetState.selected)) return palette.onAccent;
          return palette.textPrimary;
        }),
        dayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return Colors.transparent;
        }),
        todayForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onAccent;
          return palette.accent;
        }),
        todayBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return Colors.transparent;
        }),
        todayBorder: BorderSide(color: palette.accent, width: 1.25),
        yearForegroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onAccent;
          return palette.textPrimary;
        }),
        yearBackgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return Colors.transparent;
        }),
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.textSecondary,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.accent,
        ),
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: palette.surface,
        elevation: 0,
        shape: shape.outlinedBorder(
          shape.cardRadius.clamp(4, 24),
          side: BorderSide(color: palette.hairline, width: shape.borderWidth),
        ),
        dialBackgroundColor: palette.surfaceSubtle,
        dialHandColor: palette.accent,
        dialTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onAccent;
          return palette.textPrimary;
        }),
        hourMinuteColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return palette.accent.withValues(alpha: 0.16);
          }
          return palette.surfaceSubtle;
        }),
        hourMinuteTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return palette.textPrimary;
        }),
        hourMinuteShape: shape.outlinedBorder(
          shape.inputRadius.clamp(4, 16),
          side: BorderSide(color: palette.hairline, width: 1),
        ),
        dayPeriodColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.accent;
          return palette.surfaceSubtle;
        }),
        dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return palette.onAccent;
          return palette.textSecondary;
        }),
        dayPeriodBorderSide: BorderSide(
          color: palette.hairline,
          width: shape.borderWidth.clamp(1.0, 1.5),
        ),
        dayPeriodShape: shape.outlinedBorder(shape.chipRadius.clamp(4, 14)),
        entryModeIconColor: palette.textSecondary,
        helpTextStyle: textTheme.labelSmall,
        cancelButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.textSecondary,
        ),
        confirmButtonStyle: TextButton.styleFrom(
          foregroundColor: palette.accent,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: palette.surfaceSubtle,
        selectedColor: palette.accent.withValues(alpha: 0.16),
        disabledColor: palette.surfaceSubtle.withValues(alpha: 0.5),
        labelStyle: textTheme.bodySmall?.copyWith(
          color: palette.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: textTheme.bodySmall?.copyWith(
          color: palette.accent,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: palette.textSecondary, size: 16),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        side: BorderSide(
          color: palette.hairline,
          width: shape.borderWidth.clamp(1.0, 1.5),
        ),
        shape: shape.outlinedBorder(shape.chipRadius.clamp(2, 18)),
        elevation: 0,
        pressElevation: 0,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: palette.accent,
        linearTrackColor: palette.hairline,
        circularTrackColor: palette.hairline.withValues(alpha: 0.45),
        linearMinHeight: 4,
      ),
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 500),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2B2F3A) : const Color(0xFF1A1B1E),
          borderRadius: shape.borderRadiusOf(shape.chipRadius.clamp(4, 10)),
        ),
        textStyle: textTheme.bodySmall?.copyWith(
          color: Colors.white,
          fontSize: 12,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: palette.textSecondary,
        textColor: palette.textPrimary,
        titleTextStyle: textTheme.bodyMedium?.copyWith(
          color: palette.textPrimary,
          fontWeight: FontWeight.w500,
        ),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(
          color: palette.textMuted,
        ),
        shape: shape.outlinedBorder(shape.cardRadius.clamp(4, 16)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: palette.textSecondary,
          disabledForegroundColor: palette.textMuted,
          shape: shape.outlinedBorder(shape.chipRadius.clamp(4, 16)),
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: palette.accent,
        selectionColor: palette.accent.withValues(alpha: 0.24),
        selectionHandleColor: palette.accent,
      ),
      scrollbarTheme: ScrollbarThemeData(
        thumbColor: WidgetStatePropertyAll(
          palette.textMuted.withValues(alpha: 0.35),
        ),
        radius: Radius.circular(shape.chipRadius.clamp(2, 8)),
        thickness: const WidgetStatePropertyAll(4),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
        },
      ),
    );
  }
}
