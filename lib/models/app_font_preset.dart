import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Typographic category shown as a quiet badge in the font picker drawer.
enum AppFontCategory {
  system,
  sans,
  rounded,
  geometric,
  serif,
  mono,
}

/// Curated set of 10 app-wide font options (System Default + 9 Google Fonts).
enum AppFontPreset {
  system(
    id: 'system',
    displayName: 'System Default',
    category: AppFontCategory.system,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  inter(
    id: 'inter',
    displayName: 'Inter',
    category: AppFontCategory.sans,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  plusJakartaSans(
    id: 'plus_jakarta_sans',
    displayName: 'Plus Jakarta Sans',
    category: AppFontCategory.geometric,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  poppins(
    id: 'poppins',
    displayName: 'Poppins',
    category: AppFontCategory.geometric,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  dmSans(
    id: 'dm_sans',
    displayName: 'DM Sans',
    category: AppFontCategory.sans,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  nunito(
    id: 'nunito',
    displayName: 'Nunito',
    category: AppFontCategory.rounded,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  spaceGrotesk(
    id: 'space_grotesk',
    displayName: 'Space Grotesk',
    category: AppFontCategory.geometric,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  lora(
    id: 'lora',
    displayName: 'Lora',
    category: AppFontCategory.serif,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  merriweather(
    id: 'merriweather',
    displayName: 'Merriweather',
    category: AppFontCategory.serif,
    sampleGlyphs: 'Aa Bb Cc',
  ),
  jetBrainsMono(
    id: 'jetbrains_mono',
    displayName: 'JetBrains Mono',
    category: AppFontCategory.mono,
    sampleGlyphs: '01 Aa {}',
  );

  const AppFontPreset({
    required this.id,
    required this.displayName,
    required this.category,
    required this.sampleGlyphs,
  });

  final String id;
  final String displayName;
  final AppFontCategory category;
  final String sampleGlyphs;

  static AppFontPreset fromId(String? id) {
    if (id == null) return AppFontPreset.system;
    for (final preset in AppFontPreset.values) {
      if (preset.id == id) return preset;
    }
    return AppFontPreset.system;
  }

  /// Applies this font family to an entire [TextTheme].
  TextTheme applyToTextTheme(TextTheme base) {
    switch (this) {
      case AppFontPreset.system:
        return base;
      case AppFontPreset.inter:
        return GoogleFonts.interTextTheme(base);
      case AppFontPreset.plusJakartaSans:
        return GoogleFonts.plusJakartaSansTextTheme(base);
      case AppFontPreset.poppins:
        return GoogleFonts.poppinsTextTheme(base);
      case AppFontPreset.dmSans:
        return GoogleFonts.dmSansTextTheme(base);
      case AppFontPreset.nunito:
        return GoogleFonts.nunitoTextTheme(base);
      case AppFontPreset.spaceGrotesk:
        return GoogleFonts.spaceGroteskTextTheme(base);
      case AppFontPreset.lora:
        return GoogleFonts.loraTextTheme(base);
      case AppFontPreset.merriweather:
        return GoogleFonts.merriweatherTextTheme(base);
      case AppFontPreset.jetBrainsMono:
        return GoogleFonts.jetBrainsMonoTextTheme(base);
    }
  }

  /// Returns a [TextStyle] rendered in this font family (useful for previews
  /// and list rows in the font picker drawer).
  TextStyle textStyle({
    TextStyle? base,
    double? fontSize,
    FontWeight? fontWeight,
    double? letterSpacing,
    double? height,
    Color? color,
    List<FontFeature>? fontFeatures,
  }) {
    final style = (base ?? const TextStyle()).copyWith(
      fontSize: fontSize,
      fontWeight: fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      color: color,
      fontFeatures: fontFeatures,
    );
    switch (this) {
      case AppFontPreset.system:
        return style;
      case AppFontPreset.inter:
        return GoogleFonts.inter(textStyle: style);
      case AppFontPreset.plusJakartaSans:
        return GoogleFonts.plusJakartaSans(textStyle: style);
      case AppFontPreset.poppins:
        return GoogleFonts.poppins(textStyle: style);
      case AppFontPreset.dmSans:
        return GoogleFonts.dmSans(textStyle: style);
      case AppFontPreset.nunito:
        return GoogleFonts.nunito(textStyle: style);
      case AppFontPreset.spaceGrotesk:
        return GoogleFonts.spaceGrotesk(textStyle: style);
      case AppFontPreset.lora:
        return GoogleFonts.lora(textStyle: style);
      case AppFontPreset.merriweather:
        return GoogleFonts.merriweather(textStyle: style);
      case AppFontPreset.jetBrainsMono:
        return GoogleFonts.jetBrainsMono(textStyle: style);
    }
  }
}
