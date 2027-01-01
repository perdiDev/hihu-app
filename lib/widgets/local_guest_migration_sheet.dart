import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../providers/tasks_controller.dart';
import '../services/local_guest_migration_service.dart';
import '../theme/app_theme.dart';
import 'app_feedback.dart';

/// Bottom sheet prompting a Local Mode user to merge or discard their
/// existing `local_guest` SQLite data when connecting a Google account.
class LocalGuestMigrationSheet extends StatelessWidget {
  const LocalGuestMigrationSheet({
    super.key,
    required this.summary,
  });

  final LocalGuestDataSummary summary;

  static Future<LocalGuestDataResolution> show(
    BuildContext context, {
    required LocalGuestDataSummary summary,
  }) async {
    final result = await showModalBottomSheet<LocalGuestDataResolution>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: context.palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => LocalGuestMigrationSheet(summary: summary),
    );
    return result ?? LocalGuestDataResolution.cancel;
  }

  /// Shared button flow for Settings → Hubungkan and SyncStatusSheet → Masuk & Sinkronkan.
  static Future<bool> runConnectFlow(
    BuildContext context,
    TasksController tasks,
  ) async {
    final signedIn = await tasks.signIn(
      onResolveLocalGuestData: (summary) {
        if (!context.mounted) {
          return Future.value(LocalGuestDataResolution.cancel);
        }
        return show(context, summary: summary);
      },
    );

    if (!context.mounted) return signedIn;

    final mergedCount = tasks.lastMergedGuestItemCount;
    if (signedIn && mergedCount > 0) {
      AppFeedback.showSuccess(
        context,
        '$mergedCount item lokal dipindahkan & sedang disinkronkan.',
      );
    }
    return signedIn;
  }

  Future<void> _confirmDiscard(BuildContext context) async {
    final palette = context.palette;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus data lokal?'),
        content: Text(
          'Data mode lokal (${summary.formatBreakdown()}) akan dihapus dari perangkat ini dan tidak dikirim ke akun.',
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
            child: const Text('Hapus & lanjutkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.of(context).pop(LocalGuestDataResolution.discard);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final breakdown = summary.formatBreakdown();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    LucideIcons.cloudUpload,
                    size: 22,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Simpan data lokal ke akun?',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Belum tersimpan di cloud',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    breakdown.isEmpty
                        ? 'Ditemukan data lokal di perangkat ini.'
                        : breakdown,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pilih Gabungkan untuk memindahkan semua data ini ke akun kamu dan otomatis menyinkronkannya ke backend (aman walau sedang offline).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textSecondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () =>
                  Navigator.of(context).pop(LocalGuestDataResolution.merge),
              icon: const Icon(LucideIcons.cloudUpload, size: 17),
              label: const Text('Gabungkan & Sinkronkan'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _confirmDiscard(context),
              style: TextButton.styleFrom(
                foregroundColor: palette.textSecondary,
                minimumSize: const Size.fromHeight(42),
              ),
              child: const Text('Pakai Data Akun Saja'),
            ),
          ],
        ),
      ),
    );
  }
}
