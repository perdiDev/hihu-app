import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import '../utils/date_format_cache.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../models/focus_session_model.dart';
import '../providers/focus_controller.dart';
import '../providers/tasks_controller.dart';
import '../services/break_game_score_service.dart';
import '../services/focus_shield_service.dart';
import '../services/haptic_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/coach_insight_card.dart';
import '../widgets/dino_character_art.dart';
import '../widgets/focus_shield_sheet.dart';
import '../widgets/misa_mascot.dart';
import 'dino_jump_game_screen.dart';
import 'game_2048_screen.dart';
import 'whack_meteor_game_screen.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  static Future<void> open(
    BuildContext context, {
    String? taskId,
    String? taskTitle,
    String? habitId,
    String? habitTitle,
    int? durationMinutes,
  }) async {
    final focus = context.read<FocusController>();
    final uid = context.read<TasksController>().currentUserId;
    await focus.initializeIfNeeded(userId: uid);
    if (habitId != null && habitTitle != null) {
      focus.attachHabit(
        id: habitId,
        title: habitTitle,
        durationMinutes: durationMinutes,
      );
    } else if (taskId != null && taskTitle != null) {
      focus.attachTask(id: taskId, title: taskTitle);
    }
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: 'focus_timer'),
        builder: (_) => const FocusScreen(),
      ),
    );
  }

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with WidgetsBindingObserver {
  bool _showFocusMinutesChart = true;
  bool _mascotOnRight = false;
  int _dinoJumpBest = 0;
  int _whackMeteorBest = 0;
  int _game2048Best = 0;
  FocusController? _focusController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadBreakGameBests();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uid = context.read<TasksController>().currentUserId;
      final focus = context.read<FocusController>();
      _focusController = focus;
      focus.addListener(_onFocusControllerChanged);
      focus.initializeIfNeeded(userId: uid);
      _onFocusControllerChanged();
    });
  }

  void _onFocusControllerChanged() {
    if (!mounted) return;
    final focus = _focusController;
    if (focus == null) return;
    final msg = focus.lastCompletedMessage;
    if (msg != null) {
      focus.consumeCompletedMessage();
      AppFeedback.showSuccess(context, msg);
    }
  }

  Future<void> _loadBreakGameBests() async {
    final dino = await BreakGameScoreService.getDinoJumpBest();
    final meteor = await BreakGameScoreService.getWhackMeteorBest();
    final best2048 = await BreakGameScoreService.get2048Best();
    if (!mounted) return;
    setState(() {
      _dinoJumpBest = dino;
      _whackMeteorBest = meteor;
      _game2048Best = best2048;
    });
  }

  Future<void> _openDinoJump() async {
    await DinoJumpGameScreen.open(context);
    await _loadBreakGameBests();
  }

  Future<void> _openWhackMeteor() async {
    await WhackMeteorGameScreen.open(context);
    await _loadBreakGameBests();
  }

  Future<void> _openGame2048() async {
    await Game2048Screen.open(context);
    await _loadBreakGameBests();
  }

  @override
  void dispose() {
    _focusController?.removeListener(_onFocusControllerChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final focus = context.read<FocusController>();
      focus.refreshShieldState();
      focus.syncWithClock();
    }
  }

  Widget _buildFocusMascot(FocusController focus) {
    final bool isBreak = focus.mode != FocusTimerMode.focus;
    final (MisaExpression expression, MisaAnimation animation) = isBreak
        ? (MisaExpression.happy, MisaAnimation.breathe)
        : focus.isRunning
            ? (MisaExpression.daydreaming, MisaAnimation.float)
            : focus.progress > 0
                ? (MisaExpression.sulking, MisaAnimation.droop)
                : focus.completedPomodorosInCycle > 0
                    ? (MisaExpression.celebrating, MisaAnimation.jump)
                    : (MisaExpression.happy, MisaAnimation.idle);
    return MisaMascot(
      size: 56,
      pose: MisaPose.standing,
      expression: expression,
      animation: animation,
      onTap: () => setState(() => _mascotOnRight = !_mascotOnRight),
    );
  }

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String _modeLabel(AppLocalizations l10n, FocusTimerMode mode) => switch (mode) {
    FocusTimerMode.focus => l10n.focusModeFocus,
    FocusTimerMode.shortBreak => l10n.focusModeShortBreak,
    FocusTimerMode.longBreak => l10n.focusModeLongBreak,
  };

  Future<void> _pickTask(FocusController focus) async {
    final l10n = AppLocalizations.of(context);
    final tasks = context
        .read<TasksController>()
        .allTasks
        .where((t) => !t.isCompleted)
        .toList();

    final palette = context.palette;
    final shape = context.shape;
    final selected = await showModalBottomSheet<String?>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: palette.hairline,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                l10n.focusPickTaskTitle,
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
              ),
              const SizedBox(height: 12),
              if (tasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Center(
                    child: Text(
                      l10n.focusNoActiveTasks,
                      style: TextStyle(color: palette.textMuted),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: tasks.length,
                    itemBuilder: (_, i) {
                      final t = tasks[i];
                      final isSelected = t.id == focus.activeTaskId;
                      return ListTile(
                        dense: true,
                        shape: shape.outlinedBorder(
                          shape.cardRadius.clamp(4, 14),
                        ),
                        selected: isSelected,
                        leading: Icon(
                          isSelected
                              ? LucideIcons.circleCheck
                              : LucideIcons.circle,
                          color: isSelected
                              ? palette.accent
                              : palette.textMuted,
                          size: 20,
                        ),
                        title: Text(
                          t.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: palette.textPrimary),
                        ),
                        onTap: () => Navigator.of(ctx).pop(t.id),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );

    if (selected == null) return;
    final match = tasks.where((t) => t.id == selected).firstOrNull;
    if (match != null) {
      focus.attachTask(id: match.id, title: match.title);
    }
  }

  Future<void> _showDurationDialog(FocusController focus) async {
    final l10n = AppLocalizations.of(context);
    int focusMin = focus.durationFor(FocusTimerMode.focus);
    int shortMin = focus.durationFor(FocusTimerMode.shortBreak);
    int longMin = focus.durationFor(FocusTimerMode.longBreak);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(l10n.focusDurationDialogTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _DurationSliderRow(
                label: l10n.focusModeFocus,
                value: focusMin,
                min: 5,
                max: 60,
                onChanged: (v) => setDialogState(() => focusMin = v),
              ),
              _DurationSliderRow(
                label: l10n.focusModeShortBreak,
                value: shortMin,
                min: 1,
                max: 20,
                onChanged: (v) => setDialogState(() => shortMin = v),
              ),
              _DurationSliderRow(
                label: l10n.focusModeLongBreak,
                value: longMin,
                min: 5,
                max: 45,
                onChanged: (v) => setDialogState(() => longMin = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () {
                focus.setDurationMinutes(FocusTimerMode.focus, focusMin);
                focus.setDurationMinutes(FocusTimerMode.shortBreak, shortMin);
                focus.setDurationMinutes(FocusTimerMode.longBreak, longMin);
                Navigator.of(ctx).pop();
              },
              child: Text(l10n.commonSave),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Consumer<FocusController>(
      builder: (context, focus, _) {
        final stats = focus.stats;

        return Scaffold(
          backgroundColor: palette.canvas,
          appBar: AppBar(
            title: Text(l10n.focusTitle),
            actions: [
              IconButton(
                tooltip: l10n.focusDurationTooltip,
                icon: const Icon(LucideIcons.slidersHorizontal),
                onPressed: () => _showDurationDialog(focus),
              ),
            ],
          ),
          body: RefreshIndicator(
            onRefresh: focus.refreshStats,
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                MediaQuery.paddingOf(context).bottom + 32,
              ),
              children: [
                // Mode switcher
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: shape.cardDecoration(palette, showShadow: false),
                  child: Row(
                    children: FocusTimerMode.values.map((m) {
                      final selected = focus.mode == m;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => focus.setMode(m),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: selected
                                  ? palette.accent
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              _modeLabel(l10n, m),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? palette.onAccent
                                    : palette.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Timer card
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 24,
                  ),
                  decoration: shape.cardDecoration(palette),
                  child: Column(
                    children: [
                      // Linked task chip
                      InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _pickTask(focus),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: palette.surfaceSubtle,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: palette.hairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                focus.activeTaskTitle != null
                                    ? LucideIcons.circleCheck
                                    : LucideIcons.listPlus,
                                size: 15,
                                color: palette.accent,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  focus.activeTaskTitle ?? l10n.focusLinkTask,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: palette.textPrimary,
                                  ),
                                ),
                              ),
                              if (focus.activeTaskTitle != null) ...[
                                const SizedBox(width: 4),
                                GestureDetector(
                                  onTap: focus.detachTask,
                                  child: Icon(
                                    LucideIcons.x,
                                    size: 14,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Circular timer ring with optional peeking Misa companion
                      SizedBox(
                        width: 210,
                        height: 210,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            if (context.shape.showsMisa)
                              AnimatedPositioned(
                                duration: const Duration(milliseconds: 380),
                                curve: Curves.easeOutCubic,
                                top: -6,
                                left: _mascotOnRight ? 154 : 0,
                                child: AnimatedRotation(
                                  duration: const Duration(milliseconds: 380),
                                  curve: Curves.easeOutCubic,
                                  turns: _mascotOnRight ? 0.08 : -0.08,
                                  child: _buildFocusMascot(focus),
                                ),
                              ),
                            Positioned.fill(
                              child: CustomPaint(
                                painter: _TimerRingPainter(
                                  progress: focus.progress,
                                  trackColor: palette.surfaceSubtle,
                                  progressColor: focus.mode == FocusTimerMode.focus
                                      ? palette.accent
                                      : const Color(0xFF10B981),
                                ),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        _formatClock(focus.remainingSeconds),
                                        style: TextStyle(
                                          fontSize: 44,
                                          fontWeight: FontWeight.w700,
                                          color: palette.textPrimary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                          letterSpacing: -1,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _modeLabel(l10n, focus.mode),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: palette.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Pomodoro cycle dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(4, (i) {
                          final filled = i < focus.completedPomodorosInCycle;
                          return Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: filled
                                  ? palette.accent
                                  : palette.surfaceSubtle,
                              border: Border.all(
                                color: filled
                                    ? palette.accent
                                    : palette.hairline,
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 22),

                      // Controls
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton.filledTonal(
                            tooltip: l10n.focusResetTooltip,
                            onPressed: focus.reset,
                            icon: const Icon(LucideIcons.rotateCcw),
                          ),
                          const SizedBox(width: 16),
                          SizedBox(
                            height: 54,
                            child: FilledButton.icon(
                              onPressed: focus.startOrPause,
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.accent,
                                foregroundColor: palette.onAccent,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 28,
                                ),
                              ),
                              icon: Icon(
                                focus.isRunning
                                    ? LucideIcons.pause
                                    : LucideIcons.play,
                                size: 26,
                              ),
                              label: Text(
                                focus.isRunning
                                    ? l10n.focusPause
                                    : l10n.focusStart,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          IconButton.filledTonal(
                            tooltip: l10n.focusSkipTooltip,
                            onPressed: focus.skip,
                            icon: const Icon(LucideIcons.skipForward),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),

                if (focus.mode != FocusTimerMode.focus) ...[
                  _BreakMiniGamesCard(
                    isLongBreak: focus.mode == FocusTimerMode.longBreak,
                    dinoJumpBest: _dinoJumpBest,
                    whackMeteorBest: _whackMeteorBest,
                    game2048Best: _game2048Best,
                    onOpenDinoJump: _openDinoJump,
                    onOpenWhackMeteor: _openWhackMeteor,
                    onOpenGame2048: _openGame2048,
                  ),
                  const SizedBox(height: 14),
                ],

                // Focus Shield status card
                _FocusShieldCard(
                  focus: focus,
                  l10n: l10n,
                  onTap: () => FocusShieldSheet.show(context),
                ),

                const SizedBox(height: 10),

                // Auto-start break toggle
                Container(
                  decoration: shape.cardDecoration(palette),
                  child: Material(
                    color: Colors.transparent,
                    shape: shape.outlinedBorder(shape.cardRadius),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile.adaptive(
                      value: focus.autoStartBreak,
                      onChanged: focus.setAutoStartBreak,
                      title: Text(
                        l10n.focusAutoStartBreakTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        l10n.focusAutoStartBreakSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),

                if (focus.activeTaskId != null &&
                    focus.mode != FocusTimerMode.focus) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final tasksCtrl = context.read<TasksController>();
                        final target = tasksCtrl.allTasks
                            .where((t) => t.id == focus.activeTaskId)
                            .firstOrNull;
                        if (target != null && !target.isCompleted) {
                          HapticService.completion();
                          await tasksCtrl.toggleTaskCompletion(target);
                        }
                        focus.detachTask();
                        if (!context.mounted) return;
                        AppFeedback.showSuccess(
                          context,
                          l10n.focusTaskCompletedToast,
                        );
                      },
                      icon: const Icon(LucideIcons.circleCheck, size: 18),
                      label: Text(l10n.focusCompleteLinkedTask),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Stats & Streak header
                Text(
                  l10n.focusStatsHeader,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                ),
                const SizedBox(height: 12),

                // Streak row
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.flame,
                        iconColor: const Color(0xFFF97316),
                        value: l10n.focusDaysValue(stats.currentStreakDays),
                        label: l10n.focusCurrentStreak,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.trophy,
                        iconColor: const Color(0xFFEAB308),
                        value: l10n.focusDaysValue(stats.bestStreakDays),
                        label: l10n.focusBestStreak,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Today row
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.timer,
                        iconColor: palette.accent,
                        value: l10n.focusMinutesShort(stats.todayFocusMinutes),
                        label: l10n.focusTodayMinutes,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatCard(
                        icon: LucideIcons.circleCheck,
                        iconColor: const Color(0xFF10B981),
                        value: l10n.focusTasksShort(stats.todayCompletedTasks),
                        label: l10n.focusCompletedToday,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // 7-day activity chart
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: shape.cardDecoration(palette),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.focusLast7Days,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                          ),
                          _ChartToggleChip(
                            label: l10n.focusChartFocus,
                            selected: _showFocusMinutesChart,
                            onTap: () =>
                                setState(() => _showFocusMinutesChart = true),
                          ),
                          const SizedBox(width: 6),
                          _ChartToggleChip(
                            label: l10n.focusChartTask,
                            selected: !_showFocusMinutesChart,
                            onTap: () =>
                                setState(() => _showFocusMinutesChart = false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _showFocusMinutesChart
                            ? l10n.focusWeekMinutesTotal(stats.weekFocusMinutes)
                            : l10n.focusWeekTasksTotal(stats.weekCompletedTasks),
                        style: TextStyle(
                          fontSize: 12,
                          color: palette.textMuted,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _WeeklyBarChart(
                        points: stats.last7Days,
                        showFocusMinutes: _showFocusMinutesChart,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                FocusCoachCard(
                  report: focus.coachReport,
                  onApplyDuration: (minutes) {
                    focus.setDurationMinutes(FocusTimerMode.focus, minutes);
                    AppFeedback.showSuccess(
                      context,
                      l10n.coachFocusAppliedSnackbar(minutes),
                    );
                  },
                ),

                // Recent sessions
                if (stats.recentSessions.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    l10n.focusRecentSessions,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                  ),
                  const SizedBox(height: 8),
                  for (final s in stats.recentSessions.take(5))
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      decoration: shape.cardDecoration(
                        palette,
                        showShadow: false,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            LucideIcons.timer,
                            size: 18,
                            color: palette.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.taskTitle ?? l10n.focusFreeSession,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: palette.textPrimary,
                                  ),
                                ),
                                Text(
                                  DateFormatCache.format(
                                    'd MMM · HH:mm',
                                    s.completedAt,
                                  ),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: palette.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            l10n.focusMinutesShort(s.durationMinutes),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TimerRingPainter extends CustomPainter {
  const _TimerRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 10.0;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);
    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    if (sweep > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_TimerRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: shape.cardDecoration(palette),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: shape.borderRadiusOf(
                shape.chipRadius.clamp(2, 12),
              ),
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: palette.textMuted,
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

class _ChartToggleChip extends StatelessWidget {
  const _ChartToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: selected ? palette.accent : palette.surfaceSubtle,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: selected ? palette.onAccent : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({
    required this.points,
    required this.showFocusMinutes,
  });

  final List<DailyProductivityPoint> points;
  final bool showFocusMinutes;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (points.isEmpty) {
      return SizedBox(
        height: 110,
        child: Center(
          child: Text(
            AppLocalizations.of(context).focusNoWeekData,
            style: TextStyle(color: palette.textMuted, fontSize: 12.5),
          ),
        ),
      );
    }

    final maxValue = points.fold<int>(
      1,
      (prev, p) {
        final v = showFocusMinutes ? p.focusMinutes : p.completedTasks;
        return v > prev ? v : prev;
      },
    );
    final today = DateTime.now();

    return SizedBox(
      height: 124,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: points.map((p) {
          final value = showFocusMinutes ? p.focusMinutes : p.completedTasks;
          final ratio = value / maxValue;
          final isToday = p.date.year == today.year &&
              p.date.month == today.month &&
              p.date.day == today.day;

          return Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(
                  value > 0 ? '$value' : '',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: palette.textMuted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: 22,
                  height: math.max(6, ratio * 74),
                  decoration: BoxDecoration(
                    color: value == 0
                        ? palette.surfaceSubtle
                        : isToday
                            ? palette.accent
                            : palette.accent.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  DateFormatCache.format('E', p.date).substring(0, 2),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
                    color: isToday ? palette.textPrimary : palette.textMuted,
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

class _DurationSliderRow extends StatelessWidget {
  const _DurationSliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(AppLocalizations.of(context).focusMinutesShort(value)),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          onChanged: (v) => onChanged(v.round()),
        ),
      ],
    );
  }
}

class _FocusShieldCard extends StatelessWidget {
  const _FocusShieldCard({
    required this.focus,
    required this.l10n,
    required this.onTap,
  });

  final FocusController focus;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final config = focus.shieldConfig;
    final perms = focus.shieldPermissions;
    final isEnforced = focus.isShieldEnforcedNow;

    final String subtitle;
    final Color iconColor;
    if (!config.enabled) {
      subtitle = l10n.focusShieldSubtitleOff;
      iconColor = palette.textMuted;
    } else if (!perms.allGranted) {
      subtitle = l10n.focusShieldSubtitleNeedsPermission;
      iconColor = const Color(0xFFF59E0B);
    } else if (isEnforced) {
      subtitle = l10n.focusShieldSubtitleActive;
      iconColor = const Color(0xFF10B981);
    } else if (config.mode == FocusShieldMode.whitelist) {
      subtitle = l10n.focusShieldSubtitleReadyWhitelist(config.packages.length);
      iconColor = palette.accent;
    } else {
      subtitle = l10n.focusShieldSubtitleReadyBlacklist(config.packages.length);
      iconColor = palette.accent;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: shape.borderRadiusOf(shape.cardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: shape.cardDecoration(palette),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: shape.borderRadiusOf(
                    shape.chipRadius.clamp(4, 12),
                  ),
                ),
                child: Icon(
                  isEnforced
                      ? LucideIcons.shieldCheck
                      : LucideIcons.shield,
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.focusShieldTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                LucideIcons.chevronRight,
                color: palette.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BreakMiniGamesCard extends StatelessWidget {
  const _BreakMiniGamesCard({
    required this.isLongBreak,
    required this.dinoJumpBest,
    required this.whackMeteorBest,
    required this.game2048Best,
    required this.onOpenDinoJump,
    required this.onOpenWhackMeteor,
    required this.onOpenGame2048,
  });

  final bool isLongBreak;
  final int dinoJumpBest;
  final int whackMeteorBest;
  final int game2048Best;
  final VoidCallback onOpenDinoJump;
  final VoidCallback onOpenWhackMeteor;
  final VoidCallback onOpenGame2048;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  LucideIcons.gamepad2,
                  size: 19,
                  color: Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.breakGamesSectionTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.breakGamesSectionSubtitle,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isLongBreak) ...[
            _FeaturedGameTile(
              title: l10n.breakGame2048Title,
              subtitle: l10n.breakGame2048Subtitle,
              bestScore: game2048Best,
              accentColor: const Color(0xFF6366F1),
              onTap: onOpenGame2048,
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              Expanded(
                child: _MiniGameTile(
                  title: l10n.breakGameDinoJumpTitle,
                  subtitle: l10n.breakGameDinoJumpSubtitle,
                  bestScore: dinoJumpBest,
                  accentColor: const Color(0xFF10B981),
                  leading: const DinoCharacterArt(
                    size: 36,
                    expression: DinoExpression.playful,
                  ),
                  onTap: onOpenDinoJump,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniGameTile(
                  title: l10n.breakGameWhackMeteorTitle,
                  subtitle: l10n.breakGameWhackMeteorSubtitle,
                  bestScore: whackMeteorBest,
                  accentColor: const Color(0xFFF97316),
                  leading: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF97316).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      LucideIcons.flame,
                      size: 20,
                      color: Color(0xFFF97316),
                    ),
                  ),
                  onTap: onOpenWhackMeteor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FeaturedGameTile extends StatelessWidget {
  const _FeaturedGameTile({
    required this.title,
    required this.subtitle,
    required this.bestScore,
    required this.accentColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int bestScore;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Material(
      color: accentColor.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.28)),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: const Text(
                  '2048',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            l10n.breakGameBestBadge(bestScore),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: accentColor,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                LucideIcons.circlePlay,
                color: accentColor,
                size: 28,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniGameTile extends StatelessWidget {
  const _MiniGameTile({
    required this.title,
    required this.subtitle,
    required this.bestScore,
    required this.accentColor,
    required this.leading,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final int bestScore;
  final Color accentColor;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

    return Material(
      color: palette.surfaceSubtle,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.hairline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  leading,
                  const Spacer(),
                  Icon(
                    LucideIcons.circlePlay,
                    color: accentColor,
                    size: 24,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: palette.textMuted,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  l10n.breakGameBestBadge(bestScore),
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
