import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Modal bottom sheet drawer for choosing the app language, matching the
/// visual style of the onboarding language selector.
///
/// Returns `'system'`, `'en'`, `'id'`, or `null` if dismissed.
class LanguagePickerSheet extends StatelessWidget {
  const LanguagePickerSheet({
    super.key,
    required this.currentCode,
  });

  final String currentCode;

  static Future<String?> show(
    BuildContext context, {
    required Locale? currentLocale,
  }) {
    final currentCode = currentLocale?.languageCode ?? 'system';
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => LanguagePickerSheet(currentCode: currentCode),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 34,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    LucideIcons.globe,
                    size: 22,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.languagePickerTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.onboardingLanguageSubtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            LanguageOptionCard(
              palette: palette,
              label: l10n.languageSystem,
              subtitle: l10n.languageSystem.replaceAll('Default ', ''),
              leading: Container(
                width: 34,
                height: 24,
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: palette.hairline.withValues(alpha: 0.9),
                    width: 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  LucideIcons.smartphone,
                  size: 14,
                  color: palette.textSecondary,
                ),
              ),
              selected: currentCode == 'system',
              onTap: () => Navigator.of(context).pop('system'),
            ),
            const SizedBox(height: 10),
            LanguageOptionCard(
              palette: palette,
              label: 'Bahasa Indonesia',
              subtitle: 'Indonesia',
              leading: LanguageFlagBadge.indonesia(
                borderColor: palette.hairline,
              ),
              selected: currentCode == 'id',
              onTap: () => Navigator.of(context).pop('id'),
            ),
            const SizedBox(height: 10),
            LanguageOptionCard(
              palette: palette,
              label: 'English',
              subtitle: 'United States',
              leading: LanguageFlagBadge.english(
                borderColor: palette.hairline,
              ),
              selected: currentCode == 'en',
              onTap: () => Navigator.of(context).pop('en'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable card representing a language option, shared by onboarding and
/// the settings language drawer.
class LanguageOptionCard extends StatelessWidget {
  const LanguageOptionCard({
    super.key,
    required this.palette,
    required this.label,
    required this.subtitle,
    required this.leading,
    required this.selected,
    required this.onTap,
  });

  final AppPalette palette;
  final String label;
  final String subtitle;
  final Widget leading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? palette.accent.withValues(alpha: palette.isDark ? 0.16 : 0.08)
          : palette.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? palette.accent : palette.hairline,
              width: selected ? 1.6 : 1.0,
            ),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? palette.accent : Colors.transparent,
                  border: Border.all(
                    color: selected ? palette.accent : palette.hairline,
                    width: 1.5,
                  ),
                ),
                child: selected
                    ? Icon(
                        LucideIcons.check,
                        size: 13,
                        color: palette.onAccent,
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact rounded flag badge used inside [LanguageOptionCard].
class LanguageFlagBadge extends StatelessWidget {
  const LanguageFlagBadge({
    super.key,
    required this.painter,
    required this.borderColor,
  });

  factory LanguageFlagBadge.indonesia({required Color borderColor}) =>
      LanguageFlagBadge(
        painter: const _IndonesiaFlagPainter(),
        borderColor: borderColor,
      );

  factory LanguageFlagBadge.english({required Color borderColor}) =>
      LanguageFlagBadge(
        painter: const _UsFlagPainter(),
        borderColor: borderColor,
      );

  final CustomPainter painter;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 24,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: borderColor.withValues(alpha: 0.9), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: painter),
    );
  }
}

class _IndonesiaFlagPainter extends CustomPainter {
  const _IndonesiaFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()..color = const Color(0xFFCE1126);
    final whitePaint = Paint()..color = const Color(0xFFFFFFFF);
    final halfHeight = size.height / 2;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, halfHeight), redPaint);
    canvas.drawRect(
      Rect.fromLTWH(0, halfHeight, size.width, halfHeight),
      whitePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _UsFlagPainter extends CustomPainter {
  const _UsFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final redPaint = Paint()..color = const Color(0xFFB22234);
    final whitePaint = Paint()..color = const Color(0xFFFFFFFF);
    final bluePaint = Paint()..color = const Color(0xFF3C3B6E);

    const stripeCount = 7;
    final stripeHeight = size.height / stripeCount;
    for (var i = 0; i < stripeCount; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, i * stripeHeight, size.width, stripeHeight + 0.5),
        i.isEven ? redPaint : whitePaint,
      );
    }

    final cantonWidth = size.width * 0.44;
    final cantonHeight = stripeHeight * 4;
    canvas.drawRect(
      Rect.fromLTWH(0, 0, cantonWidth, cantonHeight),
      bluePaint,
    );

    const rows = 3;
    const cols = 3;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final cx = cantonWidth * (c + 0.5) / cols;
        final cy = cantonHeight * (r + 0.5) / rows;
        canvas.drawCircle(Offset(cx, cy), 0.95, whitePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
