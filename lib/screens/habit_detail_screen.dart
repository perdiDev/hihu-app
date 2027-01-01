import '../utils/date_format_cache.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/habit_log_model.dart';
import '../models/habit_model.dart';
import '../providers/habits_controller.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../widgets/misa_mascot.dart';
import '../widgets/app_feedback.dart';
import '../widgets/habit_editor_sheet.dart';
import '../widgets/horizontal_scroll_edge_fade.dart';
import 'focus_screen.dart';

class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({
    super.key,
    required this.habitId,
    this.initialDate,
  });

  final String habitId;
  final DateTime? initialDate;

  static Future<void> open(
    BuildContext context, {
    required String habitId,
    DateTime? initialDate,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => HabitDetailScreen(
          habitId: habitId,
          initialDate: initialDate,
        ),
      ),
    );
  }

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late DateTime _displayedMonth;
  late final ScrollController _heatmapScrollController;

  @override
  void initState() {
    super.initState();
    final ref = widget.initialDate ?? DateTime.now();
    _displayedMonth = DateTime(ref.year, ref.month, 1);
    _heatmapScrollController = ScrollController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_heatmapScrollController.hasClients) return;
      _heatmapScrollController.jumpTo(
        _heatmapScrollController.position.maxScrollExtent,
      );
    });
  }

  @override
  void dispose() {
    _heatmapScrollController.dispose();
    super.dispose();
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _timeOfDayLabel(AppLocalizations l10n, HabitTimeOfDay slot) {
    switch (slot) {
      case HabitTimeOfDay.morning:
        return l10n.habitTimeOfDayMorning;
      case HabitTimeOfDay.afternoon:
        return l10n.habitTimeOfDayAfternoon;
      case HabitTimeOfDay.evening:
        return l10n.habitTimeOfDayEvening;
      case HabitTimeOfDay.night:
        return l10n.habitTimeOfDayNight;
      case HabitTimeOfDay.anytime:
        return l10n.habitTimeOfDayAnytime;
    }
  }

  static String _frequencyLabel(AppLocalizations l10n, HabitModel habit) {
    switch (habit.frequency) {
      case HabitFrequency.daily:
        return l10n.habitDetailFrequencyDailyShort;
      case HabitFrequency.weeklyTarget:
        return l10n.habitDetailFrequencyWeeklyShort(habit.safeWeeklyTarget);
      case HabitFrequency.specificDays:
        return l10n.habitDetailFrequencySpecificShort(habit.targetDays.length);
    }
  }

  static String _streakText(
    AppLocalizations l10n,
    HabitModel habit,
    int value,
  ) {
    return habit.frequency == HabitFrequency.weeklyTarget
        ? l10n.habitsStreakWeeks(value)
        : l10n.habitsStreakDays(value);
  }

  Future<void> _openEditor(
    HabitsController controller,
    HabitModel habit,
  ) async {
    final l10n = AppLocalizations.of(context);
    final result = await HabitEditorSheet.show(
      context,
      existingHabit: habit,
    );
    if (result == null || !mounted) return;

    if (result.deleteRequested) {
      final confirmed = await AppFeedback.confirm(
        context,
        title: l10n.habitMoveToTrashConfirmTitle,
        message: l10n.habitMoveToTrashConfirmMessage(habit.title),
        confirmLabel: l10n.commonDelete,
        isDestructive: true,
      );
      if (confirmed && mounted) {
        final messenger = ScaffoldMessenger.of(context);
        await controller.moveToTrash(habit.id);
        if (mounted) Navigator.of(context).pop();
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.trashMovedToTrashFeedback(habit.title)),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: l10n.commonUndo,
              onPressed: () => controller.restoreFromTrash(habit.id),
            ),
          ),
        );
      }
      return;
    }

    if (result.archiveToggled) {
      await controller.toggleArchive(habit.id);
      return;
    }

    await controller.updateHabit(
      habit.copyWith(
        title: result.title,
        description: result.description,
        iconKey: result.iconKey,
        colorHex: result.colorHex,
        habitType: result.habitType,
        frequency: result.frequency,
        targetDays: result.targetDays,
        targetCount: result.targetCount,
        unit: result.unit,
        stepSize: result.stepSize,
        category: result.category,
        focusDurationMinutes: result.focusDurationMinutes,
        weeklyTarget: result.weeklyTarget,
        reminderTime: result.reminderTime,
        clearReminderTime: result.reminderTime == null,
        timeOfDay: result.timeOfDay,
        startDate: result.startDate,
        endMode: result.endMode,
        endDate: result.endDate,
        clearEndDate: result.endDate == null,
        endRepetitions: result.endRepetitions,
        clearEndRepetitions: result.endRepetitions == null,
      ),
    );
  }

  Future<void> _openDayLogSheet(
    HabitsController controller,
    HabitModel habit,
    DateTime day,
  ) async {
    final today = _dateOnly(DateTime.now());
    final isFuture = _dateOnly(day).isAfter(today);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _DayLogEditorSheet(
        controller: controller,
        habit: habit,
        date: _dateOnly(day),
        isFuture: isFuture,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final controller = context.watch<HabitsController>();

    final habit = controller.allHabits
        .where((h) => h.id == widget.habitId)
        .firstOrNull;
    if (habit == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.habitsTitle)),
        body: const SizedBox.shrink(),
      );
    }

    final today = _dateOnly(DateTime.now());
    final habitColor = habit.color;
    final currentStreak =
        controller.currentStreak(habit.id, referenceDate: today);
    final bestStreak = controller.bestStreak(habit.id);
    final rate7 = controller.completionRate(habit.id, days: 7, referenceDate: today);
    final rate30 = controller.completionRate(habit.id, days: 30, referenceDate: today);
    final rateAll = controller.completionRate(habit.id, days: null, referenceDate: today);
    final totalDays = controller.totalCompletedDays(habit.id);
    final totalUnits = controller.totalCompletedUnits(habit.id);
    final weekdayRates = controller.weekdayCompletionRates(
      habit.id,
      lookbackDays: 90,
      referenceDate: today,
    );
    final notes = controller.notesForHabit(habit.id);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(habit.icon, color: habitColor, size: 18),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                habit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: l10n.habitEditTitle,
            icon: const Icon(LucideIcons.pencil),
            onPressed: () => _openEditor(controller, habit),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
        ),
        children: [
          // Header metadata card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (habit.description.trim().isNotEmpty) ...[
                  Text(
                    habit.description.trim(),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: palette.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _MetaChip(
                      icon: LucideIcons.repeat,
                      label: _frequencyLabel(l10n, habit),
                      color: habitColor,
                    ),
                    _MetaChip(
                      icon: habit.timeOfDay.icon,
                      label: _timeOfDayLabel(l10n, habit.timeOfDay),
                      color: palette.textSecondary,
                    ),
                    if (habit.reminderTime != null)
                      _MetaChip(
                        icon: LucideIcons.alarmClock,
                        label: habit.reminderTime!,
                        color: palette.textSecondary,
                      ),
                    if (habit.isQuitHabit)
                      _MetaChip(
                        icon: LucideIcons.ban,
                        label: l10n.habitQuitBadge,
                        color: palette.warning,
                      ),
                    if (habit.hasCategory)
                      _MetaChip(
                        icon: LucideIcons.tag,
                        label: habit.category,
                        color: palette.textSecondary,
                      ),
                    if (habit.safeTargetCount > 1)
                      _MetaChip(
                        icon: LucideIcons.target,
                        label: habit.hasUnit
                            ? '${habit.formatValue(habit.safeTargetCount)} / day'
                            : '${habit.safeTargetCount}x / day',
                        color: palette.textSecondary,
                      ),
                  ],
                ),
                if (habit.hasFocusTimer) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(LucideIcons.timer, size: 18),
                      label: Text(
                        l10n.habitStartFocusTooltip(habit.focusDurationMinutes),
                      ),
                      onPressed: () => FocusScreen.open(
                        context,
                        habitId: habit.id,
                        habitTitle: habit.title,
                        durationMinutes: habit.focusDurationMinutes,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (currentStreak == 0 && bestStreak > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: shape.cardDecoration(palette),
              child: Row(
                children: [
                  if (shape.showsMisa)
                    const MisaMascot(
                      size: 76,
                      pose: MisaPose.sitting,
                      expression: MisaExpression.sad,
                      animation: MisaAnimation.droop,
                    )
                  else
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: palette.warning.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        LucideIcons.flame,
                        size: 20,
                        color: palette.warning,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      Localizations.localeOf(context).languageCode == 'id'
                          ? (shape.showsMisa
                              ? 'Streak sempat terputus — nggak apa-apa, yuk mulai bangun lagi bareng Misa!'
                              : 'Streak sempat terputus — nggak apa-apa, yuk mulai bangun lagi!')
                          : 'Your streak paused — no worries, let\'s rebuild it together!',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Key metrics 2x2 grid
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: LucideIcons.flame,
                  iconColor: habitColor,
                  label: l10n.habitDetailCurrentStreak,
                  value: _streakText(l10n, habit, currentStreak),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: LucideIcons.trophy,
                  iconColor: palette.warning,
                  label: l10n.habitDetailBestStreak,
                  value: _streakText(l10n, habit, bestStreak),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: LucideIcons.trendingUp,
                  iconColor: palette.success,
                  label: l10n.habitDetailRate30d,
                  value: '${(rate30 * 100).round()}%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricCard(
                  icon: LucideIcons.circleCheck,
                  iconColor: palette.accent,
                  label: l10n.habitDetailTotalDone,
                  value: '$totalDays',
                  subtitle: habit.safeTargetCount > 1 && totalUnits > totalDays
                      ? l10n.habitDetailTotalUnits(totalUnits)
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Consistency rates card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.habitDetailConsistencyTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                _RateBarRow(
                  label: l10n.habitDetailRate7dLabel,
                  rate: rate7,
                  color: habitColor,
                ),
                const SizedBox(height: 10),
                _RateBarRow(
                  label: l10n.habitDetailRate30dLabel,
                  rate: rate30,
                  color: habitColor,
                ),
                const SizedBox(height: 10),
                _RateBarRow(
                  label: l10n.habitDetailRateAllLabel,
                  rate: rateAll,
                  color: habitColor,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Yearly GitHub-style Heatmap
          _YearlyHeatmapCard(
            habit: habit,
            controller: controller,
            today: today,
            locale: locale,
            scrollController: _heatmapScrollController,
            onTapDate: (d) => _openDayLogSheet(controller, habit, d),
          ),
          const SizedBox(height: 16),

          // Interactive Monthly Calendar Log
          _MonthlyCalendarCard(
            habit: habit,
            controller: controller,
            displayedMonth: _displayedMonth,
            today: today,
            locale: locale,
            onChangeMonth: (next) => setState(() => _displayedMonth = next),
            onTapDate: (d) => _openDayLogSheet(controller, habit, d),
          ),
          const SizedBox(height: 16),

          // Day-of-week pattern bar chart
          _WeekdayPatternCard(
            habitColor: habitColor,
            rates: weekdayRates,
            locale: locale,
          ),
          const SizedBox(height: 16),

          // Check-in reflection notes
          Container(
            padding: const EdgeInsets.all(16),
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.habitDetailNotesTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (notes.isEmpty)
                  Text(
                    l10n.habitDetailNotesEmpty,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: palette.textMuted,
                    ),
                  )
                else
                  for (var i = 0; i < notes.length; i++) ...[
                    if (i > 0)
                      Divider(height: 16, color: palette.hairline),
                    _NoteLogRow(
                      log: notes[i],
                      habit: habit,
                      locale: locale,
                      onTap: () {
                        final dt = HabitLogModel.parseDateKey(notes[i].dateKey);
                        if (dt != null) {
                          _openDayLogSheet(controller, habit, dt);
                        }
                      },
                    ),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: palette.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: palette.textMuted,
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

class _RateBarRow extends StatelessWidget {
  const _RateBarRow({
    required this.label,
    required this.rate,
    required this.color,
  });

  final String label;
  final double rate;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final pct = (rate * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Text(
              '$pct%',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: rate.clamp(0.0, 1.0),
            minHeight: 7,
            backgroundColor: palette.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _YearlyHeatmapCard extends StatelessWidget {
  const _YearlyHeatmapCard({
    required this.habit,
    required this.controller,
    required this.today,
    required this.locale,
    required this.scrollController,
    required this.onTapDate,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime today;
  final String locale;
  final ScrollController scrollController;
  final ValueChanged<DateTime> onTapDate;

  static const int _weeks = 52;
  static const double _cellSize = 11.5;
  static const double _cellGap = 3.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;

    // Align grid so the rightmost column is the ISO week containing `today`.
    final currentWeekMonday =
        today.subtract(Duration(days: today.weekday - 1));
    final firstMonday =
        currentWeekMonday.subtract(const Duration(days: (_weeks - 1) * 7));

    final target = habit.safeTargetCount;

    Color cellColorFor(DateTime d) {
      if (d.isAfter(today)) return Colors.transparent;
      final isDone = controller.isCompletedOn(habit.id, d);
      if (isDone) return habitColor;
      if (controller.isSkippedOn(habit.id, d)) {
        return palette.warning.withValues(alpha: 0.45);
      }
      final count = controller.completedCountFor(habit.id, d);
      if (count > 0 && target > 1) {
        final ratio = (count / target).clamp(0.25, 0.75);
        return habitColor.withValues(alpha: ratio);
      }
      return palette.surfaceSubtle;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.habitDetailHeatmapTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              Text(
                l10n.habitDetailHeatmapLegendLess,
                style: TextStyle(fontSize: 10.5, color: palette.textMuted),
              ),
              const SizedBox(width: 4),
              for (final alpha in const [0.0, 0.35, 0.65, 1.0]) ...[
                Container(
                  width: 9,
                  height: 9,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(
                    color: alpha == 0.0
                        ? palette.surfaceSubtle
                        : habitColor.withValues(alpha: alpha),
                    borderRadius: BorderRadius.circular(2.5),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Text(
                l10n.habitDetailHeatmapLegendMore,
                style: TextStyle(fontSize: 10.5, color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          HorizontalScrollEdgeFade(
            child: SingleChildScrollView(
              controller: scrollController,
              scrollDirection: Axis.horizontal,
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Month label strip
                Row(
                  children: [
                    for (var w = 0; w < _weeks; w++)
                      Builder(
                        builder: (_) {
                          final weekStart =
                              firstMonday.add(Duration(days: w * 7));
                          final prevWeekStart =
                              weekStart.subtract(const Duration(days: 7));
                          final showLabel =
                              w == 0 || weekStart.month != prevWeekStart.month;
                          return SizedBox(
                            width: _cellSize + _cellGap,
                            child: showLabel
                                ? Text(
                                    DateFormatCache.format(
                                      'MMM',
                                      weekStart,
                                      locale,
                                    ),
                                    softWrap: false,
                                    overflow: TextOverflow.visible,
                                    style: TextStyle(
                                      fontSize: 9.5,
                                      color: palette.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                // 7 weekday rows × 52 weeks
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var w = 0; w < _weeks; w++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: w == _weeks - 1 ? 0 : _cellGap,
                        ),
                        child: Column(
                          children: [
                            for (var d = 0; d < 7; d++)
                              Builder(
                                builder: (_) {
                                  final cellDate = firstMonday.add(
                                    Duration(days: w * 7 + d),
                                  );
                                  final isFuture = cellDate.isAfter(today);
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: d == 6 ? 0 : _cellGap,
                                    ),
                                    child: GestureDetector(
                                      onTap: isFuture
                                          ? null
                                          : () => onTapDate(cellDate),
                                      child: Container(
                                        width: _cellSize,
                                        height: _cellSize,
                                        decoration: BoxDecoration(
                                          color: cellColorFor(cellDate),
                                          borderRadius:
                                              BorderRadius.circular(3),
                                          border: cellDate.year == today.year &&
                                                  cellDate.month ==
                                                      today.month &&
                                                  cellDate.day == today.day
                                              ? Border.all(
                                                  color: palette.textPrimary,
                                                  width: 1.2,
                                                )
                                              : null,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyCalendarCard extends StatelessWidget {
  const _MonthlyCalendarCard({
    required this.habit,
    required this.controller,
    required this.displayedMonth,
    required this.today,
    required this.locale,
    required this.onChangeMonth,
    required this.onTapDate,
  });

  final HabitModel habit;
  final HabitsController controller;
  final DateTime displayedMonth;
  final DateTime today;
  final String locale;
  final ValueChanged<DateTime> onChangeMonth;
  final ValueChanged<DateTime> onTapDate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final habitColor = habit.color;

    final firstOfMonth = DateTime(displayedMonth.year, displayedMonth.month, 1);
    final daysInMonth =
        DateTime(displayedMonth.year, displayedMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1;
    final isCurrentMonth =
        displayedMonth.year == today.year && displayedMonth.month == today.month;

    // Mon..Sun short headers
    final mondayRef = DateTime(2024, 1, 1); // Monday
    final weekdayHeaders = List<String>.generate(7, (i) {
      final raw = DateFormatCache.format(
        'E',
        mondayRef.add(Duration(days: i)),
        locale,
      );
      return raw.length > 2 ? raw.substring(0, 2) : raw;
    });

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.habitDetailMonthlyLogTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (!isCurrentMonth)
                TextButton(
                  style: TextButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => onChangeMonth(
                    DateTime(today.year, today.month, 1),
                  ),
                  child: Text(
                    l10n.habitsBackToToday,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: palette.accent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(LucideIcons.chevronLeft),
                visualDensity: VisualDensity.compact,
                onPressed: () => onChangeMonth(
                  DateTime(displayedMonth.year, displayedMonth.month - 1, 1),
                ),
              ),
              Text(
                DateFormatCache.format('MMMM yyyy', displayedMonth, locale),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: palette.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(LucideIcons.chevronRight),
                visualDensity: VisualDensity.compact,
                onPressed: isCurrentMonth
                    ? null
                    : () => onChangeMonth(
                          DateTime(
                            displayedMonth.year,
                            displayedMonth.month + 1,
                            1,
                          ),
                        ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final h in weekdayHeaders)
                Expanded(
                  child: Center(
                    child: Text(
                      h,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: palette.textMuted,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemCount: leadingBlanks + daysInMonth,
            itemBuilder: (_, idx) {
              if (idx < leadingBlanks) return const SizedBox.shrink();
              final dayNum = idx - leadingBlanks + 1;
              final cellDate =
                  DateTime(displayedMonth.year, displayedMonth.month, dayNum);
              final isToday = _HabitDetailScreenState._isSameDay(cellDate, today);
              final isFuture = cellDate.isAfter(today);
              final isDone = controller.isCompletedOn(habit.id, cellDate);
              final isSkipped = controller.isSkippedOn(habit.id, cellDate);
              final count = controller.completedCountFor(habit.id, cellDate);
              final log = controller.logFor(habit.id, cellDate);
              final hasNote = log != null && log.note.trim().isNotEmpty;
              final isScheduled = habit.isScheduledOn(cellDate);

              final Color bgColor;
              final Color fgColor;
              if (isDone) {
                bgColor = habitColor;
                fgColor = Colors.white;
              } else if (isSkipped) {
                bgColor = palette.warning.withValues(alpha: 0.22);
                fgColor = palette.warning;
              } else if (count > 0 && habit.safeTargetCount > 1) {
                bgColor = habitColor.withValues(alpha: 0.25);
                fgColor = habitColor;
              } else {
                bgColor = isFuture
                    ? Colors.transparent
                    : (isScheduled
                        ? palette.surfaceSubtle
                        : palette.surfaceSubtle.withValues(alpha: 0.45));
                fgColor = isFuture
                    ? palette.textMuted.withValues(alpha: 0.5)
                    : (isScheduled
                        ? palette.textSecondary
                        : palette.textMuted);
              }

              return InkWell(
                borderRadius: BorderRadius.circular(9),
                onTap: () => onTapDate(cellDate),
                child: Container(
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: BorderRadius.circular(9),
                    border: isToday
                        ? Border.all(color: palette.textPrimary, width: 1.5)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isDone || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: fgColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (hasNote)
                        Positioned(
                          bottom: 3,
                          child: Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isDone ? Colors.white : habitColor,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WeekdayPatternCard extends StatelessWidget {
  const _WeekdayPatternCard({
    required this.habitColor,
    required this.rates,
    required this.locale,
  });

  final Color habitColor;
  final Map<int, double> rates;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    final maxRate = rates.values.fold<double>(0.0, (a, b) => a > b ? a : b);
    final mondayRef = DateTime(2024, 1, 1);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.habitDetailWeekdayPatternTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.habitDetailWeekdayPatternHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textMuted,
              fontSize: 11.5,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 116,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var wd = 1; wd <= 7; wd++)
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final rate = (rates[wd] ?? 0.0).clamp(0.0, 1.0);
                        final pct = (rate * 100).round();
                        final isBest = maxRate > 0 && rate == maxRate;
                        final rawLabel = DateFormatCache.format(
                          'E',
                          mondayRef.add(Duration(days: wd - 1)),
                          locale,
                        );
                        final shortLabel = rawLabel.length > 2
                            ? rawLabel.substring(0, 2)
                            : rawLabel;

                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '$pct%',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: isBest
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isBest
                                    ? habitColor
                                    : palette.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 20,
                              height: 70,
                              alignment: Alignment.bottomCenter,
                              decoration: BoxDecoration(
                                color: palette.surfaceSubtle,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: FractionallySizedBox(
                                heightFactor: rate,
                                widthFactor: 1.0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: isBest
                                        ? habitColor
                                        : habitColor.withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              shortLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: isBest
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: isBest
                                    ? palette.textPrimary
                                    : palette.textSecondary,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoteLogRow extends StatelessWidget {
  const _NoteLogRow({
    required this.log,
    required this.habit,
    required this.locale,
    required this.onTap,
  });

  final HabitLogModel log;
  final HabitModel habit;
  final String locale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final dt = HabitLogModel.parseDateKey(log.dateKey);
    final dateLabel =
        dt != null
            ? DateFormatCache.format('EEE, d MMM yyyy', dt, locale)
            : log.dateKey;
    final target = habit.safeTargetCount;
    final isDone = log.completedCount >= target || log.isCompleted;

    final statusColor = isDone
        ? habit.color
        : log.isSkipped
            ? palette.warning
            : palette.textMuted;
    final statusLabel = isDone
        ? l10n.habitDetailDayStatusDone
        : log.isSkipped
            ? l10n.habitDetailDayStatusSkipped
            : log.completedCount > 0
                ? l10n.habitDetailDayStatusPartial(log.completedCount, target)
                : l10n.habitDetailDayStatusMissed;

    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  dateLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    statusLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              log.note,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayLogEditorSheet extends StatefulWidget {
  const _DayLogEditorSheet({
    required this.controller,
    required this.habit,
    required this.date,
    required this.isFuture,
  });

  final HabitsController controller;
  final HabitModel habit;
  final DateTime date;
  final bool isFuture;

  @override
  State<_DayLogEditorSheet> createState() => _DayLogEditorSheetState();
}

class _DayLogEditorSheetState extends State<_DayLogEditorSheet> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    final existing =
        widget.controller.logFor(widget.habit.id, widget.date);
    _noteController = TextEditingController(text: existing?.note ?? '');
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final habit = widget.habit;
    final habitColor = habit.color;
    final controller = context.watch<HabitsController>();

    final count = controller.completedCountFor(habit.id, widget.date);
    final target = habit.safeTargetCount;
    final isDone = controller.isCompletedOn(habit.id, widget.date);
    final isSkipped = controller.isSkippedOn(habit.id, widget.date);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: palette.hairline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: [
                Icon(habit.icon, color: habitColor, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        habit.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        DateFormatCache.format(
                          'EEEE, d MMMM yyyy',
                          widget.date,
                          locale,
                        ),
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
            if (widget.isFuture)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.habitDetailFutureDayHint,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              )
            else ...[
              if (target > 1) ...[
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.habitTargetCountLabel,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: count > 0
                          ? () {
                              HapticService.selection();
                              controller.setHabitCount(
                                habit.id,
                                widget.date,
                                count - 1,
                              );
                            }
                          : null,
                      icon: const Icon(LucideIcons.minus, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Text(
                        '$count / $target',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: isDone ? habitColor : palette.textPrimary,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: () {
                        final nextCount = count + 1;
                        (nextCount >= target && count < target)
                            ? HapticService.completion()
                            : HapticService.selection();
                        controller.setHabitCount(
                          habit.id,
                          widget.date,
                          nextCount,
                        );
                      },
                      icon: const Icon(LucideIcons.plus, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            isDone ? palette.surfaceSubtle : habitColor,
                        foregroundColor:
                            isDone ? palette.textPrimary : Colors.white,
                      ),
                      onPressed: () {
                        isDone
                            ? HapticService.selection()
                            : HapticService.completion();
                        controller.setHabitCount(
                          habit.id,
                          widget.date,
                          isDone ? 0 : target,
                        );
                      },
                      icon: Icon(
                        isDone ? LucideIcons.undo2 : LucideIcons.check,
                        size: 18,
                      ),
                      label: Text(
                        isDone
                            ? l10n.habitDetailMarkUndone
                            : l10n.habitDetailMarkDone,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          controller.toggleSkipDay(habit.id, widget.date),
                      icon: const Icon(LucideIcons.snowflake, size: 16),
                      label: Text(
                        isSkipped
                            ? l10n.habitDetailUnskipDay
                            : l10n.habitDetailSkipDay,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _noteController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 3,
                minLines: 2,
                decoration: InputDecoration(
                  labelText: l10n.habitDetailNoteLabel,
                  hintText: l10n.habitDetailNoteHint,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    await controller.updateLogNote(
                      habit.id,
                      widget.date,
                      _noteController.text,
                    );
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: Text(l10n.commonSave),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
