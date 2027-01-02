import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/wrapped_stats.dart';
import '../../theme/app_theme.dart';
import '../misa_mascot.dart';

/// Dedicated dashboard banner card for a single Hihuu Wrapped period
/// (either Weekly or Monthly). When both periods are active at the same time,
/// render two separate [WrappedEntryCard] instances instead of merging them.
class WrappedEntryCard extends StatelessWidget {
  const WrappedEntryCard({
    super.key,
    required this.period,
    required this.onTap,
    this.isUnread = false,
  });

  final WrappedPeriod period;
  final VoidCallback onTap;
  final bool isUnread;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final isMonthly = period == WrappedPeriod.monthly;

    final tintColor = isMonthly
        ? (palette.isDark ? const Color(0xFFF5B841) : const Color(0xFFD98A00))
        : palette.accent;
    final iconRadius = shape.chipRadius.clamp(12.0, 16.0);
    final badgeRadius = shape.chipRadius.clamp(6.0, 999.0);

    final periodLabel = isMonthly ? l10n.wrappedMonthly : l10n.wrappedWeekly;
    final title = isMonthly
        ? l10n.wrappedMonthlyBannerTitle
        : l10n.wrappedWeeklyBannerTitle;
    final subtitle = isMonthly
        ? l10n.wrappedMonthlyBannerSubtitle
        : l10n.wrappedWeeklyBannerSubtitle;

    return Container(
      decoration: shape.cardDecoration(palette),
      child: Material(
        color: Colors.transparent,
        shape: shape.outlinedBorder(shape.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tintColor.withValues(alpha: palette.isDark ? 0.18 : 0.10),
                  tintColor.withValues(alpha: palette.isDark ? 0.04 : 0.02),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.55, 1.0],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: palette.isDark ? 0.22 : 0.16),
                    borderRadius: BorderRadius.circular(iconRadius),
                  ),
                  child: Center(
                    child: MisaMascot(
                      size: 40,
                      pose: isMonthly ? MisaPose.sitting : MisaPose.standing,
                      expression: MisaExpression.celebrating,
                      animation: MisaAnimation.idle,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isMonthly
                                    ? LucideIcons.sparkles
                                    : LucideIcons.calendarRange,
                                size: 12,
                                color: tintColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${l10n.wrappedTitle} · $periodLabel',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                  color: tintColor,
                                ),
                              ),
                            ],
                          ),
                          if (isUnread)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 1.5,
                              ),
                              decoration: BoxDecoration(
                                color: tintColor,
                                borderRadius: BorderRadius.circular(badgeRadius),
                              ),
                              child: Text(
                                l10n.wrappedBannerBadgeNew,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                  color: palette.isDark
                                      ? const Color(0xFF141414)
                                      : Colors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: palette.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: palette.isDark ? 0.20 : 0.14),
                    borderRadius: BorderRadius.circular(
                      shape.chipRadius.clamp(10.0, 999.0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.wrappedBannerCta,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: tintColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        LucideIcons.chevronRight,
                        size: 14,
                        color: tintColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
