import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/focus_session_model.dart';
import '../../providers/focus_controller.dart';
import '../../theme/app_theme.dart';
import '../dino_character_art.dart';

/// Compact break countdown chip displayed in the mini-game app bar.
class BreakTimerBadge extends StatelessWidget {
  const BreakTimerBadge({super.key});

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final isBreak = focus.mode != FocusTimerMode.focus;
        if (!isBreak) return const SizedBox.shrink();
        final isLow = focus.remainingSeconds <= 15 && focus.isRunning;
        final color = isLow ? const Color(0xFFEF4444) : const Color(0xFF10B981);

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: color.withValues(alpha: 0.35)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.timer, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                _formatClock(focus.remainingSeconds),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: isLow ? color : palette.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Reusable pill displaying score or best score.
class GameStatPill extends StatelessWidget {
  const GameStatPill({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.accentColor,
  });

  final String label;
  final String value;
  final IconData? icon;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final tint = accentColor ?? palette.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: tint),
            const SizedBox(width: 5),
          ],
          Text(
            '$label ',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: palette.textMuted,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Gentle overlay shown when the Pomodoro break ends while playing.
class BreakFinishedOverlay extends StatelessWidget {
  const BreakFinishedOverlay({
    super.key,
    required this.onBackToFocus,
    required this.onKeepPlaying,
  });

  final VoidCallback onBackToFocus;
  final VoidCallback onKeepPlaying;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Positioned.fill(
      child: Container(
        color: Colors.black.withValues(alpha: 0.48),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          padding: const EdgeInsets.all(22),
          decoration: shape.cardDecoration(palette),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DinoCharacterArt(
                size: 72,
                expression: DinoExpression.focused,
                showFlair: true,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.breakGameBreakOverTitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.breakGameBreakOverSubtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: palette.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onBackToFocus,
                  style: FilledButton.styleFrom(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(LucideIcons.play),
                  label: Text(
                    l10n.breakGameBackToFocus,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: onKeepPlaying,
                child: Text(
                  l10n.breakGameKeepPlaying,
                  style: TextStyle(color: palette.textMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
