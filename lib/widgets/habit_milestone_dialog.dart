import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_model.dart';
import '../theme/app_theme.dart';
import 'misa_mascot.dart';

/// Celebratory modal dialog displayed when a user reaches a habit streak
/// milestone (7, 14, 21, 30, 60, 100, 365 days/weeks).
class HabitMilestoneDialog extends StatelessWidget {
  const HabitMilestoneDialog({
    super.key,
    required this.habit,
    required this.streak,
  });

  final HabitModel habit;
  final int streak;

  static Future<void> show(
    BuildContext context, {
    required HabitModel habit,
    required int streak,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => HabitMilestoneDialog(habit: habit, streak: streak),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final color = habit.color;
    final isWeekly = habit.frequency == HabitFrequency.weeklyTarget;
    final streakLabel = isWeekly
        ? l10n.habitsStreakWeeks(streak)
        : l10n.habitsStreakDays(streak);

    return Dialog(
      shape: shape.outlinedBorder(shape.cardRadius.clamp(12, 24)),
      backgroundColor: palette.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (context.shape.showsMisa)
              MisaMascot(
                size: 148,
                pose: MisaPose.cheering,
                expression: streak >= 30
                    ? MisaExpression.amazed
                    : MisaExpression.celebrating,
                animation: MisaAnimation.jump,
              )
            else
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.trophy,
                  size: 32,
                  color: color,
                ),
              ),
            const SizedBox(height: 12),
            Text(
              l10n.habitMilestoneTitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                streakLabel,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.habitMilestoneBody(habit.title, streakLabel),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.habitMilestoneButton),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
