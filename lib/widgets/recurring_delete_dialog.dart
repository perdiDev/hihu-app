import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Scope chosen by the user when deleting a recurring task.
enum RecurringDeleteScope {
  /// Skip or advance past only the selected occurrence date.
  thisOnly,

  /// Stop repeating from the selected date onward while keeping prior history.
  thisAndFollowing,

  /// Delete the entire recurring task, including previous and future dates.
  allIncludingPrevious,
}

/// Shows a clean modal bottom sheet letting the user choose how to delete a
/// recurring task.
Future<RecurringDeleteScope?> showRecurringDeleteDialog(
  BuildContext context, {
  required String taskTitle,
  required DateTime anchorDate,
}) {
  final dateLabel = DateFormat('EEE, d MMM').format(anchorDate);
  return showModalBottomSheet<RecurringDeleteScope>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final theme = Theme.of(ctx);
      final palette = ctx.palette;
      final l10n = AppLocalizations.of(ctx);
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: palette.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                l10n.recurringDeleteTitle,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '"$taskTitle" · $dateLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textMuted,
                ),
              ),
              const SizedBox(height: 14),
              _DeleteOptionTile(
                icon: LucideIcons.calendar,
                title: l10n.recurringDeleteOnlyThis,
                subtitle: l10n.recurringDeleteOnlyThisSubtitle(dateLabel),
                color: palette.textPrimary,
                onTap: () => Navigator.pop(ctx, RecurringDeleteScope.thisOnly),
              ),
              Divider(height: 1, color: palette.hairline),
              _DeleteOptionTile(
                icon: LucideIcons.fastForward,
                title: l10n.recurringDeleteThisAndFollowing,
                subtitle: l10n.recurringDeleteThisAndFollowingSubtitle(dateLabel),
                color: palette.textPrimary,
                onTap: () =>
                    Navigator.pop(ctx, RecurringDeleteScope.thisAndFollowing),
              ),
              Divider(height: 1, color: palette.hairline),
              _DeleteOptionTile(
                icon: LucideIcons.trash2,
                title: l10n.recurringDeleteAll,
                subtitle: l10n.recurringDeleteAllSubtitle,
                color: palette.danger,
                onTap: () => Navigator.pop(
                  ctx,
                  RecurringDeleteScope.allIncludingPrevious,
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(l10n.commonCancel),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _DeleteOptionTile extends StatelessWidget {
  const _DeleteOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
