import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/nav_tab.dart';
import '../../providers/calendar_controller.dart';
import '../../providers/focus_controller.dart';
import '../../providers/habits_controller.dart';
import '../../providers/tasks_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';

/// Compact at-a-glance daily summary card for [selectedDate].
/// Shows a combined completion ring for Todos + Habits alongside tappable
/// icon-and-count stat pills for Todo, Habits, Calendar events, and Focus.
class DailyOverviewCard extends StatelessWidget {
  const DailyOverviewCard({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);

    final tasks = context.watch<TasksController>();
    final habits = context.watch<HabitsController>();
    final calendar = context.watch<CalendarController>();

    final now = DateTime.now();
    final isToday = _isSameDay(selectedDate, now);

    // Compute tasks for selected date (matching DashboardTodosSection logic).
    final matchingTasks =
        tasks.allTasks.where((t) => t.isVisibleOnDate(selectedDate)).toList();
    final dayTasks = (matchingTasks.isEmpty && isToday)
        ? tasks.allTasks.where((t) => !t.isCompleted && t.due == null).toList()
        : matchingTasks;
    final doneTasks = dayTasks.where((t) => t.isCompleted).length;
    final totalTasks = dayTasks.length;

    // Compute habits for selected date.
    final dayHabits = habits.habitsForDate(selectedDate);
    final doneHabits = habits.completedCountForDate(selectedDate);
    final totalHabits = dayHabits.length;

    // Calendar events count.
    final eventsCount = calendar.eventsForDay(selectedDate).length;

    // Today's focus minutes (only relevant when viewing today).
    final focusMinutes = isToday
        ? context.select<FocusController, int>((f) => f.stats.todayFocusMinutes)
        : 0;

    final totalTrackable = totalTasks + totalHabits;
    final totalDone = doneTasks + doneHabits;
    final progress = totalTrackable > 0 ? (totalDone / totalTrackable) : 0.0;
    final isAllDone = totalTrackable > 0 && totalDone == totalTrackable;
    final percent = (progress * 100).round();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: shape.cardDecoration(palette),
      child: Row(
        children: [
          // Animated circular progress ring
          TweenAnimationBuilder<double>(
            tween: Tween<double>(end: progress),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) {
              return SizedBox(
                width: 44,
                height: 44,
                child: CustomPaint(
                  painter: _ProgressRingPainter(
                    progress: value,
                    trackColor: palette.surfaceSubtle,
                    progressColor: isAllDone ? palette.success : palette.accent,
                    strokeWidth: 4.2,
                  ),
                  child: Center(
                    child: isAllDone
                        ? Icon(
                            LucideIcons.check,
                            size: 18,
                            color: palette.success,
                          )
                        : Text(
                            totalTrackable > 0 ? '$percent%' : '—',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Row(
              children: [
                Expanded(
                  child: _MiniStatPill(
                    icon: LucideIcons.circleCheck,
                    value: '$doneTasks/$totalTasks',
                    tooltip: l10n.navTodo,
                    accent: totalTasks > 0 && doneTasks == totalTasks
                        ? palette.success
                        : palette.accent,
                    onTap: () => MainShell.switchToTab(context, AppNavTab.todo),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _MiniStatPill(
                    icon: LucideIcons.repeat,
                    value: '$doneHabits/$totalHabits',
                    tooltip: l10n.navHabits,
                    accent: totalHabits > 0 && doneHabits == totalHabits
                        ? palette.success
                        : palette.accent,
                    onTap: () =>
                        MainShell.switchToTab(context, AppNavTab.habits),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: focusMinutes > 0
                      ? _MiniStatPill(
                          icon: LucideIcons.timer,
                          value: '${focusMinutes}m',
                          tooltip: l10n.navFocus,
                          accent: palette.accent,
                          onTap: () =>
                              MainShell.switchToTab(context, AppNavTab.focus),
                        )
                      : _MiniStatPill(
                          icon: LucideIcons.calendar,
                          value: '$eventsCount',
                          tooltip: l10n.navCalendar,
                          accent: palette.accent,
                          onTap: () => MainShell.switchToTab(
                            context,
                            AppNavTab.calendar,
                          ),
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

class _MiniStatPill extends StatelessWidget {
  const _MiniStatPill({
    required this.icon,
    required this.value,
    required this.tooltip,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String value;
  final String tooltip;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.chipRadius.clamp(8.0, 14.0);

    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: '$tooltip: $value',
        child: Material(
          color: palette.surfaceSubtle.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: accent),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
    required this.strokeWidth,
  });

  final double progress;
  final Color trackColor;
  final Color progressColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.progressColor != progressColor ||
      oldDelegate.strokeWidth != strokeWidth;
}
