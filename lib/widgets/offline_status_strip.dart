import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/sync_status_controller.dart';
import '../theme/app_theme.dart';

/// Subtle global strip shown at the top of [MainShell] **only** when the
/// device has no network connectivity and cloud sync is enabled.
///
/// Renders zero height when online or in local-only mode so it never clutters
/// normal app chrome.
class OfflineStatusStrip extends StatelessWidget {
  const OfflineStatusStrip({
    super.key,
    this.onTap,
  });

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final sync = context.watch<SyncStatusController?>();
    final visible = sync != null && sync.isCloudEnabled && sync.isDeviceOffline;
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    final pendingCount = sync?.pendingCount ?? 0;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: visible
          ? ColoredBox(
              color: palette.canvas,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Material(
                    color: palette.warning.withValues(
                      alpha: palette.isDark ? 0.16 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: onTap,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              LucideIcons.wifiOff,
                              size: 13,
                              color: palette.warning,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                pendingCount > 0
                                    ? l10n.offlineBannerPending(pendingCount)
                                    : l10n.offlineBannerLocal,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ),
                            if (onTap != null) ...[
                              const SizedBox(width: 4),
                              Icon(
                                LucideIcons.chevronRight,
                                size: 13,
                                color: palette.textMuted,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
