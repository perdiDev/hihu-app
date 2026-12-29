import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

/// Compact pill indicator showing live sync state (Syncing, Synced, Offline, or Error).
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({
    super.key,
    required this.isSyncing,
    this.lastSyncedAt,
    this.hasError = false,
    this.errorLabel,
    this.isOffline = true,
    this.pendingCount = 0,
    this.onTap,
  });

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final bool hasError;
  final String? errorLabel;
  final bool isOffline;
  final int pendingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    final Color dotColor;
    final String label;
    final Color labelColor;

    if (isSyncing) {
      dotColor = palette.accent;
      label = l10n.syncSyncing;
      labelColor = palette.textMuted;
    } else if (pendingCount > 0) {
      dotColor = palette.warning;
      label = l10n.syncPending(pendingCount);
      labelColor = palette.textMuted;
    } else if (hasError) {
      dotColor = isOffline ? palette.warning : palette.danger;
      label = errorLabel ?? (isOffline ? l10n.syncOffline : l10n.syncError);
      labelColor = dotColor;
    } else if (lastSyncedAt != null) {
      dotColor = palette.success;
      label = l10n.syncSyncedAt(DateFormat('HH:mm').format(lastSyncedAt!));
      labelColor = palette.textMuted;
    } else {
      dotColor = palette.textMuted;
      label = l10n.syncLocal;
      labelColor = palette.textMuted;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: labelColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
