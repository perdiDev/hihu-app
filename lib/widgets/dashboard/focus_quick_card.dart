import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/focus_session_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/focus_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';

/// Compact quick-action card on Beranda to start a Focus session or monitor
/// the currently running/paused Pomodoro timer with a live progress bar.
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

    final state = context.select<
        FocusController,
        ({
          bool isRunning,
          FocusTimerMode mode,
          String? activeTaskTitle,
          int focusDurationMinutes,
          bool isInProgress,
        })>(
      (focus) => (
        isRunning: focus.isRunning,
        mode: focus.mode,
        activeTaskTitle: focus.activeTaskTitle,
        focusDurationMinutes: focus.durationFor(FocusTimerMode.focus),
        isInProgress: focus.isRunning ||
            focus.remainingSeconds != focus.durationFor(focus.mode) * 60,
      ),
    );

    final isRunning = state.isRunning;
    final isInProgress = state.isInProgress;
    final iconRadius = shape.chipRadius.clamp(10.0, 14.0);

    return Container(
      decoration: shape.cardDecoration(palette),
      child: Material(
        color: Colors.transparent,
        shape: shape.outlinedBorder(shape.cardRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => MainShell.switchToTab(context, AppNavTab.focus),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: isRunning
                            ? palette.accent
                            : palette.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(iconRadius),
                      ),
                      child: Icon(
                        isRunning
                            ? LucideIcons.timer
                            : LucideIcons.circlePlay,
                        size: 22,
                        color: isRunning ? palette.onAccent : palette.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (isInProgress)
                            Selector<FocusController, int>(
                              selector: (_, f) => f.remainingSeconds,
                              builder: (_, remainingSeconds, __) => Text(
                                '${_modeLabel(l10n, state.mode)} · ${_formatClock(remainingSeconds)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: palette.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            )
                          else
                            Text(
                              l10n.dashboardFocusTitle,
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
                                ? (state.activeTaskTitle ??
                                    (isRunning
                                        ? l10n.dashboardFocusRunning
                                        : l10n.dashboardFocusPaused))
                                : l10n.dashboardFocusSubtitle(
                                    state.focusDurationMinutes,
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
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.read<FocusController>().startOrPause();
                        },
                        icon: Icon(
                          isRunning
                              ? LucideIcons.pause
                              : LucideIcons.play,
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
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.read<FocusController>().startOrPause();
                          MainShell.switchToTab(context, AppNavTab.focus);
                        },
                        icon: const Icon(LucideIcons.play, size: 18),
                        label: Text(l10n.dashboardStartFocus),
                      ),
                  ],
                ),
              ),
              if (isInProgress)
                Selector<FocusController, double>(
                  selector: (_, f) => f.progress,
                  builder: (_, progress, __) => LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: palette.surfaceSubtle,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
