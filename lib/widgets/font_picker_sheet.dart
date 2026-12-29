import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/app_font_preset.dart';
import '../theme/app_theme.dart';

/// Bottom-sheet drawer for selecting one of the 10 curated app fonts.
/// Keeps a live preview card pinned above the scrollable font list.
class FontPickerSheet extends StatefulWidget {
  const FontPickerSheet({
    super.key,
    required this.initialFont,
  });

  final AppFontPreset initialFont;

  static Future<AppFontPreset?> show(
    BuildContext context, {
    required AppFontPreset currentFont,
  }) {
    return showModalBottomSheet<AppFontPreset>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => FontPickerSheet(initialFont: currentFont),
    );
  }

  static String categoryLabel(AppLocalizations l10n, AppFontCategory category) {
    switch (category) {
      case AppFontCategory.system:
        return l10n.settingsFontCategorySystem;
      case AppFontCategory.sans:
        return l10n.settingsFontCategorySans;
      case AppFontCategory.rounded:
        return l10n.settingsFontCategoryRounded;
      case AppFontCategory.geometric:
        return l10n.settingsFontCategoryGeometric;
      case AppFontCategory.serif:
        return l10n.settingsFontCategorySerif;
      case AppFontCategory.mono:
        return l10n.settingsFontCategoryMono;
    }
  }

  static String fontLabel(AppLocalizations l10n, AppFontPreset preset) {
    return preset == AppFontPreset.system
        ? l10n.settingsFontSystemName
        : preset.displayName;
  }

  @override
  State<FontPickerSheet> createState() => _FontPickerSheetState();
}

class _FontPickerSheetState extends State<FontPickerSheet> {
  late AppFontPreset _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialFont;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.84;
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          // Drag handle
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: palette.hairline,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.settingsFontPickerTitle,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.commonCancel,
                  icon: Icon(
                    LucideIcons.x,
                    color: palette.textSecondary,
                    size: 22,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // Pinned preview of the selected font at the top of the list
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _FontPreviewCard(
              font: _selected,
              previewLabel: l10n.settingsFontPreviewLabel,
              heading: l10n.settingsFontPreviewHeading,
              body: l10n.settingsFontPreviewBody,
              fontName: FontPickerSheet.fontLabel(l10n, _selected),
              categoryLabel:
                  FontPickerSheet.categoryLabel(l10n, _selected.category),
            ),
          ),
          const SizedBox(height: 12),

          // Scrollable list of all 10 fonts
          Flexible(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: AppFontPreset.values.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final preset = AppFontPreset.values[index];
                final isSelected = preset == _selected;
                return _FontOptionRow(
                  preset: preset,
                  label: FontPickerSheet.fontLabel(l10n, preset),
                  category:
                      FontPickerSheet.categoryLabel(l10n, preset.category),
                  isSelected: isSelected,
                  onTap: () => setState(() => _selected = preset),
                );
              },
            ),
          ),

          // Bottom action bar
          Container(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomPadding),
            decoration: BoxDecoration(
              color: palette.surface,
              border: Border(
                top: BorderSide(color: palette.hairline, width: 1),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: shape.outlinedBorder(shape.buttonRadius.clamp(4, 24)),
                ),
                onPressed: () => Navigator.of(context).pop(_selected),
                child: Text(l10n.settingsFontApply),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FontPreviewCard extends StatelessWidget {
  const _FontPreviewCard({
    required this.font,
    required this.previewLabel,
    required this.heading,
    required this.body,
    required this.fontName,
    required this.categoryLabel,
  });

  final AppFontPreset font;
  final String previewLabel;
  final String heading;
  final String body;
  final String fontName;
  final String categoryLabel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(shape.cardRadius.clamp(8, 18)),
        border: Border.all(
          color: palette.hairline,
          width: shape.borderWidth.clamp(1.0, 1.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                previewLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: palette.textMuted,
                    ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(
                    shape.chipRadius.clamp(4, 8),
                  ),
                ),
                child: Text(
                  '$fontName · $categoryLabel',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: palette.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            heading,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: font.textStyle(
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.4,
              height: 1.2,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: font.textStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w400,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                '${font.sampleGlyphs}  0123456789',
                style: font.textStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              Text(
                '08:30 · 100%',
                style: font.textStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FontOptionRow extends StatelessWidget {
  const _FontOptionRow({
    required this.preset,
    required this.label,
    required this.category,
    required this.isSelected,
    required this.onTap,
  });

  final AppFontPreset preset;
  final String label;
  final String category;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.cardRadius.clamp(8.0, 16.0);

    return Material(
      color: isSelected
          ? palette.accent.withValues(alpha: 0.08)
          : palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(
          color: isSelected ? palette.accent : palette.hairline,
          width: isSelected ? 1.4 : 1.0,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              children: [
                // Monogram rendered in the font itself
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: isSelected
                        ? palette.accent.withValues(alpha: 0.14)
                        : palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(
                      shape.chipRadius.clamp(6, 10),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Aa',
                    style: preset.textStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? palette.accent : palette.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: preset.textStyle(
                          fontSize: 15,
                          fontWeight:
                              isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12,
                              color: palette.textMuted,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (isSelected)
                  Icon(
                    LucideIcons.circleCheck,
                    color: palette.accent,
                    size: 20,
                  )
                else
                  Icon(
                    LucideIcons.circle,
                    color: palette.hairline,
                    size: 20,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
