import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/task_status.dart';
import '../theme/app_theme.dart';

/// Compact pill displaying a task's progress [TaskStatus].
class TaskStatusBadge extends StatelessWidget {
  const TaskStatusBadge({
    super.key,
    required this.status,
    this.onTap,
    this.compact = false,
  });

  final TaskStatus status;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final color = status.color;

    final child = Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 2 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.28),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            status.icon,
            size: compact ? 11.5 : 13,
            color: color,
          ),
          const SizedBox(width: 4),
          Text(
            status.localizedLabel(l10n),
            style: theme.textTheme.labelSmall?.copyWith(
              fontSize: compact ? 10.5 : 11,
              fontWeight: FontWeight.w600,
              color: color,
              height: 1.1,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return child;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () {
        HapticFeedback.selectionClick();
        onTap!();
      },
      child: child,
    );
  }
}

/// Shows a bottom sheet allowing the user to pick one of the 4 [TaskStatus]
/// values (`To Do`, `In Progress`, `Blocked`, `Done`).
Future<TaskStatus?> showTaskStatusPickerSheet(
  BuildContext context, {
  required TaskStatus currentStatus,
}) {
  final l10n = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final palette = context.palette;
  final shape = context.shape;

  return showModalBottomSheet<TaskStatus>(
    context: context,
    useSafeArea: true,
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.textMuted.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  l10n.taskStatusPickerTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 10),
              for (final status in TaskStatus.values)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: Colors.transparent,
                    shape: shape.outlinedBorder(shape.cardRadius.clamp(4, 14)),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        Navigator.of(ctx).pop(status);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: shape.cardDecoration(
                          palette,
                          radiusOverride: shape.cardRadius.clamp(4, 14),
                          colorOverride: status == currentStatus
                              ? status.color.withValues(alpha: 0.10)
                              : palette.canvas,
                          borderColorOverride: status == currentStatus
                              ? status.color.withValues(alpha: 0.45)
                              : palette.hairline,
                          showShadow: false,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              status.icon,
                              size: 20,
                              color: status.color,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                status.localizedLabel(l10n),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: status == currentStatus
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            if (status == currentStatus)
                              Icon(
                                LucideIcons.check,
                                size: 18,
                                color: status.color,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
