import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/app_theme_preset.dart';
import '../providers/theme_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/dino_character_art.dart';
import '../widgets/theme_preview_card.dart';
import 'theme_customizer_screen.dart';

/// Gallery screen displaying all app themes with live shape previews BEFORE
/// entering color customization.
class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final l10n = AppLocalizations.of(context);
    final themeController = context.watch<ThemeController>();
    final config = themeController.config;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Text(l10n.themeTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          // Large live preview of the currently selected theme's shape & colors.
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Row(
              children: [
                Text(l10n.themePreviewSection, style: theme.textTheme.labelSmall),
                const Spacer(),
                Text(
                  '${config.preset.name} · ${config.preset.badge}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.accent,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          ThemeMiniAppPreview(palette: palette, shape: shape),
          const SizedBox(height: 12),

          // CTA to enter color customization AFTER previewing the theme shape.
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(LucideIcons.slidersHorizontal, size: 18),
              label: Text(
                config.hasCustomColors
                    ? l10n.themeCustomizeColorsCustomized
                    : l10n.themeCustomizeColors,
              ),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ThemeCustomizerScreen(),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(l10n.themeAppearanceModeSection, style: theme.textTheme.labelSmall),
          ),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(l10n.themeModeSystem),
                  icon: const Icon(LucideIcons.sunMoon, size: 16),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text(l10n.themeModeLight),
                  icon: const Icon(LucideIcons.sun, size: 16),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  label: Text(l10n.themeModeDark),
                  icon: const Icon(LucideIcons.moon, size: 16),
                ),
              ],
              selected: {config.themeMode},
              onSelectionChanged: (selection) {
                themeController.setThemeMode(selection.first);
              },
            ),
          ),

          if (!config.preset.hasCharacterMascot) ...[
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                l10n.themeMascotSection,
                style: theme.textTheme.labelSmall,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: shape.cardDecoration(palette),
              child: Row(
                children: [
                  const DinoCharacterArt(
                    size: 40,
                    expression: DinoExpression.happy,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.themeDinoMascotTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.themeDinoMascotSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    value: config.showDefaultMascot,
                    onChanged: (value) {
                      themeController.setShowDefaultMascot(value);
                    },
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Row(
              children: [
                Text(
                  l10n.themeShapesSection(AppThemePreset.values.length),
                  style: theme.textTheme.labelSmall,
                ),
                const Spacer(),
                Text(
                  l10n.themeTapToPreview,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),

          // 2-column gallery where every card renders its own shape mini-preview.
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: AppThemePreset.values.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (context, index) {
              final preset = AppThemePreset.values[index];
              final selected = preset == config.preset;
              final previewPalette = selected
                  ? palette
                  : AppPalette.forPreset(preset, isDark: isDark);
              final previewShape = AppShapeTokens.forPreset(
                preset,
                showDefaultMascot: selected && config.showDefaultMascot,
              );

              return _ThemePresetCard(
                preset: preset,
                previewPalette: previewPalette,
                previewShape: previewShape,
                selected: selected,
                onTap: () => themeController.selectPreset(preset),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ThemePresetCard extends StatelessWidget {
  const _ThemePresetCard({
    required this.preset,
    required this.previewPalette,
    required this.previewShape,
    required this.selected,
    required this.onTap,
  });

  final AppThemePreset preset;
  final AppPalette previewPalette;
  final AppShapeTokens previewShape;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final activeShape = context.shape;

    final borderColor = selected ? previewPalette.accent : palette.hairline;
    final borderWidth = selected ? 2.0 : activeShape.borderWidth;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(10),
        decoration: activeShape.cardDecoration(
          palette,
          borderColorOverride: borderColor,
          borderWidthOverride: borderWidth,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: IgnorePointer(
                child: ThemeMiniAppPreview(
                  palette: previewPalette,
                  shape: previewShape,
                  compact: true,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              preset.hasCat
                                  ? '${preset.name} =^.^='
                                  : preset.hasDino
                                      ? '${preset.name} ✦'
                                      : preset.isCute
                                          ? '${preset.name} ♡'
                                          : preset.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        preset.badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? previewPalette.accent
                              : palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected
                        ? previewPalette.accent
                        : palette.surfaceSubtle,
                    border: Border.all(
                      color: selected
                          ? previewPalette.accent
                          : palette.hairline,
                    ),
                  ),
                  child: selected
                      ? Icon(
                          LucideIcons.check,
                          size: 14,
                          color: previewPalette.onAccent,
                        )
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
