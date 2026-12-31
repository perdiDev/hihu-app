import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/wrapped_stats.dart';
import '../../screens/wrapped_screen.dart';
import '../../theme/app_theme.dart';
import '../misa_mascot.dart';

/// Compact dashboard entry card inviting the user to open their Weekly or
/// Monthly Hihuu Wrapped recap.
class WrappedEntryCard extends StatelessWidget {
  const WrappedEntryCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final iconRadius = shape.chipRadius.clamp(10.0, 14.0);

    return Container(
      decoration: shape.cardDecoration(palette),
      child: Material(
        color: Colors.transparent,
        shape: shape.outlinedBorder(shape.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => WrappedScreen.open(context),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  palette.accent.withValues(alpha: palette.isDark ? 0.14 : 0.08),
                  Colors.transparent,
                ],
              ),
            ),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(iconRadius),
                  ),
                  child: Center(
                    child: shape.showsMisa
                        ? const MisaMascot(
                            size: 38,
                            pose: MisaPose.standing,
                            expression: MisaExpression.celebrating,
                            animation: MisaAnimation.idle,
                          )
                        : Icon(
                            LucideIcons.sparkles,
                            size: 20,
                            color: palette.accent,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.wrappedEntryTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.wrappedEntrySubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _QuickPeriodPill(
                  label: l10n.wrappedWeekly,
                  onTap: () => WrappedScreen.open(
                    context,
                    initialPeriod: WrappedPeriod.weekly,
                  ),
                ),
                const SizedBox(width: 6),
                _QuickPeriodPill(
                  label: l10n.wrappedMonthly,
                  onTap: () => WrappedScreen.open(
                    context,
                    initialPeriod: WrappedPeriod.monthly,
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

class _QuickPeriodPill extends StatelessWidget {
  const _QuickPeriodPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    return Material(
      color: palette.accent.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(shape.chipRadius.clamp(8, 999)),
      child: InkWell(
        borderRadius: BorderRadius.circular(shape.chipRadius.clamp(8, 999)),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: palette.accent,
            ),
          ),
        ),
      ),
    );
  }
}
