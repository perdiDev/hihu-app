import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/journal_entry_model.dart';
import '../models/wrapped_stats.dart';
import '../providers/tasks_controller.dart';
import '../services/wrapped_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/misa_mascot.dart';

/// Interactive Weekly & Monthly Hihuu Wrapped recap screen.
///
/// Supports two viewing modes:
/// - Story mode: swipeable 6-slide recap with segmented progress indicator.
/// - Overview mode: scrollable all-in-one summary dashboard.
class WrappedScreen extends StatefulWidget {
  const WrappedScreen({
    super.key,
    this.initialPeriod = WrappedPeriod.weekly,
    this.initialAnchor,
    this.service,
    this.userId,
    this.initialOverviewMode = false,
  });

  final WrappedPeriod initialPeriod;
  final DateTime? initialAnchor;
  final WrappedService? service;
  final String? userId;
  final bool initialOverviewMode;

  static Future<void> open(
    BuildContext context, {
    WrappedPeriod initialPeriod = WrappedPeriod.weekly,
    DateTime? initialAnchor,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WrappedScreen(
          initialPeriod: initialPeriod,
          initialAnchor: initialAnchor,
        ),
      ),
    );
  }

  @override
  State<WrappedScreen> createState() => _WrappedScreenState();
}

class _WrappedScreenState extends State<WrappedScreen> {
  static const int _slideCount = 6;

  late final WrappedService _service;
  late final PageController _pageController;
  late WrappedPeriod _period;
  late DateTime _anchor;
  late bool _overviewMode;

  WrappedStats? _stats;
  bool _isLoading = true;
  int _currentSlide = 0;

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? WrappedService();
    _pageController = PageController();
    _period = widget.initialPeriod;
    final now = DateTime.now();
    _anchor = widget.initialAnchor ?? DateTime(now.year, now.month, now.day);
    _overviewMode = widget.initialOverviewMode;
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String? _resolveUserId() {
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      return widget.userId;
    }
    try {
      return context.read<TasksController>().currentUserId;
    } catch (_) {
      return null;
    }
  }

  Future<void> _load() async {
    final uid = _resolveUserId();
    if (uid == null || uid.isEmpty) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _stats = null;
        });
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      final result = await _service.buildStats(
        userId: uid,
        period: _period,
        anchor: _anchor,
      );
      if (!mounted) return;
      setState(() {
        _stats = result;
        _isLoading = false;
        _currentSlide = 0;
      });
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  void _setPeriod(WrappedPeriod next) {
    if (next == _period) return;
    setState(() => _period = next);
    _load();
  }

  void _shiftPeriod(int delta) {
    final candidate = WrappedService.shiftAnchor(
      period: _period,
      anchor: _anchor,
      delta: delta,
    );
    if (delta > 0 &&
        WrappedService.isFuturePeriod(period: _period, anchor: candidate)) {
      return;
    }
    setState(() => _anchor = candidate);
    _load();
  }

  void _goToSlide(int index) {
    if (!_pageController.hasClients) return;
    final target = index.clamp(0, _slideCount - 1);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  String _formatDateRange(WrappedStats stats, String localeTag) {
    if (stats.period == WrappedPeriod.monthly) {
      return DateFormat('MMMM yyyy', localeTag).format(stats.startDate);
    }
    final sameMonth = stats.startDate.month == stats.endDate.month &&
        stats.startDate.year == stats.endDate.year;
    if (sameMonth) {
      final startDay = DateFormat('d', localeTag).format(stats.startDate);
      final endFull = DateFormat('d MMM yyyy', localeTag).format(stats.endDate);
      return '$startDay – $endFull';
    }
    final start = DateFormat('d MMM', localeTag).format(stats.startDate);
    final end = DateFormat('d MMM yyyy', localeTag).format(stats.endDate);
    return '$start – $end';
  }

  String _formatFocusDuration(int minutes, bool isIndonesian) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (isIndonesian) {
      if (h > 0 && m > 0) return '${h}j ${m}m';
      if (h > 0) return '${h}j';
      return '${m}m';
    }
    if (h > 0 && m > 0) return '${h}h ${m}m';
    if (h > 0) return '${h}h';
    return '${m}m';
  }

  ({String label, String description, IconData icon})
      _archetypeMeta(AppLocalizations l10n, WrappedArchetype archetype) {
    return switch (archetype) {
      WrappedArchetype.focusMaster => (
          label: l10n.wrappedArchetypeFocusMaster,
          description: l10n.wrappedArchetypeFocusMasterDesc,
          icon: LucideIcons.timer,
        ),
      WrappedArchetype.habitBuilder => (
          label: l10n.wrappedArchetypeHabitBuilder,
          description: l10n.wrappedArchetypeHabitBuilderDesc,
          icon: LucideIcons.flame,
        ),
      WrappedArchetype.taskCrusher => (
          label: l10n.wrappedArchetypeTaskCrusher,
          description: l10n.wrappedArchetypeTaskCrusherDesc,
          icon: LucideIcons.circleCheckBig,
        ),
      WrappedArchetype.reflectiveSoul => (
          label: l10n.wrappedArchetypeReflectiveSoul,
          description: l10n.wrappedArchetypeReflectiveSoulDesc,
          icon: LucideIcons.bookOpen,
        ),
      WrappedArchetype.allRounder => (
          label: l10n.wrappedArchetypeAllRounder,
          description: l10n.wrappedArchetypeAllRounderDesc,
          icon: LucideIcons.sparkles,
        ),
      WrappedArchetype.starter => (
          label: l10n.wrappedArchetypeStarter,
          description: l10n.wrappedArchetypeStarterDesc,
          icon: LucideIcons.rocket,
        ),
    };
  }

  Future<void> _copySummary(WrappedStats stats) async {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final isIndonesian = locale.languageCode == 'id';
    final localeTag = locale.toLanguageTag();
    final meta = _archetypeMeta(l10n, stats.archetype);
    final periodTitle = stats.period == WrappedPeriod.weekly
        ? l10n.wrappedWeekly
        : l10n.wrappedMonthly;

    final text = stats.toShareableText(
      periodTitle: periodTitle,
      dateRangeLabel: _formatDateRange(stats, localeTag),
      archetypeLabel: meta.label,
      isIndonesian: isIndonesian,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    AppFeedback.showSuccess(context, l10n.wrappedCopied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final canGoNext = !WrappedService.isFuturePeriod(
      period: _period,
      anchor: WrappedService.shiftAnchor(
        period: _period,
        anchor: _anchor,
        delta: 1,
      ),
    );

    final locale = Localizations.localeOf(context);
    final localeTag = locale.toLanguageTag();
    final rangeLabel = _stats != null
        ? _formatDateRange(_stats!, localeTag)
        : _formatDateRange(
            WrappedService.computeStats(
              raw: const WrappedRawData(),
              period: _period,
              startDate: WrappedService.periodBounds(
                period: _period,
                anchor: _anchor,
              ).start,
              endDate: WrappedService.periodBounds(
                period: _period,
                anchor: _anchor,
              ).end,
              prevStartDate: WrappedService.periodBounds(
                period: _period,
                anchor: WrappedService.shiftAnchor(
                  period: _period,
                  anchor: _anchor,
                  delta: -1,
                ),
              ).start,
              prevEndDate: WrappedService.periodBounds(
                period: _period,
                anchor: WrappedService.shiftAnchor(
                  period: _period,
                  anchor: _anchor,
                  delta: -1,
                ),
              ).end,
            ),
            localeTag,
          );

    return Scaffold(
      backgroundColor: palette.canvas,
      appBar: AppBar(
        title: Text(l10n.wrappedTitle),
        actions: [
          IconButton(
            tooltip: _overviewMode
                ? l10n.wrappedViewStory
                : l10n.wrappedViewOverview,
            icon: Icon(
              _overviewMode
                  ? LucideIcons.bookOpen
                  : LucideIcons.layoutDashboard,
            ),
            onPressed: () => setState(() => _overviewMode = !_overviewMode),
          ),
          if (_stats != null)
            IconButton(
              tooltip: l10n.wrappedCopySummary,
              icon: const Icon(LucideIcons.copy),
              onPressed: () => _copySummary(_stats!),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          _WrappedHeaderControls(
            period: _period,
            rangeLabel: rangeLabel,
            canGoNext: canGoNext,
            onSelectPeriod: _setPeriod,
            onPrevious: () => _shiftPeriod(-1),
            onNext: () => _shiftPeriod(1),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : (_stats == null || !_stats!.hasAnyActivity)
                    ? _EmptyWrappedView(
                        title: l10n.wrappedEmptyTitle,
                        subtitle: l10n.wrappedEmptySubtitle,
                      )
                    : _overviewMode
                        ? _buildOverview(_stats!)
                        : _buildStoryView(_stats!),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryView(WrappedStats stats) {
    final palette = context.palette;

    final slides = [
      _buildIntroSlide(stats),
      _buildTasksAndFocusSlide(stats),
      _buildHabitsSlide(stats),
      _buildRhythmSlide(stats),
      _buildJournalSlide(stats),
      _buildSummarySlide(stats),
    ];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: List.generate(_slideCount, (i) {
              final active = i == _currentSlide;
              final past = i < _currentSlide;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2.5),
                  child: GestureDetector(
                    onTap: () => _goToSlide(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 4,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        color: active
                            ? palette.accent
                            : past
                                ? palette.accent.withValues(alpha: 0.45)
                                : palette.hairline,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: _pageController,
            itemCount: slides.length,
            onPageChanged: (index) => setState(() => _currentSlide = index),
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: slides[index],
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: _currentSlide > 0
                      ? () => _goToSlide(_currentSlide - 1)
                      : null,
                  icon: const Icon(LucideIcons.chevronLeft),
                  label: Text('${_currentSlide + 1}/$_slideCount'),
                ),
                const Spacer(),
                if (_currentSlide < _slideCount - 1)
                  FilledButton.icon(
                    onPressed: () => _goToSlide(_currentSlide + 1),
                    icon: const Icon(LucideIcons.chevronRight),
                    label: Text(
                      Localizations.localeOf(context).languageCode == 'id'
                          ? 'Lanjut'
                          : 'Next',
                    ),
                  )
                else
                  FilledButton.icon(
                    onPressed: () => _copySummary(stats),
                    icon: const Icon(LucideIcons.copy, size: 18),
                    label: Text(AppLocalizations.of(context).wrappedCopySummary),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverview(WrappedStats stats) {
    final bottomPad = MediaQuery.paddingOf(context).bottom + 24;
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 8, 16, bottomPad),
      children: [
        _buildIntroSlide(stats, compact: true),
        const SizedBox(height: 14),
        _buildTasksAndFocusSlide(stats, compact: true),
        const SizedBox(height: 14),
        _buildHabitsSlide(stats, compact: true),
        const SizedBox(height: 14),
        _buildRhythmSlide(stats, compact: true),
        const SizedBox(height: 14),
        _buildJournalSlide(stats, compact: true),
        const SizedBox(height: 14),
        _buildSummarySlide(stats, compact: true),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Slides
  // ---------------------------------------------------------------------------

  (MisaPose, MisaExpression) _misaForArchetype(WrappedArchetype archetype) =>
      switch (archetype) {
        WrappedArchetype.focusMaster => (
            MisaPose.meditating,
            MisaExpression.proud,
          ),
        WrappedArchetype.taskCrusher => (
            MisaPose.cheering,
            MisaExpression.celebrating,
          ),
        WrappedArchetype.habitBuilder => (
            MisaPose.flying,
            MisaExpression.amazed,
          ),
        WrappedArchetype.reflectiveSoul => (
            MisaPose.lyingBelly,
            MisaExpression.daydreaming,
          ),
        WrappedArchetype.allRounder => (
            MisaPose.standing,
            MisaExpression.cool,
          ),
        WrappedArchetype.starter => (
            MisaPose.standing,
            MisaExpression.happy,
          ),
      };

  Widget _buildIntroSlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final meta = _archetypeMeta(l10n, stats.archetype);
    final (misaPose, misaExpression) = _misaForArchetype(stats.archetype);
    final headline = stats.period == WrappedPeriod.weekly
        ? l10n.wrappedIntroHeadlineWeekly
        : l10n.wrappedIntroHeadlineMonthly;

    return _SlideCard(
      compact: compact,
      accentTint: palette.accent,
      child: Column(
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              stats.period == WrappedPeriod.weekly
                  ? l10n.wrappedWeekly.toUpperCase()
                  : l10n.wrappedMonthly.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: palette.accent,
              ),
            ),
          ),
          SizedBox(height: compact ? 12 : 20),
          if (context.shape.showsMisa)
            MisaMascot(
              size: compact ? 104 : 156,
              pose: misaPose,
              expression: misaExpression,
              animation: MisaAnimation.auto,
            )
          else
            Container(
              width: compact ? 64 : 80,
              height: compact ? 64 : 80,
              decoration: BoxDecoration(
                color: palette.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                meta.icon,
                size: compact ? 30 : 38,
                color: palette.accent,
              ),
            ),
          SizedBox(height: compact ? 10 : 18),
          Text(
            headline,
            textAlign: TextAlign.center,
            style: (compact
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.headlineSmall)
                ?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: palette.accent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              meta.label,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: palette.onAccent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            meta.description,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: palette.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 18),
          _PillStat(
            icon: LucideIcons.flame,
            label: l10n.wrappedActiveDays(stats.activeDays, stats.totalDays),
          ),
        ],
      ),
    );
  }

  Widget _buildTasksAndFocusSlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final isIndonesian = Localizations.localeOf(context).languageCode == 'id';

    final taskDelta = stats.taskDelta;
    final taskDeltaText = taskDelta == 0
        ? l10n.wrappedSameAsPrevious
        : l10n.wrappedVsPrevious(taskDelta > 0 ? '+$taskDelta' : '$taskDelta');

    final focusDelta = stats.focusDeltaMinutes;
    final focusDeltaStr = focusDelta > 0
        ? '+${_formatFocusDuration(focusDelta, isIndonesian)}'
        : focusDelta < 0
            ? '-${_formatFocusDuration(focusDelta.abs(), isIndonesian)}'
            : '';
    final focusDeltaText = focusDelta == 0
        ? l10n.wrappedSameAsPrevious
        : l10n.wrappedVsPrevious(focusDeltaStr);

    return _SlideCard(
      compact: compact,
      accentTint: palette.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          _SlideHeader(
            icon: LucideIcons.zap,
            title: l10n.wrappedTasksAndFocusTitle,
          ),
          const SizedBox(height: 18),
          _HeroMetricTile(
            icon: LucideIcons.circleCheck,
            label: l10n.wrappedTasksCompleted,
            value: '${stats.completedTasks}',
            subtext: taskDeltaText,
            positive: taskDelta > 0,
            negative: taskDelta < 0,
          ),
          const SizedBox(height: 12),
          _HeroMetricTile(
            icon: LucideIcons.timer,
            label: l10n.wrappedFocusTime,
            value: _formatFocusDuration(stats.focusMinutes, isIndonesian),
            subtext: focusDeltaText,
            positive: focusDelta > 0,
            negative: focusDelta < 0,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _PillStat(
                icon: LucideIcons.repeat,
                label: l10n.wrappedFocusSessions(stats.focusSessions),
              ),
              if (stats.longestSessionMinutes > 0)
                _PillStat(
                  icon: LucideIcons.trophy,
                  label: l10n.wrappedLongestSession(stats.longestSessionMinutes),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHabitsSlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final pct = (stats.habitCompletionRate * 100).round();
    final deltaPct = stats.habitRateDeltaPercent;

    return _SlideCard(
      compact: compact,
      accentTint: palette.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          _SlideHeader(
            icon: LucideIcons.repeat,
            title: l10n.wrappedHabitsTitle,
          ),
          const SizedBox(height: 16),
          if (stats.habitBreakdown.isEmpty)
            Text(
              l10n.wrappedNoHabits,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textMuted,
              ),
            )
          else ...[
            Row(
              children: [
                SizedBox(
                  width: 78,
                  height: 78,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: stats.habitCompletionRate,
                        strokeWidth: 8,
                        backgroundColor: palette.hairline,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.accent,
                        ),
                      ),
                      Text(
                        '$pct%',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.wrappedHabitsCompleted(
                          stats.habitCompletions,
                          stats.habitScheduled,
                        ),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        deltaPct == 0
                            ? l10n.wrappedSameAsPrevious
                            : l10n.wrappedVsPrevious(
                                deltaPct > 0 ? '+$deltaPct%' : '$deltaPct%',
                              ),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: deltaPct > 0
                              ? palette.success
                              : deltaPct < 0
                                  ? palette.danger
                                  : palette.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (stats.bestStreak > 0) ...[
                        const SizedBox(height: 6),
                        Text(
                          l10n.wrappedBestStreak(stats.bestStreak),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              l10n.wrappedTopHabit,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in stats.habitBreakdown.take(3)) ...[
              _HabitBreakdownRow(item: item),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildRhythmSlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final localeTag = Localizations.localeOf(context).toLanguageTag();
    final bestDay = stats.mostProductiveDay;
    final consistencyPct = (stats.consistencyRate * 100).round();

    return _SlideCard(
      compact: compact,
      accentTint: palette.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          _SlideHeader(
            icon: LucideIcons.barChart3,
            title: l10n.wrappedRhythmTitle,
          ),
          const SizedBox(height: 18),
          if (stats.period == WrappedPeriod.weekly)
            _WeeklyActivityBars(
              days: stats.dailyActivity,
              maxScore: math.max(1, stats.maxDailyScore),
              localeTag: localeTag,
            )
          else
            _MonthlyActivityGrid(
              days: stats.dailyActivity,
              maxScore: math.max(1, stats.maxDailyScore),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedMostProductiveDay,
                  value: bestDay != null
                      ? DateFormat('EEE, d MMM', localeTag).format(bestDay.date)
                      : l10n.wrappedNoActivityYet,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedConsistency,
                  value: '$consistencyPct%',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.wrappedActiveDays(stats.activeDays, stats.totalDays),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJournalSlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final moodEntries = stats.moodCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final totalMoods = moodEntries.fold<int>(0, (sum, e) => sum + e.value);

    return _SlideCard(
      compact: compact,
      accentTint: palette.warning,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          _SlideHeader(
            icon: LucideIcons.bookOpen,
            title: l10n.wrappedJournalTitle,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedJournalEntries,
                  value: '${stats.journalEntries}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedDominantMood,
                  value: stats.dominantMood == JournalMood.none
                      ? '—'
                      : '${stats.dominantMood.emoji} ${stats.dominantMood.label}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedNotesTouched,
                  value: '${stats.notesTouched}',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatBox(
                  label: l10n.wrappedCalendarEvents,
                  value: '${stats.calendarEvents}',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (moodEntries.isEmpty)
            Text(
              l10n.wrappedNoJournalMood,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textMuted,
              ),
            )
          else
            for (final entry in moodEntries.take(4)) ...[
              Row(
                children: [
                  Text(
                    '${entry.key.emoji} ${entry.key.label}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: totalMoods <= 0 ? 0 : entry.value / totalMoods,
                        minHeight: 7,
                        backgroundColor: palette.hairline,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette.accent,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${entry.value}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
            ],
          if (stats.topTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              l10n.wrappedTopTags,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: stats.topTags
                  .map(
                    (t) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '#${t.tag} · ${t.count}',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummarySlide(WrappedStats stats, {bool compact = false}) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context);
    final isIndonesian = locale.languageCode == 'id';
    final meta = _archetypeMeta(l10n, stats.archetype);
    final habitPct = (stats.habitCompletionRate * 100).round();

    return _SlideCard(
      compact: compact,
      accentTint: palette.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment:
            compact ? MainAxisAlignment.start : MainAxisAlignment.center,
        children: [
          Row(
            children: [
              if (context.shape.showsMisa) ...[
                MisaMascot(
                  size: 64,
                  pose: _misaForArchetype(stats.archetype).$1,
                  expression: _misaForArchetype(stats.archetype).$2,
                  animation: MisaAnimation.auto,
                ),
                const SizedBox(width: 10),
              ] else ...[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: palette.accent.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    meta.icon,
                    size: 22,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.wrappedSummaryTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${meta.label} · ${_formatDateRange(stats, locale.toLanguageTag())}',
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
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.75,
            children: [
              _MiniStatBox(
                label: l10n.wrappedTasksCompleted,
                value: '${stats.completedTasks}',
              ),
              _MiniStatBox(
                label: l10n.wrappedFocusTime,
                value: _formatFocusDuration(stats.focusMinutes, isIndonesian),
              ),
              _MiniStatBox(
                label: l10n.wrappedHabitsTitle,
                value: '$habitPct%',
              ),
              _MiniStatBox(
                label: l10n.wrappedJournalEntries,
                value: '${stats.journalEntries}',
              ),
            ],
          ),
          if (compact) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _copySummary(stats),
              icon: const Icon(LucideIcons.copy, size: 18),
              label: Text(l10n.wrappedCopySummary),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Supporting Widgets
// ---------------------------------------------------------------------------

class _WrappedHeaderControls extends StatelessWidget {
  const _WrappedHeaderControls({
    required this.period,
    required this.rangeLabel,
    required this.canGoNext,
    required this.onSelectPeriod,
    required this.onPrevious,
    required this.onNext,
  });

  final WrappedPeriod period;
  final String rangeLabel;
  final bool canGoNext;
  final ValueChanged<WrappedPeriod> onSelectPeriod;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        children: [
          SegmentedButton<WrappedPeriod>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: WrappedPeriod.weekly,
                label: Text(l10n.wrappedWeekly),
              ),
              ButtonSegment(
                value: WrappedPeriod.monthly,
                label: Text(l10n.wrappedMonthly),
              ),
            ],
            selected: {period},
            onSelectionChanged: (values) => onSelectPeriod(values.first),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onPrevious,
                icon: const Icon(LucideIcons.chevronLeft),
              ),
              Flexible(
                child: Text(
                  rangeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: canGoNext ? onNext : null,
                icon: const Icon(LucideIcons.chevronRight),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SlideCard extends StatelessWidget {
  const _SlideCard({
    required this.child,
    required this.accentTint,
    this.compact = false,
  });

  final Widget child;
  final Color accentTint;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    final inner = Padding(
      padding: EdgeInsets.all(compact ? 18 : 22),
      child: child,
    );

    return Container(
      decoration: shape.cardDecoration(palette),
      clipBehavior: Clip.antiAlias,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentTint.withValues(alpha: palette.isDark ? 0.16 : 0.08),
              Colors.transparent,
            ],
          ),
        ),
        child: compact
            ? inner
            : LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: inner,
                  ),
                ),
              ),
      ),
    );
  }
}

class _SlideHeader extends StatelessWidget {
  const _SlideHeader({
    required this.icon,
    required this.title,
  });

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: palette.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 20, color: palette.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroMetricTile extends StatelessWidget {
  const _HeroMetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtext,
    this.positive = false,
    this.negative = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String subtext;
  final bool positive;
  final bool negative;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final trendColor = positive
        ? palette.success
        : negative
            ? palette.danger
            : palette.textMuted;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: palette.isDark ? 0.72 : 0.90),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      child: Row(
        children: [
          Icon(icon, size: 28, color: palette.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                Text(
                  subtext,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: trendColor,
                    fontWeight: FontWeight.w600,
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

class _PillStat extends StatelessWidget {
  const _PillStat({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: palette.accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: palette.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStatBox extends StatelessWidget {
  const _MiniStatBox({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: palette.isDark ? 0.72 : 0.90),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              color: palette.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitBreakdownRow extends StatelessWidget {
  const _HabitBreakdownRow({required this.item});

  final WrappedHabitHighlight item;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final pct = (item.completionRate * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.habit.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
            ),
            Text(
              '${item.completedCount}/${item.scheduledCount} ($pct%)',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: palette.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: item.completionRate,
            minHeight: 7,
            backgroundColor: palette.hairline,
            valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
          ),
        ),
      ],
    );
  }
}

class _WeeklyActivityBars extends StatelessWidget {
  const _WeeklyActivityBars({
    required this.days,
    required this.maxScore,
    required this.localeTag,
  });

  final List<WrappedDailyPoint> days;
  final int maxScore;
  final String localeTag;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: days.map((day) {
          final ratio = day.activityScore / maxScore;
          final barHeight = day.hasActivity ? math.max(14.0, ratio * 108) : 6.0;
          final dayLabel = DateFormat('E', localeTag).format(day.date);

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: 24,
                  height: barHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: day.hasActivity
                        ? palette.accent.withValues(
                            alpha: 0.45 + (0.55 * ratio.clamp(0.0, 1.0)),
                          )
                        : palette.hairline,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  dayLabel.substring(0, math.min(3, dayLabel.length)),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: day.hasActivity
                        ? palette.textPrimary
                        : palette.textMuted,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _MonthlyActivityGrid extends StatelessWidget {
  const _MonthlyActivityGrid({
    required this.days,
    required this.maxScore,
  });

  final List<WrappedDailyPoint> days;
  final int maxScore;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (days.isEmpty) return const SizedBox.shrink();

    final leadingBlanks = days.first.date.weekday - DateTime.monday;
    final cells = <Widget>[
      for (var i = 0; i < leadingBlanks; i++) const SizedBox.shrink(),
      for (final day in days)
        Builder(
          builder: (context) {
            final ratio = (day.activityScore / maxScore).clamp(0.0, 1.0);
            final bg = day.hasActivity
                ? palette.accent.withValues(alpha: 0.25 + (0.75 * ratio))
                : palette.hairline.withValues(alpha: 0.65);
            final fg = day.hasActivity && ratio > 0.55
                ? palette.onAccent
                : palette.textPrimary;
            return DecoratedBox(
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  '${day.date.day}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        day.hasActivity ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
            );
          },
        ),
    ];

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 6,
      crossAxisSpacing: 6,
      childAspectRatio: 1.05,
      children: cells,
    );
  }
}

class _EmptyWrappedView extends StatelessWidget {
  const _EmptyWrappedView({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (context.shape.showsMisa)
              const MisaMascot(
                size: 108,
                pose: MisaPose.sitting,
                expression: MisaExpression.thinking,
                animation: MisaAnimation.sway,
              )
            else
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.sparkles,
                  size: 26,
                  color: palette.accent,
                ),
              ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
