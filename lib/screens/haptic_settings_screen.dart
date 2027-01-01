import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/haptic_feedback_model.dart';
import '../providers/haptic_controller.dart';
import '../theme/app_theme.dart';

/// Settings screen for customizing global haptic feedback, strength,
/// and per-category tactile patterns with instant preview.
class HapticSettingsScreen extends StatelessWidget {
  const HapticSettingsScreen({super.key});

  static String intensityLabel(AppLocalizations l10n, HapticIntensity intensity) {
    switch (intensity) {
      case HapticIntensity.light:
        return l10n.hapticIntensityLight;
      case HapticIntensity.medium:
        return l10n.hapticIntensityMedium;
      case HapticIntensity.heavy:
        return l10n.hapticIntensityHeavy;
    }
  }

  static String statusLabel(AppLocalizations l10n, HapticController controller) {
    if (!controller.enabled) return l10n.hapticStatusOff;
    return l10n.hapticStatusOn(intensityLabel(l10n, controller.intensity));
  }

  static String categoryTitle(AppLocalizations l10n, HapticCategory category) {
    switch (category) {
      case HapticCategory.navigation:
        return l10n.hapticCategoryNavigation;
      case HapticCategory.selection:
        return l10n.hapticCategorySelection;
      case HapticCategory.completion:
        return l10n.hapticCategoryCompletion;
      case HapticCategory.action:
        return l10n.hapticCategoryAction;
      case HapticCategory.warning:
        return l10n.hapticCategoryWarning;
      case HapticCategory.game:
        return l10n.hapticCategoryGame;
    }
  }

  static String categoryDesc(AppLocalizations l10n, HapticCategory category) {
    switch (category) {
      case HapticCategory.navigation:
        return l10n.hapticCategoryNavigationDesc;
      case HapticCategory.selection:
        return l10n.hapticCategorySelectionDesc;
      case HapticCategory.completion:
        return l10n.hapticCategoryCompletionDesc;
      case HapticCategory.action:
        return l10n.hapticCategoryActionDesc;
      case HapticCategory.warning:
        return l10n.hapticCategoryWarningDesc;
      case HapticCategory.game:
        return l10n.hapticCategoryGameDesc;
    }
  }

  static IconData categoryIcon(HapticCategory category) {
    switch (category) {
      case HapticCategory.navigation:
        return LucideIcons.compass;
      case HapticCategory.selection:
        return LucideIcons.slidersHorizontal;
      case HapticCategory.completion:
        return LucideIcons.circleCheckBig;
      case HapticCategory.action:
        return LucideIcons.hand;
      case HapticCategory.warning:
        return LucideIcons.triangleAlert;
      case HapticCategory.game:
        return LucideIcons.gamepad2;
    }
  }

  static String patternLabel(AppLocalizations l10n, HapticPattern pattern) {
    switch (pattern) {
      case HapticPattern.none:
        return l10n.hapticPatternNone;
      case HapticPattern.swipe:
        return l10n.hapticPatternSwipe;
      case HapticPattern.selectionClick:
        return l10n.hapticPatternSelectionClick;
      case HapticPattern.lightImpact:
        return l10n.hapticPatternLightImpact;
      case HapticPattern.mediumImpact:
        return l10n.hapticPatternMediumImpact;
      case HapticPattern.heavyImpact:
        return l10n.hapticPatternHeavyImpact;
      case HapticPattern.vibrate:
        return l10n.hapticPatternVibrate;
      case HapticPattern.doubleTap:
        return l10n.hapticPatternDoubleTap;
      case HapticPattern.success:
        return l10n.hapticPatternSuccess;
      case HapticPattern.warning:
        return l10n.hapticPatternWarning;
      case HapticPattern.error:
        return l10n.hapticPatternError;
    }
  }

  static String patternDesc(AppLocalizations l10n, HapticPattern pattern) {
    switch (pattern) {
      case HapticPattern.none:
        return l10n.hapticPatternNoneDesc;
      case HapticPattern.swipe:
        return l10n.hapticPatternSwipeDesc;
      case HapticPattern.selectionClick:
        return l10n.hapticPatternSelectionClickDesc;
      case HapticPattern.lightImpact:
        return l10n.hapticPatternLightImpactDesc;
      case HapticPattern.mediumImpact:
        return l10n.hapticPatternMediumImpactDesc;
      case HapticPattern.heavyImpact:
        return l10n.hapticPatternHeavyImpactDesc;
      case HapticPattern.vibrate:
        return l10n.hapticPatternVibrateDesc;
      case HapticPattern.doubleTap:
        return l10n.hapticPatternDoubleTapDesc;
      case HapticPattern.success:
        return l10n.hapticPatternSuccessDesc;
      case HapticPattern.warning:
        return l10n.hapticPatternWarningDesc;
      case HapticPattern.error:
        return l10n.hapticPatternErrorDesc;
    }
  }

  Future<void> _showPatternPicker(
    BuildContext context,
    HapticController controller,
    HapticCategory category,
  ) async {
    final l10n = AppLocalizations.of(context);
    final current = controller.patternFor(category);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final palette = sheetContext.palette;
        final shape = sheetContext.shape;
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Text(
                    l10n.hapticPatternPickerTitle(categoryTitle(l10n, category)),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                    itemCount: HapticPattern.values.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 4),
                    itemBuilder: (_, index) {
                      final pattern = HapticPattern.values[index];
                      final isSelected = pattern == current;
                      return Material(
                        color: isSelected
                            ? palette.accent.withValues(alpha: 0.12)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(
                          shape.cardRadius.clamp(8, 16),
                        ),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              shape.cardRadius.clamp(8, 16),
                            ),
                          ),
                          leading: Icon(
                            pattern == HapticPattern.none
                                ? LucideIcons.volumeOff
                                : LucideIcons.vibrate,
                            size: 18,
                            color: isSelected
                                ? palette.accent
                                : palette.textSecondary,
                          ),
                          title: Text(
                            patternLabel(l10n, pattern),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? palette.accent
                                  : palette.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            patternDesc(l10n, pattern),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (pattern != HapticPattern.none)
                                IconButton(
                                  tooltip: l10n.hapticPreviewTooltip,
                                  icon: Icon(
                                    LucideIcons.play,
                                    size: 16,
                                    color: palette.textSecondary,
                                  ),
                                  onPressed: () => controller.preview(pattern),
                                ),
                              if (isSelected)
                                Icon(
                                  LucideIcons.check,
                                  size: 18,
                                  color: palette.accent,
                                ),
                            ],
                          ),
                          onTap: () async {
                            await controller.setPattern(category, pattern);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop();
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final controller = context.watch<HapticController>();
    final enabled = controller.enabled;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.hapticSettingsTitle),
        actions: [
          if (!controller.settings.isDefault)
            IconButton(
              tooltip: l10n.hapticResetDefaults,
              icon: const Icon(LucideIcons.rotateCcw, size: 20),
              onPressed: () async {
                await controller.resetToDefaults();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.hapticResetFeedback)),
                );
              },
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          // Master toggle card
          _CardGroup(
            children: [
              SwitchListTile.adaptive(
                value: enabled,
                onChanged: controller.setEnabled,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                secondary: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (enabled ? palette.accent : palette.textMuted)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    enabled ? LucideIcons.vibrate : LucideIcons.vibrateOff,
                    size: 20,
                    color: enabled ? palette.accent : palette.textMuted,
                  ),
                ),
                title: Text(
                  l10n.hapticMasterToggleTitle,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                subtitle: Text(
                  l10n.hapticMasterToggleSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ),
              if (enabled) ...[
                Divider(height: 1, indent: 68, color: palette.hairline),
                SwitchListTile.adaptive(
                  value: controller.vibrationEnabled,
                  onChanged: controller.setVibrationEnabled,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  secondary: Icon(
                    LucideIcons.vibrate,
                    size: 18,
                    color: controller.vibrationEnabled
                        ? palette.accent
                        : palette.textMuted,
                  ),
                  title: Text(
                    l10n.hapticVibrationToggleTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    l10n.hapticVibrationToggleSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
                Divider(height: 1, indent: 68, color: palette.hairline),
                SwitchListTile.adaptive(
                  value: controller.soundEnabled,
                  onChanged: controller.setSoundEnabled,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  secondary: Icon(
                    controller.soundEnabled
                        ? LucideIcons.volume2
                        : LucideIcons.volumeOff,
                    size: 18,
                    color: controller.soundEnabled
                        ? palette.accent
                        : palette.textMuted,
                  ),
                  title: Text(
                    l10n.hapticSoundToggleTitle,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    l10n.hapticSoundToggleSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 20),

          // Global Intensity Selector
          _SectionHeader(title: l10n.hapticIntensitySection),
          const SizedBox(height: 8),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: enabled ? 1.0 : 0.45,
            child: IgnorePointer(
              ignoring: !enabled,
              child: _CardGroup(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: HapticIntensity.values.map((level) {
                            final selected = controller.intensity == level;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  right: level == HapticIntensity.heavy ? 0 : 8,
                                ),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(
                                    shape.buttonRadius.clamp(8, 14),
                                  ),
                                  onTap: () => controller.setIntensity(level),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? palette.accent
                                          : palette.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(
                                        shape.buttonRadius.clamp(8, 14),
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? palette.accent
                                            : palette.hairline,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        intensityLabel(l10n, level),
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: selected
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                          color: selected
                                              ? palette.onAccent
                                              : palette.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.hapticIntensityHint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Per-category customization
          _SectionHeader(title: l10n.hapticCategoriesSection),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Text(
              l10n.hapticCategoriesHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: enabled ? 1.0 : 0.45,
            child: IgnorePointer(
              ignoring: !enabled,
              child: _CardGroup(
                children: [
                  for (var i = 0; i < HapticCategory.values.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 62,
                        color: palette.hairline,
                      ),
                    _CategoryTile(
                      category: HapticCategory.values[i],
                      pattern: controller.patternFor(HapticCategory.values[i]),
                      onTap: () => _showPatternPicker(
                        context,
                        controller,
                        HapticCategory.values[i],
                      ),
                      onPreview: () => controller.preview(
                        controller.patternFor(HapticCategory.values[i]),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: context.palette.textMuted,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
      ),
    );
  }
}

class _CardGroup extends StatelessWidget {
  const _CardGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(shape.cardRadius.clamp(10, 20)),
        side: BorderSide(color: palette.hairline, width: shape.borderWidth),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.pattern,
    required this.onTap,
    required this.onPreview,
  });

  final HapticCategory category;
  final HapticPattern pattern;
  final VoidCallback onTap;
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final isMuted = pattern == HapticPattern.none;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: (isMuted ? palette.textMuted : palette.accent)
                    .withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                HapticSettingsScreen.categoryIcon(category),
                size: 18,
                color: isMuted ? palette.textMuted : palette.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    HapticSettingsScreen.categoryTitle(l10n, category),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    HapticSettingsScreen.categoryDesc(l10n, category),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: (isMuted ? palette.textMuted : palette.accent)
                          .withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(
                        shape.chipRadius.clamp(6, 10),
                      ),
                    ),
                    child: Text(
                      HapticSettingsScreen.patternLabel(l10n, pattern),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: isMuted ? palette.textMuted : palette.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (!isMuted)
              IconButton(
                tooltip: l10n.hapticPreviewTooltip,
                icon: Icon(
                  LucideIcons.play,
                  size: 16,
                  color: palette.textSecondary,
                ),
                onPressed: onPreview,
              ),
            Icon(
              LucideIcons.chevronRight,
              size: 18,
              color: palette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
