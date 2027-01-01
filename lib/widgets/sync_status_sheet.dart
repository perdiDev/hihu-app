import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/sync_status_controller.dart';
import '../services/app_database.dart';
import '../theme/app_theme.dart';
import 'misa_mascot.dart';

/// Compact bottom sheet showing native cloud sync status, WebSocket state,
/// last synced timestamp, per-domain pending offline queue counts, and actions
/// to trigger a manual sync or clear stuck queued mutations.
class SyncStatusSheet extends StatelessWidget {
  const SyncStatusSheet({
    super.key,
    required this.onSyncNow,
    this.onConnectAccount,
    this.onClearQueue,
    this.onRetryFailedMutation,
    this.onDismissFailedMutation,
  });

  final Future<void> Function() onSyncNow;
  final Future<void> Function()? onConnectAccount;
  final Future<void> Function()? onClearQueue;
  final Future<void> Function(int mutationId)? onRetryFailedMutation;
  final Future<void> Function(int mutationId)? onDismissFailedMutation;

  static Future<void> show(
    BuildContext context, {
    required Future<void> Function() onSyncNow,
    Future<void> Function()? onConnectAccount,
    Future<void> Function()? onClearQueue,
    Future<void> Function(int mutationId)? onRetryFailedMutation,
    Future<void> Function(int mutationId)? onDismissFailedMutation,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SyncStatusSheet(
        onSyncNow: onSyncNow,
        onConnectAccount: onConnectAccount,
        onClearQueue: onClearQueue,
        onRetryFailedMutation: onRetryFailedMutation,
        onDismissFailedMutation: onDismissFailedMutation,
      ),
    );
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return 'Belum pernah';
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '$hh:$mm:$ss';
  }

  Future<bool> _confirmClearQueue(
    BuildContext context, {
    required int pendingCount,
  }) async {
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus antrean offline?'),
        content: Text(
          '$pendingCount perubahan offline yang belum tersinkron akan dihapus permanen dari perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: palette.danger,
              foregroundColor: palette.surface,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncStatusController?>();
    final palette = context.palette;
    final theme = Theme.of(context);
    if (sync == null) return const SizedBox.shrink();

    final status = sync.status;
    final (String title, Color accent, IconData icon) = switch (status) {
      AppSyncStatus.syncing => (
          'Sedang menyinkronkan...',
          palette.accent,
          LucideIcons.refreshCw,
        ),
      AppSyncStatus.synced => (
          'Tersinkronisasi realtime',
          palette.success,
          LucideIcons.cloudCheck,
        ),
      AppSyncStatus.pending => (
          '${sync.pendingCount} perubahan menunggu',
          palette.warning,
          LucideIcons.cloudUpload,
        ),
      AppSyncStatus.error => (
          'Sinkronisasi bermasalah',
          palette.danger,
          LucideIcons.cloudAlert,
        ),
      AppSyncStatus.offline => (
          'Koneksi realtime terputus',
          palette.textMuted,
          LucideIcons.cloudOff,
        ),
      AppSyncStatus.localOnly => (
          'Mode lokal',
          palette.textMuted,
          LucideIcons.smartphone,
        ),
    };

    final (MisaPose misaPose, MisaExpression misaExpression) = switch (status) {
      AppSyncStatus.syncing => (MisaPose.flying, MisaExpression.happy),
      AppSyncStatus.synced => (MisaPose.standing, MisaExpression.cool),
      AppSyncStatus.pending => (MisaPose.sitting, MisaExpression.thinking),
      AppSyncStatus.error => (MisaPose.standing, MisaExpression.surprised),
      AppSyncStatus.offline => (MisaPose.sitting, MisaExpression.sad),
      AppSyncStatus.localOnly => (MisaPose.standing, MisaExpression.winking),
    };

    final breakdown = sync.pendingByDomain.entries.toList(growable: false);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (context.shape.showsMisa)
                  MisaMascot(
                    size: 68,
                    pose: misaPose,
                    expression: misaExpression,
                    animation: MisaAnimation.auto,
                  )
                else
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 22,
                      color: accent,
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status Sinkronisasi',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        title,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline),
              ),
              child: Column(
                children: [
                  _DetailRow(
                    label: 'WebSocket',
                    value: sync.isRealtimeConnected ? 'Terhubung' : 'Terputus',
                    valueColor: sync.isRealtimeConnected
                        ? palette.success
                        : palette.textMuted,
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    label: 'Sync terakhir',
                    value: _formatTime(sync.lastSyncedAt),
                  ),
                  const SizedBox(height: 8),
                  _DetailRow(
                    label: 'Antrean offline',
                    value: '${sync.pendingCount} item',
                    valueColor: sync.pendingCount > 0
                        ? palette.warning
                        : palette.textPrimary,
                  ),
                  if (sync.deadLetterCount > 0) ...[
                    const SizedBox(height: 8),
                    _DetailRow(
                      label: 'Gagal permanen',
                      value: '${sync.deadLetterCount} item',
                      valueColor: palette.danger,
                    ),
                  ],
                  if (breakdown.isNotEmpty) ...[
                    Divider(height: 18, color: palette.hairline),
                    for (final entry in breakdown)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: _DetailRow(
                          label: entry.key,
                          value: '${entry.value}',
                          compact: true,
                        ),
                      ),
                  ],
                ],
              ),
            ),
            if (sync.pendingItems.isNotEmpty) ...[
              const SizedBox(height: 12),
              _PendingQueueDetails(
                items: sync.pendingItems,
                onRetryFailedMutation: onRetryFailedMutation,
                onDismissFailedMutation: onDismissFailedMutation,
              ),
            ],
            if (sync.lastError != null && sync.lastError!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.dangerSurface,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  sync.lastError!,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.danger,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (status == AppSyncStatus.localOnly && onConnectAccount != null)
              FilledButton.icon(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await onConnectAccount!();
                },
                icon: const Icon(LucideIcons.cloudUpload, size: 16),
                label: const Text('Masuk & Sinkronkan'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
              )
            else
            Row(
              children: [
                if (sync.pendingCount > 0 && onClearQueue != null) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: status == AppSyncStatus.syncing
                          ? null
                          : () async {
                              final confirmed = await _confirmClearQueue(
                                context,
                                pendingCount: sync.pendingCount,
                              );
                              if (!confirmed) return;
                              await onClearQueue!();
                              if (context.mounted) Navigator.of(context).pop();
                            },
                      icon: const Icon(LucideIcons.trash2, size: 16),
                      label: const Text('Hapus antrean'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.danger,
                        side: BorderSide(color: palette.hairline),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: FilledButton.icon(
                    onPressed: status == AppSyncStatus.syncing
                        ? null
                        : () async {
                            Navigator.of(context).pop();
                            await onSyncNow();
                          },
                    icon: const Icon(LucideIcons.refreshCw, size: 16),
                    label: const Text('Sync sekarang'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.compact = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final style =
        compact ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: style?.copyWith(color: palette.textSecondary),
        ),
        Text(
          value,
          style: style?.copyWith(
            color: valueColor ?? palette.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PendingQueueDetails extends StatelessWidget {
  const _PendingQueueDetails({
    required this.items,
    this.onRetryFailedMutation,
    this.onDismissFailedMutation,
  });

  final List<PendingMutation> items;
  final Future<void> Function(int mutationId)? onRetryFailedMutation;
  final Future<void> Function(int mutationId)? onDismissFailedMutation;

  static bool _isValidationError(String error) {
    final lower = error.toLowerCase();
    return lower.contains('400') ||
        lower.contains('401') ||
        lower.contains('403') ||
        lower.contains('404') ||
        lower.contains('409') ||
        lower.contains('422') ||
        lower.contains('validation') ||
        lower.contains('invalid') ||
        lower.contains('conflict');
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final visible = items.take(5).toList(growable: false);
    final overflow = items.length - visible.length;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Detail antrean',
            style: theme.textTheme.labelMedium?.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) Divider(height: 14, color: palette.hairline),
            _PendingItemTile(
              item: visible[i],
              onRetry: onRetryFailedMutation,
              onDismiss: onDismissFailedMutation,
            ),
          ],
          if (overflow > 0) ...[
            const SizedBox(height: 6),
            Text(
              '...dan $overflow item lainnya',
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PendingItemTile extends StatelessWidget {
  const _PendingItemTile({
    required this.item,
    this.onRetry,
    this.onDismiss,
  });

  final PendingMutation item;
  final Future<void> Function(int mutationId)? onRetry;
  final Future<void> Function(int mutationId)? onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final domain = SyncStatusController.domainLabelForBucket(item.taskListId);
    final err = item.lastError;
    final hasError = err != null && err.isNotEmpty;
    final isDeadLetter = item.isFailed;
    final isValidation =
        isDeadLetter || (hasError && _PendingQueueDetails._isValidationError(err));
    final badgeColor = isValidation ? palette.danger : palette.warning;
    final badgeLabel = isDeadLetter
        ? 'Gagal permanen'
        : isValidation
            ? 'Validasi (4xx)'
            : 'Jaringan';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '$domain · ${item.operation}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (item.retryCount > 0) ...[
              const SizedBox(width: 6),
              Text(
                '${item.retryCount}x gagal',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: badgeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (hasError) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badgeLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badgeColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: 3),
          Text(
            err,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: palette.textSecondary,
            ),
          ),
        ],
        if (isDeadLetter && (onRetry != null || onDismiss != null)) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onDismiss != null)
                TextButton.icon(
                  onPressed: () => onDismiss!(item.id),
                  icon: const Icon(LucideIcons.x, size: 14),
                  label: const Text('Abaikan'),
                  style: TextButton.styleFrom(
                    foregroundColor: palette.textMuted,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              if (onRetry != null)
                TextButton.icon(
                  onPressed: () => onRetry!(item.id),
                  icon: const Icon(LucideIcons.rotateCw, size: 14),
                  label: const Text('Coba lagi'),
                  style: TextButton.styleFrom(
                    foregroundColor: palette.accent,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
