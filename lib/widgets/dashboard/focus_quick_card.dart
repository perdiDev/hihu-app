import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/focus_session_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/focus_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';

/// Compact quick-action card on Beranda to start a Focus session or monitor
/// the currently running/paused Pomodoro timer.
class FocusQuickCard extends StatelessWidget {
  const FocusQuickCard({super.key});

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _modeLabel(AppLocalizations l10n, FocusTimerMode mode) =>
      switch (mode) {
        FocusTimerMode.focus => l10n.focusModeFocus,
        FocusTimerMode.shortBreak => l10n.focusModeShortBreak,
        FocusTimerMode.longBreak => l10n.focusModeLongBreak,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final focus = context.watch<FocusController>();

    final isRunning = focus.isRunning;
    final defaultSeconds = focus.durationFor(focus.mode) * 60;
    final isInProgress = isRunning || focus.remainingSeconds != defaultSeconds;

    return Container(
      decoration: shape.cardDecoration(palette),
      child: Material(
        color: Colors.transparent,
        shape: shape.outlinedBorder(shape.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => MainShell.switchToTab(context, AppNavTab.focus),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(shape.chipRadius),
                  ),
                  child: Icon(
                    isRunning ? Icons.timer_rounded : Icons.play_circle_outline_rounded,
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
                        isInProgress
                            ? '${_modeLabel(l10n, focus.mode)} · ${_formatClock(focus.remainingSeconds)}'
                            : l10n.dashboardFocusTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isInProgress
                            ? (focus.activeTaskTitle ??
                                (isRunning
                                    ? l10n.dashboardFocusRunning
                                    : l10n.dashboardFocusPaused))
                            : l10n.dashboardFocusSubtitle(
                                focus.durationFor(FocusTimerMode.focus),
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (isInProgress)
                  FilledButton.tonalIcon(
                    onPressed: () {
                      focus.startOrPause();
                    },
                    icon: Icon(
                      isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 18,
                    ),
                    label: Text(
                      isRunning
                          ? l10n.dashboardFocusPause
                          : l10n.dashboardFocusResume,
                    ),
                  )
                else
                  FilledButton.icon(
                    onPressed: () {
                      focus.startOrPause();
                      MainShell.switchToTab(context, AppNavTab.focus);
                    },
                    icon: const Icon(Icons.play_arrow_rounded, size: 18),
                    label: Text(l10n.dashboardStartFocus),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
