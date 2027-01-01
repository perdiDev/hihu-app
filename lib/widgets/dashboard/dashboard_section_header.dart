import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../theme/app_theme.dart';

/// Unified section header used across Beranda (Dashboard) sections for
/// consistent visual hierarchy, scannability, and optional in-context quick add.
class DashboardSectionHeader extends StatelessWidget {
  const DashboardSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.badgeText,
    this.badgeHighlight = false,
    this.onAdd,
    this.addTooltip,
    this.actionLabel,
    this.onAction,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? badgeText;
  final bool badgeHighlight;
  final VoidCallback? onAdd;
  final String? addTooltip;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final iconRadius = shape.chipRadius.clamp(6.0, 10.0);

    return Row(
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: palette.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(iconRadius),
          ),
          child: Icon(
            icon,
            size: 14.5,
            color: palette.accent,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (badgeText != null && badgeText!.isNotEmpty) ...[
                const SizedBox(width: 7),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeHighlight
                        ? palette.accent.withValues(alpha: 0.14)
                        : palette.surfaceSubtle,
                    borderRadius:
                        BorderRadius.circular(shape.chipRadius.clamp(6, 999)),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color:
                          badgeHighlight ? palette.accent : palette.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing!,
        ] else if (onAdd != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: addTooltip ?? '',
            child: Material(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(iconRadius),
              child: InkWell(
                borderRadius: BorderRadius.circular(iconRadius),
                onTap: onAdd,
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Icon(
                    LucideIcons.plus,
                    size: 16,
                    color: palette.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ] else if (actionLabel != null && onAction != null) ...[
          const SizedBox(width: 8),
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.only(left: 6, top: 4, bottom: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(width: 1),
                  Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: palette.accent,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Consistent empty state row inside a dashboard card, with optional CTA pill.
class DashboardEmptyState extends StatelessWidget {
  const DashboardEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.subtitle,
    this.actionLabel,
    this.onAction,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
  });

  final IconData icon;
  final String message;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final iconRadius = shape.chipRadius.clamp(8.0, 12.0);

    return Padding(
      padding: padding,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(iconRadius),
            ),
            child: Icon(
              icon,
              size: 18,
              color: palette.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 13,
                    fontWeight: subtitle != null ? FontWeight.w600 : FontWeight.w500,
                    color: subtitle != null
                        ? palette.textPrimary
                        : palette.textMuted,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(width: 8),
            Material(
              color: palette.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(shape.chipRadius.clamp(8, 999)),
              child: InkWell(
                borderRadius: BorderRadius.circular(shape.chipRadius.clamp(8, 999)),
                onTap: onAction,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Text(
                    actionLabel!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact pill for dashboard section headers showing completion progress
/// (e.g. a mini circular progress indicator paired with `done/total`).
class DashboardProgressPill extends StatelessWidget {
  const DashboardProgressPill({
    super.key,
    required this.done,
    required this.total,
  });

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final isAllDone = total > 0 && done >= total;
    final progress = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    final color = isAllDone ? palette.success : palette.accent;
    final radius = shape.chipRadius.clamp(8.0, 999.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.16 : 0.1),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 2.2,
              backgroundColor: color.withValues(alpha: 0.22),
              valueColor: AlwaysStoppedAnimation<Color>(color),
              strokeCap: StrokeCap.round,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$done/$total',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Spacious, calm empty state for un-carded dashboard sections.
class DashboardSectionEmptyState extends StatelessWidget {
  const DashboardSectionEmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.subtitle,
  });

  final IconData icon;
  final String message;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final radius = shape.cardRadius.clamp(12.0, 16.0);
    final iconRadius = shape.chipRadius.clamp(10.0, 14.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle.withValues(alpha: palette.isDark ? 0.4 : 0.55),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: palette.hairline.withValues(alpha: 0.8),
          width: 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(iconRadius),
            ),
            child: Icon(
              icon,
              size: 20,
              color: palette.accent,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
          if (subtitle != null && subtitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 12,
                color: palette.textMuted,
                height: 1.35,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Compact, un-carded section divider header for list screens (e.g. Todo).
/// Pairs an optional small icon badge, title, and tabular count pill with a
/// subtle hairline divider so grouped items stay lightweight and consistent.
class CompactSectionHeader extends StatelessWidget {
  const CompactSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.badgeText,
    this.accentColor,
    this.showDivider = false,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
  });

  final String title;
  final IconData? icon;
  final String? badgeText;
  final Color? accentColor;
  final bool showDivider;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final effectiveColor = accentColor ?? palette.textMuted;
    final iconRadius = shape.chipRadius.clamp(5.0, 8.0);
    final pillRadius = shape.chipRadius.clamp(6.0, 999.0);

    final content = Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: effectiveColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(iconRadius),
              ),
              child: Icon(
                icon,
                size: 13,
                color: effectiveColor,
              ),
            ),
            const SizedBox(width: 7),
          ],
          Flexible(
            flex: 0,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textSecondary,
                letterSpacing: 0.1,
              ),
            ),
          ),
          if (showDivider) ...[
            const SizedBox(width: 10),
            Expanded(
              child: Divider(
                height: 1,
                thickness: 1,
                color: palette.hairline.withValues(alpha: 0.75),
              ),
            ),
          ] else
            const Spacer(),
          if (trailing != null) ...[
            const SizedBox(width: 10),
            trailing!,
          ] else if (badgeText != null && badgeText!.isNotEmpty) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(pillRadius),
              ),
              child: Text(
                badgeText!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: palette.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;

    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: content,
    );
  }
}
