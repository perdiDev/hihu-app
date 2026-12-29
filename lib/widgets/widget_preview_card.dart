import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../models/note_model.dart';
import '../models/task_item_model.dart';
import '../models/task_priority.dart';
import '../models/widget_config.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
import '../services/widget_bridge_service.dart';
import '../theme/app_theme.dart';
import 'widget_theme_mascot.dart';

/// Live in-app preview of all Android Home Screen Widget types.
class WidgetPreviewCard extends StatelessWidget {
  const WidgetPreviewCard({
    super.key,
    required this.listTitle,
    required this.tasks,
    required this.config,
    this.kind = WidgetKind.taskList,
    this.focusListTitle,
    this.focusTask,
    this.focusQueueCount = 0,
    this.quietFocusEntry,
    this.quietFocusCategoryTitle,
    this.notes = const [],
    this.habitsController,
    this.focusController,
  });

  final String listTitle;
  final List<TaskItemModel> tasks;
  final WidgetConfig config;
  final WidgetKind kind;
  final String? focusListTitle;
  final TaskItemModel? focusTask;
  final int focusQueueCount;
  final ({TaskItemModel task, String categoryTitle})? quietFocusEntry;
  final String? quietFocusCategoryTitle;
  final List<NoteModel> notes;
  final HabitsController? habitsController;
  final FocusController? focusController;

  @override
  Widget build(BuildContext context) {
    final systemIsDark =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final isDark = config.resolveIsDark(systemIsDark);

    final frameBorder = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.black.withValues(alpha: 0.08);

    final bgGradient = isDark
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1D26),
              Color(0xFF12141A),
              Color(0xFF181622),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFE7E8EC),
              Color(0xFFEEECE5),
              Color(0xFFE2E6EC),
            ],
          );

    final dotColor = isDark
        ? Colors.white.withValues(alpha: 0.11)
        : Colors.black.withValues(alpha: 0.10);

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          gradient: bgGradient,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: frameBorder),
        ),
        child: CustomPaint(
          painter: _DotGridPainter(color: dotColor),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              child: KeyedSubtree(
                key: ValueKey(kind),
                child: WidgetPreviewSurface(
                  kind: kind,
                  listTitle: listTitle,
                  tasks: tasks,
                  config: config,
                  focusListTitle: focusListTitle,
                  focusTask: focusTask,
                  focusQueueCount: focusQueueCount,
                  quietFocusEntry: quietFocusEntry,
                  quietFocusCategoryTitle: quietFocusCategoryTitle,
                  notes: notes,
                  habitsController: habitsController,
                  focusController: focusController,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the bare home-screen widget card without an outer preview frame.
/// Reused by both the full-size customizer preview and gallery grid thumbnails.
class WidgetPreviewSurface extends StatelessWidget {
  const WidgetPreviewSurface({
    super.key,
    required this.listTitle,
    required this.tasks,
    required this.config,
    this.kind = WidgetKind.taskList,
    this.focusListTitle,
    this.focusTask,
    this.focusQueueCount = 0,
    this.quietFocusEntry,
    this.quietFocusCategoryTitle,
    this.notes = const [],
    this.habitsController,
    this.focusController,
  });

  final String listTitle;
  final List<TaskItemModel> tasks;
  final WidgetConfig config;
  final WidgetKind kind;
  final String? focusListTitle;
  final TaskItemModel? focusTask;
  final int focusQueueCount;
  final ({TaskItemModel task, String categoryTitle})? quietFocusEntry;
  final String? quietFocusCategoryTitle;
  final List<NoteModel> notes;
  final HabitsController? habitsController;
  final FocusController? focusController;

  @override
  Widget build(BuildContext context) {
    final systemIsDark =
        MediaQuery.of(context).platformBrightness == Brightness.dark;
    final isDark = config.resolveIsDark(systemIsDark);

    final style = _PreviewStyle(
      isDark: isDark,
      config: config,
      cardRadius: context.shape.cardRadius,
    );

    final preset = context.shape.preset;
    final widgetSurface = switch (kind) {
      WidgetKind.taskList => _TaskListPreview(
          listTitle: listTitle,
          tasks: tasks,
          style: style,
        ),
      WidgetKind.focusTask => _FocusPinPreview(
          task: focusTask,
          queueCount: focusQueueCount,
          style: style,
        ),
      WidgetKind.quietFocus => _QuietFocusPreview(
          entry: quietFocusEntry,
          categoryTitle: quietFocusCategoryTitle ?? listTitle,
          style: style,
        ),
      WidgetKind.todayDue => _TodayDuePreview(
          tasks: tasks,
          style: style,
        ),
      WidgetKind.progressSummary => _ProgressPreview(
          listTitle: listTitle,
          tasks: tasks,
          style: style,
        ),
      WidgetKind.quickCapture => _QuickCapturePreview(
          listTitle: listTitle,
          style: style,
        ),
      WidgetKind.calendar => _CalendarWidgetPreview(
          style: style,
        ),
      WidgetKind.notes => _NotesWidgetPreview(
          notes: notes,
          style: style,
        ),
      WidgetKind.timeDate => _TimeDatePreview(style: style),
      WidgetKind.timeNow => _TimeNowPreview(style: style),
      WidgetKind.timeDateSquare => _TimeDateSquarePreview(style: style),
      WidgetKind.timeNowSquare => _TimeNowSquarePreview(style: style),
      WidgetKind.music => _MusicPreview(style: style),
      WidgetKind.musicSquare => _MusicSquarePreview(style: style),
      WidgetKind.habits => _HabitsPreview(
          habitsController: habitsController,
          style: style,
        ),
      WidgetKind.habitStreak => _HabitStreakPreview(
          habitsController: habitsController,
          style: style,
        ),
      WidgetKind.focusTimer => _FocusTimerPreview(
          focusController: focusController,
          style: style,
        ),
      WidgetKind.dailyBrief => _DailyBriefPreview(
          tasks: tasks,
          habitsController: habitsController,
          focusController: focusController,
          style: style,
        ),
      WidgetKind.quickActions => _QuickActionsPreview(style: style),
    };

    final showDefaultMascot = context.shape.showDefaultMascot;
    if (!themeHasWidgetMascot(preset, showDefaultMascot: showDefaultMascot)) {
      return widgetSurface;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(
        kind == WidgetKind.focusTask
            ? 22
            : kind == WidgetKind.quietFocus
                ? style.cardRadius
                : 18,
      ),
      child: Stack(
        children: [
          widgetSurface,
          Positioned.fill(
            child: WidgetThemeMascotOverlay(
              preset: preset,
              kind: kind,
              accentColor: style.accent,
              isDark: isDark,
              showDefaultMascot: showDefaultMascot,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewStyle {
  _PreviewStyle({
    required this.isDark,
    required this.config,
    this.cardRadius = 18,
  });

  final bool isDark;
  final WidgetConfig config;
  final double cardRadius;

  Color get bgBase =>
      config.customBackgroundColor ??
      (isDark ? const Color(0xFF16181D) : const Color(0xFFFFFFFF));
  Color get bgColor =>
      bgBase.withValues(alpha: config.backgroundOpacity.clamp(0.0, 1.0));
  Color get textPrimary =>
      isDark ? const Color(0xFFF2F2F0) : const Color(0xFF151514);
  Color get textSecondary =>
      isDark ? const Color(0xFF9EA3AE) : const Color(0xFF5E5D58);
  Color get textMuted =>
      isDark ? const Color(0xFF6B707B) : const Color(0xFF8C8A83);
  Color get dividerColor => isDark
      ? Colors.white.withValues(alpha: 0.10)
      : Colors.black.withValues(alpha: 0.08);
  Color get accent => config.accentColor;
  Color get accentOnFill =>
      accent.computeLuminance() > 0.56 ? const Color(0xFF151514) : Colors.white;

  BoxDecoration cardDecoration({Color? overrideBg, Color? overrideBorder}) {
    final opacity = config.backgroundOpacity.clamp(0.0, 1.0);
    return BoxDecoration(
      color: overrideBg ?? bgColor,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: overrideBorder ?? dividerColor,
        width: overrideBorder != null ? 1.8 : 1.0,
      ),
      boxShadow: opacity > 0.08
          ? [
              BoxShadow(
                color: Colors.black
                    .withValues(alpha: (isDark ? 0.35 : 0.08) * opacity),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ]
          : null,
    );
  }
}

class _TaskListPreview extends StatelessWidget {
  const _TaskListPreview({
    required this.listTitle,
    required this.tasks,
    required this.style,
  });

  final String listTitle;
  final List<TaskItemModel> tasks;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final cfg = style.config;
    final visibleTasks = (cfg.showCompleted
            ? tasks
            : tasks.where((t) => !t.isCompleted).toList())
        .take(cfg.compactMode ? 5 : 4)
        .toList();

    final displayTasks = visibleTasks.isNotEmpty
        ? visibleTasks
        : const [
            TaskItemModel(
              id: 'preview_1',
              taskListId: 'preview',
              title: 'Review sprint backlog',
              priority: TaskPriority.high,
            ),
            TaskItemModel(
              id: 'preview_2',
              taskListId: 'preview',
              title: 'Pay electricity bill',
              priority: TaskPriority.medium,
            ),
            TaskItemModel(
              id: 'preview_3',
              taskListId: 'preview',
              title: 'Buy coffee beans',
              priority: TaskPriority.low,
            ),
          ];

    return Container(
      decoration: style.cardDecoration(),
      padding: EdgeInsets.all(cfg.compactMode ? 12 : 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: style.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  listTitle,
                  style: TextStyle(
                    color: style.textPrimary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    fontSize: cfg.compactMode ? 14 : 16,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Icon(Icons.sync_rounded, size: 15, color: style.textMuted),
              const SizedBox(width: 8),
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: style.accent,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: 15,
                  color: style.accentOnFill,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: style.dividerColor),
          const SizedBox(height: 6),
          for (final task in displayTasks) _TaskRow(task: task, style: style),
        ],
      ),
    );
  }
}

class _FocusPinPreview extends StatefulWidget {
  const _FocusPinPreview({
    required this.task,
    required this.queueCount,
    required this.style,
  });

  final TaskItemModel? task;
  final int queueCount;
  final _PreviewStyle style;

  @override
  State<_FocusPinPreview> createState() => _FocusPinPreviewState();
}

class _FocusPinPreviewState extends State<_FocusPinPreview> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  static const _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatShortDate(DateTime date) {
    final month = _monthNames[date.month - 1];
    return date.year == _now.year
        ? '${date.day} $month'
        : '${date.day} $month ${date.year}';
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.abs();
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    if (hours > 0) {
      return '$hours:$mm:$ss';
    }
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final queueCount = widget.queueCount;
    final style = widget.style;

    final activeTask = task ??
        TaskItemModel(
          id: 'focus_sample',
          taskListId: 'sample',
          title: 'Absen maganghub',
          priority: TaskPriority.high,
          due: DateTime(_now.year, _now.month, _now.day),
          dueTime: '12:30',
          isStarred: false,
          remindBeforeMinutes: 60,
        );
    final isSample = task == null;
    final shownQueueCount = isSample ? 3 : queueCount;
    final isUrgent = !activeTask.isCompleted && activeTask.isOverdue;
    final isCountdownActive = !isUrgent && activeTask.isInsideReminderWindow(_now);

    final focusBase = isUrgent
        ? (style.isDark ? const Color(0xFF2A0C10) : const Color(0xFFFEE2E2))
        : isCountdownActive
            ? (style.isDark ? const Color(0xFF2D1B06) : const Color(0xFFFEF3C7))
            : (style.config.customBackgroundColor ??
                (style.isDark
                    ? const Color(0xFF111318)
                    : const Color(0xFFF6F5F0)));
    final minAlpha = isUrgent
        ? 0.78
        : isCountdownActive
            ? 0.75
            : 0.0;
    final cardAlpha = style.config.backgroundOpacity.clamp(minAlpha, 1.0);
    final cardBg = focusBase.withValues(alpha: cardAlpha);

    final cardBorder = isUrgent
        ? const Color(0xFFEF4444)
        : isCountdownActive
            ? const Color(0xFFF59E0B)
            : (style.isDark
                ? Colors.white.withValues(alpha: 0.16)
                : Colors.black.withValues(alpha: 0.12));

    final primaryText = isUrgent
        ? (style.isDark ? Colors.white : const Color(0xFF7F1D1D))
        : isCountdownActive
            ? (style.isDark ? const Color(0xFFFFFBEB) : const Color(0xFF78350F))
            : (style.isDark ? const Color(0xFFF5F5F3) : const Color(0xFF141413));
    final secondaryText = isUrgent
        ? (style.isDark ? const Color(0xFFFCA5A5) : const Color(0xFF991B1B))
        : isCountdownActive
            ? (style.isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E))
            : (style.isDark ? const Color(0xFFA1A1AA) : const Color(0xFF52525B));

    final pillBg = isUrgent
        ? const Color(0xFFEF4444).withValues(alpha: 0.22)
        : isCountdownActive
            ? const Color(0xFFF59E0B).withValues(alpha: 0.22)
            : (style.isDark
                ? Colors.white.withValues(alpha: 0.12)
                : Colors.black.withValues(alpha: 0.07));
    final pillBorder = isUrgent
        ? const Color(0xFFEF4444)
        : isCountdownActive
            ? const Color(0xFFF59E0B)
            : (style.isDark
                ? Colors.white.withValues(alpha: 0.24)
                : Colors.black.withValues(alpha: 0.16));
    final pillTextColor = isUrgent
        ? (style.isDark ? const Color(0xFFFEE2E2) : const Color(0xFF991B1B))
        : isCountdownActive
            ? (style.isDark ? const Color(0xFFFEF3C7) : const Color(0xFF92400E))
            : (style.isDark ? const Color(0xFFF5F5F3) : const Color(0xFF18181B));

    final dueTarget = activeTask.dueDateTime;
    String? pillLabel;
    if (dueTarget != null) {
      final delta = dueTarget.difference(_now);
      if (isUrgent || delta.isNegative) {
        final overdue = _now.difference(dueTarget);
        if (overdue < const Duration(hours: 48)) {
          pillLabel = '+${_formatDuration(overdue)}';
        } else {
          final lateDays = activeTask.overdueDays > 0
              ? activeTask.overdueDays
              : (overdue.inHours / 24).ceil().clamp(1, 9999);
          pillLabel = '${lateDays}D LATE';
        }
      } else if (isCountdownActive && delta < const Duration(hours: 48)) {
        pillLabel = _formatDuration(delta);
      } else if (activeTask.hasDueTime) {
        pillLabel = activeTask.dueTime;
      } else if (activeTask.due != null) {
        pillLabel = activeTask.isDueToday
            ? 'TODAY'
            : _formatShortDate(activeTask.due!).toUpperCase();
      }
    }

    final metaText = isUrgent
        ? (activeTask.overdueDays > 0
            ? 'OVERDUE ${activeTask.overdueDays}D'
            : 'OVERDUE · TAP TO CLEAR')
        : isCountdownActive
            ? 'COUNTDOWN ACTIVE'
            : (activeTask.hasRepeat
                ? activeTask.repeatLabel.toUpperCase()
                : null);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      constraints: const BoxConstraints(minHeight: 112),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: cardBorder,
          width: (isUrgent || isCountdownActive) ? 1.6 : 1.0,
        ),
        boxShadow: cardAlpha > 0.08
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (style.isDark ? 0.40 : 0.08) * cardAlpha,
                  ),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (shownQueueCount > 1)
            Positioned(
              top: 0,
              right: 0,
              child: Text(
                '1/$shownQueueCount',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: secondaryText.withValues(alpha: 0.78),
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (pillLabel != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pillBg,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: pillBorder, width: 1.1),
                  ),
                  child: Text(
                    pillLabel,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: pillTextColor,
                    ),
                  ),
                ),
                const SizedBox(height: 11),
              ],
              Text(
                activeTask.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: activeTask.title.length <= 22 ? 23 : 20,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.5,
                  height: 1.15,
                  color: primaryText,
                ),
              ),
              if (metaText != null) ...[
                const SizedBox(height: 6),
                Text(
                  metaText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: secondaryText,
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

class _QuietFocusPreview extends StatefulWidget {
  const _QuietFocusPreview({
    required this.entry,
    required this.categoryTitle,
    required this.style,
  });

  final ({TaskItemModel task, String categoryTitle})? entry;
  final String categoryTitle;
  final _PreviewStyle style;

  @override
  State<_QuietFocusPreview> createState() => _QuietFocusPreviewState();
}

class _QuietFocusPreviewState extends State<_QuietFocusPreview> {
  Timer? _ticker;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final cfg = style.config;
    final isCentered = cfg.quietAlignment == QuietTextAlignment.center;
    final isSerif = cfg.quietTypography == QuietTypography.serif;
    final textAlign = isCentered ? TextAlign.center : TextAlign.left;
    final crossAlign =
        isCentered ? CrossAxisAlignment.center : CrossAxisAlignment.start;

    final entry = widget.entry;
    final task = entry?.task;
    final isSample = task == null && widget.categoryTitle == 'All Categories';

    final displayTitle = task != null
        ? task.title
        : (isSample ? 'Review quarterly roadmap notes' : 'All clear for now.');
    final categoryLabel = task != null
        ? entry!.categoryTitle
        : (isSample ? 'Work' : widget.categoryTitle);

    String? timeLabel;
    if (task != null) {
      final dueTarget = task.dueDateTime;
      final useCountdown = WidgetBridgeService.shouldShowQuietCountdown(
        dueTarget: dueTarget,
        trigger: cfg.quietCountdownTrigger,
        customMinutes: cfg.quietCustomTriggerMinutes,
        now: _now,
      );
      if (useCountdown && dueTarget != null) {
        timeLabel = cfg.quietCountdownFormat == QuietCountdownFormat.liveTimer
            ? WidgetBridgeService.formatQuietLiveTimer(dueTarget, now: _now)
            : WidgetBridgeService.formatQuietCalmCountdown(dueTarget, now: _now);
      } else {
        timeLabel = WidgetBridgeService.formatQuietStaticTime(task, now: _now);
      }
    } else if (isSample) {
      final sampleTarget = _now.add(const Duration(minutes: 42, seconds: 18));
      final useCountdown = WidgetBridgeService.shouldShowQuietCountdown(
        dueTarget: sampleTarget,
        trigger: cfg.quietCountdownTrigger,
        customMinutes: cfg.quietCustomTriggerMinutes,
        now: _now,
      );
      timeLabel = useCountdown
          ? (cfg.quietCountdownFormat == QuietCountdownFormat.liveTimer
              ? '00:42:18'
              : 'in 42m')
          : '${sampleTarget.hour.toString().padLeft(2, '0')}:${sampleTarget.minute.toString().padLeft(2, '0')}';
    }

    final titleColor = style.textPrimary;
    final mutedFooterColor = style.textPrimary.withValues(alpha: 0.55);
    final showCategory =
        cfg.quietShowCategoryLabel && categoryLabel.trim().isNotEmpty;

    final opacity = cfg.backgroundOpacity.clamp(0.0, 1.0);
    return Container(
      constraints: const BoxConstraints(minHeight: 138),
      decoration: BoxDecoration(
        color: style.bgColor,
        borderRadius: BorderRadius.circular(style.cardRadius),
        border: Border.all(
          color: style.dividerColor,
          width: 1.0,
        ),
        boxShadow: opacity > 0.08
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: (style.isDark ? 0.32 : 0.07) * opacity,
                  ),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: crossAlign,
        children: [
          const SizedBox(height: 8),
          Text(
            displayTitle,
            textAlign: textAlign,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: isSerif ? 'serif' : null,
              fontSize: 19,
              fontWeight: FontWeight.w500,
              height: 1.35,
              letterSpacing: isSerif ? -0.1 : -0.35,
              color: task == null && !isSample
                  ? style.textPrimary.withValues(alpha: 0.72)
                  : titleColor,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            alignment: isCentered ? WrapAlignment.center : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (timeLabel != null)
                Text(
                  timeLabel,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.1,
                    color: style.accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              if (timeLabel != null && showCategory)
                Text(
                  ' · ',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: mutedFooterColor,
                  ),
                ),
              if (showCategory)
                Text(
                  categoryLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: mutedFooterColor,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TodayDuePreview extends StatelessWidget {
  const _TodayDuePreview({
    required this.tasks,
    required this.style,
  });

  final List<TaskItemModel> tasks;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final dueTasks = tasks
        .where((t) => !t.isCompleted && (t.isOverdue || t.isDueToday))
        .toList()
      ..sort((a, b) => (a.isOverdue ? 0 : 1).compareTo(b.isOverdue ? 0 : 1));
    final overdueCount = dueTasks.where((t) => t.isOverdue).length;

    final displayTasks = dueTasks.isNotEmpty
        ? dueTasks.take(3).toList()
        : [
            TaskItemModel(
              id: 'due_1',
              taskListId: 'preview',
              title: 'Send invoice to client',
              priority: TaskPriority.high,
              due: DateTime.now().subtract(const Duration(days: 1)),
            ),
            TaskItemModel(
              id: 'due_2',
              taskListId: 'preview',
              title: 'Standup meeting notes',
              priority: TaskPriority.medium,
              due: DateTime.now(),
            ),
          ];
    final shownOverdue = dueTasks.isNotEmpty ? overdueCount : 1;

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Today & Due',
                  style: TextStyle(
                    color: style.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (shownOverdue > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDC2626),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '$shownOverdue OVERDUE',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              Icon(Icons.sync_rounded, size: 15, color: style.textMuted),
            ],
          ),
          const SizedBox(height: 9),
          Divider(height: 1, color: style.dividerColor),
          const SizedBox(height: 6),
          for (final task in displayTasks) _TaskRow(task: task, style: style),
        ],
      ),
    );
  }
}

class _ProgressPreview extends StatelessWidget {
  const _ProgressPreview({
    required this.listTitle,
    required this.tasks,
    required this.style,
  });

  final String listTitle;
  final List<TaskItemModel> tasks;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final total = tasks.isNotEmpty ? tasks.length : 12;
    final done =
        tasks.isNotEmpty ? tasks.where((t) => t.isCompleted).length : 7;
    final pending =
        tasks.isNotEmpty ? tasks.where((t) => !t.isCompleted).length : 5;
    final overdue = tasks.isNotEmpty
        ? tasks.where((t) => !t.isCompleted && t.isOverdue).length
        : 1;
    final percent =
        total == 0 ? 0 : ((done / total) * 100).round().clamp(0, 100);

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: style.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  listTitle,
                  style: TextStyle(
                    color: style.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  color: style.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 7,
              backgroundColor: style.textMuted.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(style.accent),
            ),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$pending pending',
                  style: TextStyle(
                    fontSize: 11,
                    color: style.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$overdue overdue',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight:
                        overdue > 0 ? FontWeight.w600 : FontWeight.w400,
                    color: overdue > 0
                        ? const Color(0xFFEF4444)
                        : style.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '$done done',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 11,
                    color: style.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickCapturePreview extends StatelessWidget {
  const _QuickCapturePreview({
    required this.listTitle,
    required this.style,
  });

  final String listTitle;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: style.isDark
                    ? Colors.white.withValues(alpha: 0.08)
                    : Colors.black.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                children: [
                  Icon(Icons.add_rounded, size: 18, color: style.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Add to $listTitle...',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: style.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.warning_rounded,
              size: 16,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.sync_rounded, size: 18, color: style.textSecondary),
        ],
      ),
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.task,
    required this.style,
  });

  final TaskItemModel task;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final cfg = style.config;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: cfg.compactMode ? 4 : 6),
      child: Row(
        children: [
          Container(
            width: cfg.compactMode ? 14 : 16,
            height: cfg.compactMode ? 14 : 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: task.isCompleted ? style.accent : Colors.transparent,
              border: Border.all(
                color: task.isCompleted
                    ? style.accent
                    : (cfg.showPriority && task.priority != TaskPriority.none)
                        ? task.priority.color
                        : style.textMuted,
                width: 1.5,
              ),
            ),
            child: task.isCompleted
                ? Icon(
                    Icons.check_rounded,
                    size: cfg.compactMode ? 9 : 10,
                    color: style.accentOnFill,
                  )
                : null,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              task.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: task.isCompleted ? style.textMuted : style.textPrimary,
                fontSize: cfg.compactMode ? 13 : 14.5,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.15,
                decoration:
                    task.isCompleted ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          if (cfg.showDueDate && task.due != null) ...[
            const SizedBox(width: 6),
            Text(
              task.isDueToday
                  ? 'Today'
                  : '${task.due!.day}/${task.due!.month}',
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: task.isOverdue
                    ? const Color(0xFFD14343)
                    : style.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _CalendarWidgetPreview extends StatefulWidget {
  const _CalendarWidgetPreview({required this.style});

  final _PreviewStyle style;

  @override
  State<_CalendarWidgetPreview> createState() => _CalendarWidgetPreviewState();
}

class _CalendarWidgetPreviewState extends State<_CalendarWidgetPreview> {
  bool _isWeekly = true;
  late DateTime _selectedDate = DateTime.now();

  Color _blend(Color a, Color b, double t, double alpha) {
    return Color.lerp(a, b, t)!.withValues(alpha: alpha);
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.style.config;
    final customBg = cfg.customBackgroundColor;
    final opacity = cfg.backgroundOpacity.clamp(0.45, 1.0);

    final topColor = customBg != null
        ? _blend(customBg, const Color(0xFF949BA5), 0.55, opacity)
        : const Color(0xFF949BA5).withValues(alpha: opacity);
    final midColor = customBg != null
        ? _blend(customBg, const Color(0xFF798AA3), 0.45, opacity)
        : const Color(0xFF798AA3).withValues(alpha: opacity);
    final bottomColor = customBg != null
        ? _blend(customBg, const Color(0xFF91A6C2), 0.40, opacity)
        : const Color(0xFF91A6C2).withValues(alpha: opacity);

    final monthName = DateFormat('MMMM').format(_selectedDate);
    final dayNum = _selectedDate.day.toString();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.56, 1.0],
          colors: [topColor, midColor, bottomColor],
        ),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Top row: Weekly | Monthly toggle + gear icon
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 32,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF627187).withValues(alpha: 0.32),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                      width: 0.75,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isWeekly = true),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _isWeekly
                                  ? const Color(0xFFF1F3F6)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Weekly',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: _isWeekly
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _isWeekly
                                    ? const Color(0xFF111827)
                                    : const Color(0xFFDCE4F0),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _isWeekly = false),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: !_isWeekly
                                  ? const Color(0xFFF1F3F6)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Monthly',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: !_isWeekly
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: !_isWeekly
                                    ? const Color(0xFF111827)
                                    : const Color(0xFFDCE4F0),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF627187).withValues(alpha: 0.32),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                    width: 0.75,
                  ),
                ),
                child: const Icon(
                  Icons.settings_outlined,
                  size: 16,
                  color: Color(0xFFF1F5F9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Hero Month + Day number
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  monthName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.9,
                    height: 1.0,
                    color: Color(0xFFF1F4F8),
                  ),
                ),
              ),
              Text(
                dayNum,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                  height: 1.0,
                  color: Color(0xFFF1F4F8),
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Weekly curved arc OR Monthly grid
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeOutCubic,
            child: _isWeekly
                ? _buildWeeklyArc()
                : _buildMonthlyGrid(),
          ),
          const SizedBox(height: 8),
          // Bottom row: Add a note... | + New Event
          Row(
            children: [
              Expanded(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.edit_outlined,
                      size: 14,
                      color: const Color(0xFFE8EDF5).withValues(alpha: 0.88),
                    ),
                    const SizedBox(width: 6),
                    const Flexible(
                      child: Text(
                        'Add a note...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFDDE5F2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF566E90).withValues(alpha: 0.36),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                    width: 0.75,
                  ),
                ),
                child: const Text(
                  '+ New Event',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFF1F4F8),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyArc() {
    const arcOffsets = [18.0, 9.0, 2.5, 0.0, 2.5, 9.0, 18.0];
    const alphas = [0.58, 0.84, 0.96, 1.0, 0.96, 0.84, 0.58];
    final start = _selectedDate.subtract(const Duration(days: 3));

    return SizedBox(
      key: const ValueKey('weekly'),
      height: 82,
      child: CustomPaint(
        painter: _WeeklyArcBandPainter(),
        child: Row(
          children: List.generate(7, (i) {
            final day = start.add(Duration(days: i));
            final isCenter = i == 3;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedDate = day),
                child: Padding(
                  padding: EdgeInsets.only(top: arcOffsets[i]),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        DateFormat('EEE').format(day),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight:
                              isCenter ? FontWeight.w700 : FontWeight.w500,
                          color: Colors.white.withValues(alpha: alphas[i]),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: isCenter
                            ? BoxDecoration(
                                color: const Color(0xFF5A7296)
                                    .withValues(alpha: 0.88),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  width: 0.75,
                                ),
                              )
                            : null,
                        child: Text(
                          day.day.toString(),
                          style: TextStyle(
                            fontSize: isCenter ? 13.5 : 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withValues(alpha: alphas[i]),
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildMonthlyGrid() {
    const weekdays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final first = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final offset = (first.weekday - 1) % 7;
    final gridStart = first.subtract(Duration(days: offset));

    return SizedBox(
      key: const ValueKey('monthly'),
      height: 112,
      child: Column(
        children: [
          Row(
            children: weekdays
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Column(
              children: List.generate(5, (r) {
                return Expanded(
                  child: Row(
                    children: List.generate(7, (c) {
                      final day = gridStart.add(Duration(days: r * 7 + c));
                      final inMonth = day.month == _selectedDate.month;
                      final isSelected = day.year == _selectedDate.year &&
                          day.month == _selectedDate.month &&
                          day.day == _selectedDate.day;
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedDate = day),
                          child: Center(
                            child: Container(
                              width: 20,
                              height: 20,
                              alignment: Alignment.center,
                              decoration: isSelected
                                  ? BoxDecoration(
                                      color: const Color(0xFF5A7296)
                                          .withValues(alpha: 0.9),
                                      shape: BoxShape.circle,
                                    )
                                  : null,
                              child: Text(
                                day.day.toString(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: Colors.white.withValues(
                                    alpha: isSelected
                                        ? 1.0
                                        : inMonth
                                            ? 0.9
                                            : 0.38,
                                  ),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyArcBandPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(-10, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.08,
        size.width + 10,
        size.height * 0.62,
      )
      ..lineTo(size.width + 10, size.height * 0.96)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.44,
        -10,
        size.height * 0.96,
      )
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.18),
          Colors.white.withValues(alpha: 0.14),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
      ).createShader(Offset.zero & size);

    canvas.drawPath(path, fillPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _NotesWidgetPreview extends StatelessWidget {
  const _NotesWidgetPreview({
    required this.notes,
    required this.style,
  });

  final List<NoteModel> notes;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final active = notes.where((n) => !n.isTrashed && !n.isArchived).toList()
      ..sort((a, b) {
        if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });

    final now = DateTime.now();
    final previewItems = active.isNotEmpty
        ? active.take(3).toList()
        : [
            NoteModel(
              id: 'sample_1',
              title: 'Sprint Retrospective',
              content: 'Offline notes caching felt instant.',
              isPinned: true,
              createdAt: now,
              updatedAt: now.subtract(const Duration(minutes: 12)),
            ),
            NoteModel(
              id: 'sample_2',
              title: 'Weekend Groceries',
              checklist: const [
                NoteChecklistItem(id: 'c1', text: 'Coffee beans', isDone: true),
                NoteChecklistItem(id: 'c2', text: 'Oat milk', isDone: false),
              ],
              createdAt: now,
              updatedAt: now.subtract(const Duration(hours: 2)),
            ),
            NoteModel(
              id: 'sample_3',
              title: 'Book highlights',
              content: 'Focus on calm defaults and less clutter.',
              createdAt: now,
              updatedAt: now.subtract(const Duration(days: 1)),
            ),
          ];

    final dividerColor = style.isDark
        ? Colors.white.withValues(alpha: 0.12)
        : Colors.black.withValues(alpha: 0.09);

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.fromLTRB(15, 13, 14, 13),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                'NOTES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: style.textPrimary,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${active.isNotEmpty ? active.length : previewItems.length}',
                style: TextStyle(
                  fontSize: 11,
                  color: style.textMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              Icon(
                Icons.add_rounded,
                size: 18,
                color: style.accent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < previewItems.length; i++) ...[
            if (i > 0)
              Divider(height: 10, thickness: 0.8, color: dividerColor),
            _NotesPreviewRow(note: previewItems[i], style: style),
          ],
        ],
      ),
    );
  }
}

class _NotesPreviewRow extends StatelessWidget {
  const _NotesPreviewRow({
    required this.note,
    required this.style,
  });

  final NoteModel note;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final preview = note.previewText.trim().isNotEmpty
        ? note.previewText.replaceAll('\n', ' ').trim()
        : note.checklist.isNotEmpty
            ? note.checklist
                .take(2)
                .map((i) => i.text.trim())
                .where((t) => t.isNotEmpty)
                .join(' · ')
            : '';

    final meta = note.checklist.isNotEmpty
        ? '${note.checklistCompletedCount}/${note.checklistTotalCount}'
        : DateFormat('MMM d').format(note.updatedAt);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (note.isPinned) ...[
              Container(
                width: 6,
                height: 6,
                margin: const EdgeInsets.only(right: 6),
                decoration: BoxDecoration(
                  color: style.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            Expanded(
              child: Text(
                note.displayTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: style.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              meta,
              style: TextStyle(
                fontSize: 10,
                color: style.textMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (preview.isNotEmpty) ...[
          const SizedBox(height: 1.5),
          Text(
            preview,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: style.textSecondary,
            ),
          ),
        ],
      ],
    );
  }
}

class _DotGridPainter extends CustomPainter {
  const _DotGridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const step = 16.0;
    final paint = Paint()..color = color;
    for (double y = step / 2; y < size.height; y += step) {
      for (double x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.0, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotGridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _LivePulseDot extends StatefulWidget {
  const _LivePulseDot({
    required this.color,
    this.size = 8,
  });

  final Color color;
  final double size;

  @override
  State<_LivePulseDot> createState() => _LivePulseDotState();
}

class _LivePulseDotState extends State<_LivePulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final t = Curves.easeInOut.transform(_controller.value);
        final haloAlpha = 0.14 + (t * 0.24);
        final coreScale = 0.85 + (t * 0.25);
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: haloAlpha),
                ),
              ),
              Transform.scale(
                scale: coreScale,
                child: Container(
                  width: widget.size * 0.52,
                  height: widget.size * 0.52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.color,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedEqualizer extends StatefulWidget {
  const _AnimatedEqualizer({
    required this.color,
    required this.isPlaying,
    this.idleColor,
  });

  final Color color;
  final bool isPlaying;
  final Color? idleColor;

  @override
  State<_AnimatedEqualizer> createState() => _AnimatedEqualizerState();
}

class _AnimatedEqualizerState extends State<_AnimatedEqualizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (widget.isPlaying) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _AnimatedEqualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isPlaying && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.isPlaying && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activeColor =
        widget.isPlaying ? widget.color : (widget.idleColor ?? widget.color.withValues(alpha: 0.4));
    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        const phases = [0.0, 0.35, 0.72, 0.18];
        return SizedBox(
          width: 18,
          height: 14,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final height = widget.isPlaying
                  ? 4.0 +
                      (math.sin((_controller.value + phases[i]) * math.pi * 2) *
                                  0.5 +
                              0.5) *
                          10.0
                  : 4.0;
              return Container(
                width: 2.6,
                height: height,
                decoration: BoxDecoration(
                  color: activeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          ),
        );
      },
    );
  }
}

class _LiveClockBuilder extends StatefulWidget {
  const _LiveClockBuilder({required this.builder});

  final Widget Function(BuildContext context, DateTime now) builder;

  @override
  State<_LiveClockBuilder> createState() => _LiveClockBuilderState();
}

class _LiveClockBuilderState extends State<_LiveClockBuilder> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _now);
}

class _TimeDatePreview extends StatelessWidget {
  const _TimeDatePreview({required this.style});

  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: style.cardDecoration(),
      child: _LiveClockBuilder(
        builder: (_, now) {
          final timeStr = DateFormat('HH:mm').format(now);
          final dayStr = DateFormat('EEEE').format(now).toUpperCase();
          final dateStr = DateFormat('d MMMM yyyy').format(now);
          final secStr = DateFormat('ss').format(now);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _LivePulseDot(color: style.accent, size: 10),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      dayStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: style.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    ':$secStr',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: style.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                timeStr,
                style: TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.4,
                  height: 1.0,
                  color: style.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                dateStr,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: style.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TimeNowPreview extends StatelessWidget {
  const _TimeNowPreview({required this.style});

  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final font = style.config.timeNowFont;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: style.cardDecoration(),
      child: _LiveClockBuilder(
        builder: (_, now) {
          final timeStr = DateFormat('HH:mm').format(now);
          final dayShort = DateFormat('EEE').format(now).toUpperCase();
          return Row(
            children: [
              _LivePulseDot(color: style.accent, size: 10),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  timeStr,
                  style: TextStyle(
                    fontFamily: font.flutterFontFamily,
                    fontSize: 36,
                    fontWeight: font.flutterFontWeight,
                    fontStyle: font.flutterFontStyle,
                    letterSpacing: -1.2 * font.clockLetterSpacingFactor,
                    height: 1.0,
                    color: style.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              Text(
                dayShort,
                style: TextStyle(
                  fontFamily: font.flutterFontFamily,
                  fontSize: 11,
                  fontWeight: font.flutterFontWeight,
                  fontStyle: font.flutterFontStyle,
                  letterSpacing: 1.1,
                  color: style.textSecondary,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _TimeDateSquarePreview extends StatelessWidget {
  const _TimeDateSquarePreview({required this.style});

  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 168,
        height: 168,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: style.cardDecoration(),
          child: _LiveClockBuilder(
            builder: (_, now) {
              final dayStr = DateFormat('EEE').format(now).toUpperCase();
              final timeStr = DateFormat('HH:mm').format(now);
              final dateStr = DateFormat('d MMM yyyy').format(now);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      _LivePulseDot(color: style.accent, size: 8),
                      const SizedBox(width: 6),
                      Text(
                        dayStr,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: style.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -1.3,
                      height: 1.0,
                      color: style.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dateStr,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: style.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TimeNowSquarePreview extends StatelessWidget {
  const _TimeNowSquarePreview({required this.style});

  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final font = style.config.timeNowFont;
    return Center(
      child: SizedBox(
        width: 168,
        height: 168,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: style.cardDecoration(),
          child: _LiveClockBuilder(
            builder: (_, now) {
              final hour = DateFormat('HH').format(now);
              final minute = DateFormat('mm').format(now);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    hour,
                    style: TextStyle(
                      fontFamily: font.flutterFontFamily,
                      fontSize: 48,
                      fontWeight: font.flutterFontWeight,
                      fontStyle: font.flutterFontStyle,
                      letterSpacing: -1.8 * font.clockLetterSpacingFactor,
                      height: 0.95,
                      color: style.textPrimary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 4),
                  _LivePulseDot(color: style.accent, size: 9),
                  const SizedBox(height: 4),
                  Text(
                    minute,
                    style: TextStyle(
                      fontFamily: font.flutterFontFamily,
                      fontSize: 48,
                      fontWeight: font.flutterFontWeight,
                      fontStyle: font.flutterFontStyle,
                      letterSpacing: -1.8 * font.clockLetterSpacingFactor,
                      height: 0.95,
                      color: style.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MusicPreview extends StatefulWidget {
  const _MusicPreview({required this.style});

  final _PreviewStyle style;

  @override
  State<_MusicPreview> createState() => _MusicPreviewState();
}

class _MusicPreviewState extends State<_MusicPreview> {
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final playFg = style.isDark ? const Color(0xFF0F172A) : Colors.white;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: style.cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  style.accent.withValues(alpha: 0.78),
                  style.accent.withValues(alpha: 0.30),
                ],
              ),
            ),
            child: const Icon(
              Icons.music_note_rounded,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Midnight Echoes',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: style.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _AnimatedEqualizer(
                      color: style.accent,
                      isPlaying: _isPlaying,
                      idleColor: style.textMuted,
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Ambient Collective',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: style.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: 0.44,
                    minHeight: 3,
                    backgroundColor: style.isDark
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.black.withValues(alpha: 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(style.textPrimary),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '1:28',
                        style: TextStyle(
                          fontSize: 11,
                          color: style.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    Icon(
                      Icons.skip_previous_rounded,
                      size: 20,
                      color: style.textPrimary,
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => setState(() => _isPlaying = !_isPlaying),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: style.textPrimary,
                        ),
                        child: Icon(
                          _isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 18,
                          color: playFg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.skip_next_rounded,
                      size: 20,
                      color: style.textPrimary,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicSquarePreview extends StatefulWidget {
  const _MusicSquarePreview({required this.style});

  final _PreviewStyle style;

  @override
  State<_MusicSquarePreview> createState() => _MusicSquarePreviewState();
}

class _MusicSquarePreviewState extends State<_MusicSquarePreview> {
  bool _isPlaying = true;

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final playFg = style.isDark ? const Color(0xFF0F172A) : Colors.white;
    return Center(
      child: SizedBox(
        width: 168,
        height: 168,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: style.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          style.accent.withValues(alpha: 0.78),
                          style.accent.withValues(alpha: 0.30),
                        ],
                      ),
                    ),
                    child: const Icon(
                      Icons.music_note_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: _AnimatedEqualizer(
                      color: style.accent,
                      isPlaying: _isPlaying,
                      idleColor: style.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'Midnight Echoes',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: style.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'Ambient Collective',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: style.textSecondary,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.skip_previous_rounded,
                    size: 20,
                    color: style.textPrimary,
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => setState(() => _isPlaying = !_isPlaying),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: style.textPrimary,
                      ),
                      child: Icon(
                        _isPlaying
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        size: 18,
                        color: playFg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                    Icons.skip_next_rounded,
                    size: 20,
                    color: style.textPrimary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HabitsPreview extends StatelessWidget {
  const _HabitsPreview({
    required this.habitsController,
    required this.style,
  });

  final HabitsController? habitsController;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final scheduled = habitsController?.habitsForDate(today) ?? const [];
    final rows = scheduled.isNotEmpty
        ? scheduled.take(4).map((h) {
            final done = habitsController!.isCompletedOn(h.id, today);
            final count = habitsController!.completedCountFor(h.id, today);
            final streak = habitsController!.currentStreak(h.id, referenceDate: today);
            final meta = [
              if (h.safeTargetCount > 1) '$count/${h.safeTargetCount}',
              if (streak > 0) '${streak}d',
            ].join(' · ');
            return (
              title: h.title,
              done: done,
              color: WidgetConfig.tryParseHexColor(h.colorHex) ?? style.accent,
              meta: meta,
            );
          }).toList()
        : [
            (title: 'Drink 8 glasses of water', done: true, color: const Color(0xFF06B6D4), meta: '8/8 · 6d'),
            (title: 'Read 20 minutes', done: true, color: const Color(0xFF8B5CF6), meta: '12d'),
            (title: 'Morning stretch', done: false, color: const Color(0xFF10B981), meta: '4d'),
          ];
    final doneCount = rows.where((r) => r.done).length;

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: style.accent,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Habits',
                  style: TextStyle(
                    color: style.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              Text(
                '$doneCount/${rows.length}',
                style: TextStyle(
                  color: style.textMuted,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.add_rounded, size: 18, color: style.accent),
            ],
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: style.dividerColor),
          const SizedBox(height: 4),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) Divider(height: 1, color: style.dividerColor),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: rows[i].done ? rows[i].color : Colors.transparent,
                      border: Border.all(
                        color: rows[i].done ? rows[i].color : style.textMuted,
                        width: 1.5,
                      ),
                    ),
                    child: rows[i].done
                        ? const Icon(Icons.check_rounded, size: 10, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      rows[i].title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: rows[i].done ? style.textMuted : style.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (rows[i].meta.isNotEmpty) ...[
                    const SizedBox(width: 6),
                    Text(
                      rows[i].meta,
                      style: TextStyle(
                        color: style.accent,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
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

class _HabitStreakPreview extends StatelessWidget {
  const _HabitStreakPreview({
    required this.habitsController,
    required this.style,
  });

  final HabitsController? habitsController;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final scheduled = habitsController?.habitsForDate(today) ?? const [];
    final hasReal = scheduled.isNotEmpty;
    final done = hasReal ? habitsController!.completedCountForDate(today) : 3;
    final total = hasReal ? scheduled.length : 4;
    var topStreak = 0;
    if (hasReal) {
      for (final h in habitsController!.activeHabits) {
        final s = habitsController!.currentStreak(h.id, referenceDate: today);
        if (s > topStreak) topStreak = s;
      }
    } else {
      topStreak = 9;
    }
    final dots = hasReal
        ? List<bool>.generate(7, (i) {
            final day = today.subtract(Duration(days: 6 - i));
            final dayHabits = habitsController!.habitsForDate(day);
            return dayHabits.isNotEmpty &&
                dayHabits.every((h) => habitsController!.isCompletedOn(h.id, day));
          })
        : const [true, true, false, true, true, true, false];
    final progress = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);

    return Center(
      child: SizedBox(
        width: 170,
        height: 170,
        child: Container(
          decoration: style.cardDecoration(),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'HABITS',
                      style: TextStyle(
                        color: style.textMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                  Text(
                    '${topStreak}d',
                    style: const TextStyle(
                      color: Color(0xFFF59E0B),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '$done/$total',
                style: TextStyle(
                  color: style.textPrimary,
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text(
                done >= total && total > 0 ? 'All done!' : 'done today',
                style: TextStyle(
                  color: style.textSecondary,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  backgroundColor: style.dividerColor,
                  valueColor: AlwaysStoppedAnimation<Color>(style.accent),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final active in dots)
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? style.accent : style.dividerColor,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FocusTimerPreview extends StatelessWidget {
  const _FocusTimerPreview({
    required this.focusController,
    required this.style,
  });

  final FocusController? focusController;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final fc = focusController;
    final rem = fc?.remainingSeconds ?? 25 * 60;
    final mm = (rem ~/ 60).toString().padLeft(2, '0');
    final ss = (rem % 60).toString().padLeft(2, '0');
    final isRunning = fc?.isRunning ?? false;
    final modeLabel = (fc?.mode.label ?? 'Focus').toUpperCase();
    final todayMins = fc?.stats.todayFocusMinutes ?? 45;
    final subtitle = fc?.activeTaskTitle ??
        (isRunning ? 'Stay in the zone' : 'Ready for deep work');
    final progress = fc?.progress ?? 0.35;

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.all(15),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, size: 15, color: style.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  modeLabel,
                  style: TextStyle(
                    color: style.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Text(
                '${todayMins}m today',
                style: TextStyle(
                  color: style.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$mm:$ss',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        color: style.textPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        height: 1.05,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: style.textSecondary,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                decoration: BoxDecoration(
                  color: style.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: 16,
                      color: style.accentOnFill,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isRunning ? 'Pause' : 'Start',
                      style: TextStyle(
                        color: style.accentOnFill,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: style.dividerColor,
              valueColor: AlwaysStoppedAnimation<Color>(style.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyBriefPreview extends StatelessWidget {
  const _DailyBriefPreview({
    required this.tasks,
    required this.habitsController,
    required this.focusController,
    required this.style,
  });

  final List<TaskItemModel> tasks;
  final HabitsController? habitsController;
  final FocusController? focusController;
  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateLabel = DateFormat('EEE, d MMM').format(now);
    final pendingTasks = tasks.where((t) => !t.isCompleted).toList();
    final pendingCount = pendingTasks.length;
    final hasOverdue = pendingTasks.any((t) => t.isOverdue);

    final scheduledHabits = habitsController?.habitsForDate(now) ?? const [];
    final habitsDone = scheduledHabits.isNotEmpty
        ? habitsController!.completedCountForDate(now)
        : 2;
    final habitsTotal = scheduledHabits.isNotEmpty ? scheduledHabits.length : 4;
    final focusMins = focusController?.stats.todayFocusMinutes ?? 30;
    final nextText = pendingTasks.isNotEmpty
        ? 'Next: ${pendingTasks.first.title}'
        : 'All clear for today';

    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dateLabel,
                  style: TextStyle(
                    color: style.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: style.accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'Focus',
                  style: TextStyle(
                    color: style.accent,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _BriefPillar(
                  value: '$pendingCount',
                  label: 'Tasks left',
                  valueColor: hasOverdue
                      ? const Color(0xFFEF4444)
                      : style.textPrimary,
                  labelColor: style.textMuted,
                ),
              ),
              Expanded(
                child: _BriefPillar(
                  value: '$habitsDone/$habitsTotal',
                  label: 'Habits',
                  valueColor: style.textPrimary,
                  labelColor: style.textMuted,
                ),
              ),
              Expanded(
                child: _BriefPillar(
                  value: '${focusMins}m',
                  label: 'Focused',
                  valueColor: style.accent,
                  labelColor: style.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Divider(height: 1, color: style.dividerColor),
          const SizedBox(height: 7),
          Text(
            nextText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: style.textSecondary,
              fontSize: 11.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _BriefPillar extends StatelessWidget {
  const _BriefPillar({
    required this.value,
    required this.label,
    required this.valueColor,
    required this.labelColor,
  });

  final String value;
  final String label;
  final Color valueColor;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 21,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: labelColor,
            fontSize: 10.5,
          ),
        ),
      ],
    );
  }
}

class _QuickActionsPreview extends StatelessWidget {
  const _QuickActionsPreview({required this.style});

  final _PreviewStyle style;

  @override
  Widget build(BuildContext context) {
    const actions = [
      (icon: Icons.add_task_rounded, label: 'Task'),
      (icon: Icons.check_circle_outline_rounded, label: 'Habit'),
      (icon: Icons.timer_outlined, label: 'Focus'),
      (icon: Icons.edit_note_rounded, label: 'Note'),
    ];
    return Container(
      decoration: style.cardDecoration(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          for (final item in actions)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, size: 19, color: style.accent),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    style: TextStyle(
                      color: style.textPrimary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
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
