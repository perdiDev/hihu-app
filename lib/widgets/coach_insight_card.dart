import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import '../l10n/app_localizations.dart';
import '../models/coach_insight_model.dart';
import '../models/habit_model.dart';
import '../services/adaptive_coach_service.dart';
import '../theme/app_theme.dart';
import 'misa_mascot.dart';

/// Card displaying on-device adaptive coaching insights for the Focus Timer.
class FocusCoachCard extends StatelessWidget {
  const FocusCoachCard({
    super.key,
    required this.report,
    required this.onApplyDuration,
  });

  final FocusCoachReport report;
  final ValueChanged<int> onApplyDuration;

  String _slotLabel(AppLocalizations l10n, CoachTimeSlot slot) => switch (slot) {
        CoachTimeSlot.morning => l10n.coachSlotMorning,
        CoachTimeSlot.afternoon => l10n.coachSlotAfternoon,
        CoachTimeSlot.evening => l10n.coachSlotEvening,
        CoachTimeSlot.night => l10n.coachSlotNight,
      };

  String _slotShortLabel(AppLocalizations l10n, CoachTimeSlot slot) =>
      switch (slot) {
        CoachTimeSlot.morning => l10n.coachSlotShortMorning,
        CoachTimeSlot.afternoon => l10n.coachSlotShortAfternoon,
        CoachTimeSlot.evening => l10n.coachSlotShortEvening,
        CoachTimeSlot.night => l10n.coachSlotShortNight,
      };

  String _trendText(AppLocalizations l10n) {
    final pct = report.weekOverWeekPercent;
    if (pct == null) {
      return l10n.coachFocusTrendFirstWeek(report.last7DaysMinutes);
    }
    return switch (report.trendDirection) {
      CoachTrendDirection.up => l10n.coachFocusTrendUp(pct.abs()),
      CoachTrendDirection.down => l10n.coachFocusTrendDown(pct.abs()),
      CoachTrendDirection.steady => l10n.coachFocusTrendSteady,
    };
  }

  String _adviceText(AppLocalizations l10n) =>
      switch (report.durationAdviceKind) {
        FocusDurationAdviceKind.rampUpShorter =>
          l10n.coachFocusAdviceShorter(report.suggestedFocusMinutes),
        FocusDurationAdviceKind.extendLonger =>
          l10n.coachFocusAdviceLonger(report.suggestedFocusMinutes),
        FocusDurationAdviceKind.keepSteady =>
          l10n.coachFocusAdviceKeep(report.currentFocusMinutes),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final trendColor = switch (report.trendDirection) {
      CoachTrendDirection.up => palette.success,
      CoachTrendDirection.down => palette.warning,
      CoachTrendDirection.steady => palette.textSecondary,
    };
    final trendIcon = switch (report.trendDirection) {
      CoachTrendDirection.up => LucideIcons.trendingUp,
      CoachTrendDirection.down => LucideIcons.trendingDown,
      CoachTrendDirection.steady => LucideIcons.minus,
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (shape.showsMisa)
                MisaMascot(
                  size: 52,
                  pose: MisaPose.peeking,
                  expression: !report.hasEnoughData
                      ? MisaExpression.thinking
                      : report.trendDirection == CoachTrendDirection.up
                          ? MisaExpression.proud
                          : MisaExpression.winking,
                  animation: MisaAnimation.idle,
                )
              else
                Icon(
                  LucideIcons.sparkles,
                  size: 18,
                  color: palette.accent,
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.coachFocusTitle,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: palette.hairline),
                ),
                child: Text(
                  l10n.coachOfflineBadge,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!report.hasEnoughData)
            Text(
              l10n.coachFocusEmptyHint(AdaptiveCoachService.minFocusSessions),
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                color: palette.textSecondary,
              ),
            )
          else ...[
            if (report.peakSlot != null) ...[
              Row(
                children: [
                  Icon(
                    LucideIcons.clock,
                    size: 15,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      l10n.coachFocusPeakLabel(
                        _slotLabel(l10n, report.peakSlot!.slot),
                      ),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.only(left: 21),
                child: Text(
                  l10n.coachFocusPeakSummary(
                    report.peakSlot!.totalMinutes,
                    report.peakSlot!.sessionCount,
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: palette.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _SlotDistributionBar(
                slots: report.slotBreakdown,
                peakSlot: report.peakSlot!.slot,
                labelFor: (slot) => _slotShortLabel(l10n, slot),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Icon(trendIcon, size: 15, color: trendColor),
                const SizedBox(width: 6),
                Text(
                  _trendText(l10n),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: trendColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: palette.hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _adviceText(l10n),
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  if (report.hasDurationSuggestion) ...[
                    const SizedBox(width: 10),
                    FilledButton.tonal(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () =>
                          onApplyDuration(report.suggestedFocusMinutes),
                      child: Text(
                        l10n.coachFocusApplyMinutes(
                          report.suggestedFocusMinutes,
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SlotDistributionBar extends StatelessWidget {
  const _SlotDistributionBar({
    required this.slots,
    required this.peakSlot,
    required this.labelFor,
  });

  final List<FocusSlotStats> slots;
  final CoachTimeSlot peakSlot;
  final String Function(CoachTimeSlot slot) labelFor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final maxMinutes = slots.fold<int>(
      1,
      (m, s) => s.totalMinutes > m ? s.totalMinutes : m,
    );

    return Row(
      children: [
        for (var i = 0; i < slots.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: palette.surfaceSubtle,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: slots[i].totalMinutes <= 0
                            ? 0.0
                            : (slots[i].totalMinutes / maxMinutes)
                                .clamp(0.08, 1.0),
                        child: Container(
                          color: slots[i].slot == peakSlot
                              ? palette.accent
                              : palette.accent.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  labelFor(slots[i].slot),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: slots[i].slot == peakSlot
                        ? FontWeight.w700
                        : FontWeight.w500,
                    color: slots[i].slot == peakSlot
                        ? palette.textPrimary
                        : palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Compact actionable banner shown on the Habits screen when the coach finds
/// an at-risk streak, weekly target risk, consistency dip, or time-slot shift.
class HabitCoachBanner extends StatelessWidget {
  const HabitCoachBanner({
    super.key,
    required this.insight,
    required this.onCheckIn,
    required this.onStartFocus,
    required this.onMoveSlot,
    this.onDismiss,
  });

  final HabitCoachInsight insight;
  final VoidCallback onCheckIn;
  final VoidCallback onStartFocus;
  final ValueChanged<HabitTimeOfDay> onMoveSlot;
  final VoidCallback? onDismiss;

  String _timeSlotName(AppLocalizations l10n, HabitTimeOfDay slot) =>
      switch (slot) {
        HabitTimeOfDay.morning => l10n.habitTimeOfDayMorning,
        HabitTimeOfDay.afternoon => l10n.habitTimeOfDayAfternoon,
        HabitTimeOfDay.evening => l10n.habitTimeOfDayEvening,
        HabitTimeOfDay.night => l10n.habitTimeOfDayNight,
        HabitTimeOfDay.anytime => l10n.habitTimeOfDayAnytime,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final accentColor = switch (insight.kind) {
      HabitInsightKind.streakAtRisk => palette.warning,
      HabitInsightKind.weeklyTargetAtRisk => palette.warning,
      HabitInsightKind.consistencyDrop => palette.accent,
      HabitInsightKind.slotShiftSuggestion => palette.accent,
    };
    final icon = switch (insight.kind) {
      HabitInsightKind.streakAtRisk => LucideIcons.flame,
      HabitInsightKind.weeklyTargetAtRisk => LucideIcons.calendarClock,
      HabitInsightKind.consistencyDrop => LucideIcons.trendingDown,
      HabitInsightKind.slotShiftSuggestion => LucideIcons.clock,
    };

    final String title;
    final String body;
    switch (insight.kind) {
      case HabitInsightKind.streakAtRisk:
        title = l10n.coachHabitStreakAtRiskTitle(insight.currentStreak);
        body = l10n.coachHabitStreakAtRiskBody(insight.habit.title);
      case HabitInsightKind.weeklyTargetAtRisk:
        title = l10n.coachHabitWeeklyRiskTitle;
        body = l10n.coachHabitWeeklyRiskBody(
          insight.habit.title,
          insight.weeklyCompleted,
          insight.weeklyTarget,
          insight.daysLeftInWeek,
        );
      case HabitInsightKind.consistencyDrop:
        title = l10n.coachHabitDropTitle;
        body = l10n.coachHabitDropBody(
          insight.habit.title,
          insight.previousRatePercent,
          insight.recentRatePercent,
        );
      case HabitInsightKind.slotShiftSuggestion:
        final slotLabel = _timeSlotName(
          l10n,
          insight.suggestedSlot ?? HabitTimeOfDay.anytime,
        );
        title = l10n.coachHabitSlotShiftTitle;
        body = l10n.coachHabitSlotShiftBody(
          insight.habit.title,
          slotLabel,
          insight.sampleCount,
        );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(shape.cardRadius),
        border: Border.all(color: accentColor.withValues(alpha: 0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: accentColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        if (onDismiss != null)
                          InkWell(
                            borderRadius: BorderRadius.circular(999),
                            onTap: onDismiss,
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Icon(
                                LucideIcons.x,
                                size: 15,
                                color: palette.textMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      body,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (insight.kind == HabitInsightKind.slotShiftSuggestion &&
                  insight.suggestedSlot != null)
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => onMoveSlot(insight.suggestedSlot!),
                  child: Text(
                    l10n.coachHabitActionMoveSlot(
                      _timeSlotName(l10n, insight.suggestedSlot!),
                    ),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else ...[
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: onCheckIn,
                  child: Text(
                    l10n.coachHabitActionCheckIn,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (insight.habit.hasFocusTimer)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: onStartFocus,
                    icon: const Icon(LucideIcons.timer, size: 14),
                    label: Text(
                      l10n.coachHabitActionStartFocus,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
