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
  });

  final IconData icon;
  final String title;
  final String? badgeText;
  final bool badgeHighlight;
  final VoidCallback? onAdd;
  final String? addTooltip;
  final String? actionLabel;
  final VoidCallback? onAction;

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
        if (actionLabel != null && onAction != null) ...[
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
  });

  final IconData icon;
  final String message;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final iconRadius = shape.chipRadius.clamp(8.0, 12.0);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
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
