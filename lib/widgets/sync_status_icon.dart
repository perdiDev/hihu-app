import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../providers/sync_status_controller.dart';
import '../theme/app_theme.dart';

/// Subtle icon-only indicator representing native Hihuu cloud sync state:
/// - synced: `cloudCheck`
/// - syncing: spinning `refreshCw`
/// - pending offline mutations: `cloudUpload` (with small count badge)
/// - offline / reconnecting: `cloudOff`
/// - error: `cloudAlert`
/// - localOnly: `smartphone` (hidden by default unless [showWhenLocalOnly] is true)
class SyncStatusIcon extends StatefulWidget {
  const SyncStatusIcon({
    super.key,
    this.onTap,
    this.onLongPress,
    this.showWhenLocalOnly = false,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showWhenLocalOnly;

  @override
  State<SyncStatusIcon> createState() => _SyncStatusIconState();
}

class _SyncStatusIconState extends State<SyncStatusIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spinController;

  @override
  void initState() {
    super.initState();
    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
  }

  @override
  void dispose() {
    _spinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncStatusController?>();
    if (sync == null) return const SizedBox.shrink();

    final status = sync.status;
    if (status == AppSyncStatus.localOnly && !widget.showWhenLocalOnly) {
      if (_spinController.isAnimating) _spinController.stop();
      return const SizedBox.shrink();
    }

    if (status == AppSyncStatus.syncing) {
      if (!_spinController.isAnimating) _spinController.repeat();
    } else if (_spinController.isAnimating) {
      _spinController.stop();
      _spinController.reset();
    }

    final palette = context.palette;
    final (IconData icon, Color color, String tooltip) = switch (status) {
      AppSyncStatus.syncing => (
          LucideIcons.refreshCw,
          palette.accent,
          'Menyinkronkan data...',
        ),
      AppSyncStatus.synced => (
          LucideIcons.cloudCheck,
          palette.success,
          'Tersinkronisasi secara realtime',
        ),
      AppSyncStatus.pending => (
          LucideIcons.cloudUpload,
          palette.warning,
          '${sync.pendingCount} perubahan menunggu sinkronisasi',
        ),
      AppSyncStatus.error => (
          LucideIcons.cloudAlert,
          palette.danger,
          sync.lastError ?? 'Sinkronisasi gagal',
        ),
      AppSyncStatus.offline => (
          LucideIcons.cloudOff,
          palette.textMuted,
          'Offline — mengetuk untuk coba sinkron',
        ),
      AppSyncStatus.localOnly => (
          LucideIcons.smartphone,
          palette.textMuted,
          'Mode lokal (tanpa cloud sync)',
        ),
    };

    Widget iconWidget = Icon(icon, size: 17, color: color);
    if (status == AppSyncStatus.syncing) {
      iconWidget = RotationTransition(
        turns: _spinController,
        child: iconWidget,
      );
    }

    if (status == AppSyncStatus.pending && sync.pendingCount > 0) {
      iconWidget = Stack(
        clipBehavior: Clip.none,
        children: [
          iconWidget,
          Positioned(
            right: -4,
            top: -4,
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: palette.warning,
                shape: BoxShape.circle,
                border: Border.all(color: palette.surface, width: 1.2),
              ),
            ),
          ),
        ],
      );
    }

    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surface,
        shape: CircleBorder(
          side: BorderSide(color: palette.hairline, width: 1),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: status == AppSyncStatus.syncing ? null : widget.onTap,
          onLongPress: widget.onLongPress,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Center(child: iconWidget),
          ),
        ),
      ),
    );
  }
}
