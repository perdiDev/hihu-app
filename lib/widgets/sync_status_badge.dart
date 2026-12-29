import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

/// Compact pill indicator showing live sync state (Syncing, Synced, or Error/Offline).
class SyncStatusBadge extends StatelessWidget {
  const SyncStatusBadge({
    super.key,
    required this.isSyncing,
    this.lastSyncedAt,
    this.hasError = false,
    this.pendingCount = 0,
    this.onTap,
  });

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final bool hasError;
  final int pendingCount;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    final Color dotColor;
    final String label;

    if (isSyncing) {
      dotColor = palette.accent;
      label = 'Syncing...';
    } else if (pendingCount > 0) {
      dotColor = palette.warning;
      label = '$pendingCount menunggu sync';
    } else if (hasError) {
      dotColor = palette.warning;
      label = 'Offline';
    } else if (lastSyncedAt != null) {
      dotColor = palette.success;
      label = 'Synced ${DateFormat('HH:mm').format(lastSyncedAt!)}';
    } else {
      dotColor = palette.textMuted;
      label = 'Local';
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
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: hasError ? palette.warning : palette.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
