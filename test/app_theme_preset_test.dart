import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gtask_widget/models/app_theme_preset.dart';
import 'package:gtask_widget/theme/app_theme.dart';

void main() {
  group('AppThemePreset', () {
    test('provides 12 themes including cute, cat, and new shape themes', () {
      expect(AppThemePreset.values.length, 12);
      expect(AppThemePreset.values.any((p) => p.isCute), isTrue);
      expect(AppThemePreset.mochi.isCute, isTrue);
      expect(AppThemePreset.mochi.badge, 'Cute');
      expect(AppThemePreset.neko.isCute, isTrue);
      expect(AppThemePreset.neko.hasCat, isTrue);
      expect(AppThemePreset.neko.badge, 'Cute Cat');
      expect(AppThemePreset.frosted.badge, 'Glass');
      expect(AppThemePreset.clay.badge, 'Tactile');
      expect(AppThemePreset.bloom.badge, 'Floral');
      expect(AppThemePreset.bloom.hasFlower, isTrue);
      expect(AppThemePreset.pixel.badge, '8-Bit');
      expect(AppThemePreset.petal.badge, 'Organic');
    });

    test('each theme defines distinct physical shape tokens', () {
      final minimal = AppShapeTokens.forPreset(AppThemePreset.minimal);
      final brutalist = AppShapeTokens.forPreset(AppThemePreset.brutalist);
      final pill = AppShapeTokens.forPreset(AppThemePreset.pill);
      final mochi = AppShapeTokens.forPreset(AppThemePreset.mochi);
      final neko = AppShapeTokens.forPreset(AppThemePreset.neko);
      final cutCorner = AppShapeTokens.forPreset(AppThemePreset.cutCorner);
      final notebook = AppShapeTokens.forPreset(AppThemePreset.notebook);
      final frosted = AppShapeTokens.forPreset(AppThemePreset.frosted);
      final clay = AppShapeTokens.forPreset(AppThemePreset.clay);
      final bloom = AppShapeTokens.forPreset(AppThemePreset.bloom);
      final pixel = AppShapeTokens.forPreset(AppThemePreset.pixel);
      final petal = AppShapeTokens.forPreset(AppThemePreset.petal);

      expect(brutalist.cardRadius, lessThan(minimal.cardRadius));
      expect(pill.navStyle, AppNavStyle.floatingPill);
      expect(mochi.checkShape, AppCheckShape.heart);
      expect(neko.checkShape, AppCheckShape.paw);
      expect(neko.navStyle, AppNavStyle.floatingPill);
      expect(cutCorner.beveled, isTrue);
      expect(cutCorner.checkShape, AppCheckShape.diamond);
      expect(notebook.headingFontFamily, 'serif');
      expect(minimal.checkShape, AppCheckShape.circle);

      expect(frosted.cardStyle, AppCardStyle.frosted);
      expect(frosted.checkShape, AppCheckShape.glowCircle);
      expect(frosted.navStyle, AppNavStyle.floatingPill);
      expect(clay.cardStyle, AppCardStyle.clay);
      expect(clay.checkShape, AppCheckShape.clayCircle);
      expect(clay.navStyle, AppNavStyle.floatingPill);
      expect(bloom.cardStyle, AppCardStyle.bloom);
      expect(bloom.checkShape, AppCheckShape.flower);
      expect(bloom.navStyle, AppNavStyle.floatingPill);
      expect(pixel.cardStyle, AppCardStyle.pixel);
      expect(pixel.checkShape, AppCheckShape.pixel);
      expect(pixel.shadowBlur, 0);
      expect(petal.cardStyle, AppCardStyle.petal);
      expect(petal.checkShape, AppCheckShape.leaf);
      expect(petal.navStyle, AppNavStyle.floatingPill);
    });

    test('fromId resolves known ids and falls back to minimal', () {
      expect(AppThemePreset.fromId('mochi'), AppThemePreset.mochi);
      expect(AppThemePreset.fromId('neko'), AppThemePreset.neko);
      expect(AppThemePreset.fromId('brutalist'), AppThemePreset.brutalist);
      expect(AppThemePreset.fromId('frosted'), AppThemePreset.frosted);
      expect(AppThemePreset.fromId('clay'), AppThemePreset.clay);
      expect(AppThemePreset.fromId('bloom'), AppThemePreset.bloom);
      expect(AppThemePreset.fromId('pixel'), AppThemePreset.pixel);
      expect(AppThemePreset.fromId('petal'), AppThemePreset.petal);
      expect(AppThemePreset.fromId('unknown'), AppThemePreset.minimal);
      expect(AppThemePreset.fromId(null), AppThemePreset.minimal);
    });
  });

  group('AppThemeConfig & AppTheme', () {
    test('parses and formats hex colors safely', () {
      const color = Color(0xFFEC4899);
      expect(AppThemeConfig.toHex(color), '#EC4899');
      expect(AppThemeConfig.tryParseHexColor('#EC4899'), color);
      expect(AppThemeConfig.tryParseHexColor('ec4899'), color);
      expect(AppThemeConfig.tryParseHexColor('invalid'), isNull);
    });

    test('applies custom color overrides to generated ThemeData', () {
      const config = AppThemeConfig(
        preset: AppThemePreset.mochi,
        customAccentHex: '#8B5CF6',
        customCanvasHex: '#FAF5FF',
      );
      final theme = AppTheme.fromConfig(config, brightness: Brightness.light);
      final palette = theme.extension<AppPalette>()!;
      final shape = theme.extension<AppShapeTokens>()!;

      expect(palette.accent, const Color(0xFF8B5CF6));
      expect(palette.canvas, const Color(0xFFFAF5FF));
      expect(shape.preset, AppThemePreset.mochi);
      expect(shape.checkShape, AppCheckShape.heart);
    });

    test('new themes build valid ThemeData in light and dark modes', () {
      const newPresets = [
        AppThemePreset.frosted,
        AppThemePreset.clay,
        AppThemePreset.bloom,
        AppThemePreset.pixel,
        AppThemePreset.petal,
      ];
      for (final preset in newPresets) {
        for (final brightness in Brightness.values) {
          final config = AppThemeConfig(
            preset: preset,
            customAccentHex: '#2563EB',
          );
          final theme = AppTheme.fromConfig(config, brightness: brightness);
          final palette = theme.extension<AppPalette>()!;
          final shape = theme.extension<AppShapeTokens>()!;

          expect(palette.accent, const Color(0xFF2563EB));
          expect(palette.isDark, brightness == Brightness.dark);
          expect(shape.preset, preset);
          expect(shape.cardDecoration(palette), isNotNull);
        }
      }
    });
  });
}
