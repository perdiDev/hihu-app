import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../models/focus_session_model.dart';
import '../../models/note_model.dart';
import '../../providers/focus_controller.dart';
import '../../providers/habits_controller.dart';
import '../../providers/notes_controller.dart';
import '../../providers/tasks_controller.dart';
import '../../theme/app_theme.dart';

/// Auto-summary card ("Daily Hub" — Option C) showing tasks completed,
/// habits completed, focus sessions, and notes edited on [date].
class DailyContextSummaryCard extends StatefulWidget {
  const DailyContextSummaryCard({
    super.key,
    required this.date,
    this.initiallyExpanded = false,
    this.onTapNote,
    this.onLinkNote,
  });

  final DateTime date;
  final bool initiallyExpanded;
  final ValueChanged<NoteModel>? onTapNote;
  final ValueChanged<NoteModel>? onLinkNote;

  @override
  State<DailyContextSummaryCard> createState() =>
      _DailyContextSummaryCardState();
}

class _DailyContextSummaryCardState extends State<DailyContextSummaryCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final day = DateTime(widget.date.year, widget.date.month, widget.date.day);

    final tasksCtrl = context.watch<TasksController>();
    final habitsCtrl = context.watch<HabitsController>();
    final notesCtrl = context.watch<NotesController>();

    final completedTasks = tasksCtrl.allTasks
        .where((t) => t.isCompletedOnDate(day))
        .toList();

    final completedHabits = habitsCtrl.activeHabits
        .where((h) => habitsCtrl.isCompletedOn(h.id, day))
        .toList();

    final focusMinutes = context.select<FocusController, int>(
      (f) => f.stats.recentSessions
          .where(
            (s) =>
                s.mode == FocusTimerMode.focus &&
                _isSameDay(s.completedAt, day),
          )
          .fold<int>(0, (sum, s) => sum + s.durationMinutes),
    );

    final notesEditedToday = notesCtrl.unlockedNotes
        .where((n) => !n.isTrashed && _isSameDay(n.updatedAt, day))
        .toList();

    final totalSignals = completedTasks.length +
        completedHabits.length +
        notesEditedToday.length +
        (focusMinutes > 0 ? 1 : 0);

    return Container(
      decoration: shape.cardDecoration(palette),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(shape.cardRadius),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.lineChart,
                    size: 18,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Ringkasan Hari Ini',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                  if (totalSignals > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: palette.accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$totalSignals',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: palette.accent,
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Icon(
                    _expanded
                        ? LucideIcons.chevronUp
                        : LucideIcons.chevronDown,
                    color: palette.textSecondary,
                  ),
                ],
              ),
            ),
          ),
          // Always show compact stat pills
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _StatPill(
                  icon: LucideIcons.circleCheck,
                  label: '${completedTasks.length} task',
                  color: palette.accent,
                ),
                _StatPill(
                  icon: LucideIcons.repeat,
                  label: '${completedHabits.length} habit',
                  color: const Color(0xFF10B981),
                ),
                _StatPill(
                  icon: LucideIcons.timer,
                  label: '$focusMinutes mnt',
                  color: const Color(0xFF8B5CF6),
                ),
                _StatPill(
                  icon: LucideIcons.stickyNote,
                  label: '${notesEditedToday.length} note',
                  color: const Color(0xFFF59E0B),
                ),
              ],
            ),
          ),
          if (_expanded && totalSignals > 0) ...[
            Divider(height: 1, color: palette.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (completedTasks.isNotEmpty) ...[
                    const _SectionHeader(label: 'Task selesai'),
                    const SizedBox(height: 4),
                    for (final task in completedTasks.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• ${task.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                  if (completedHabits.isNotEmpty) ...[
                    const _SectionHeader(label: 'Habit selesai'),
                    const SizedBox(height: 4),
                    for (final habit in completedHabits.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          '• ${habit.title}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                  ],
                  if (notesEditedToday.isNotEmpty) ...[
                    const _SectionHeader(label: 'Notes diedit hari ini'),
                    const SizedBox(height: 6),
                    for (final note in notesEditedToday.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(8),
                                onTap: widget.onTapNote != null
                                    ? () => widget.onTapNote!(note)
                                    : null,
                                child: Text(
                                  '• ${note.displayTitle}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.textPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                            if (widget.onLinkNote != null)
                              TextButton(
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                onPressed: () => widget.onLinkNote!(note),
                                child: const Text(
                                  'Tautkan',
                                  style: TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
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

class _StatPill extends StatelessWidget {
  const _StatPill({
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: palette.isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Text(
      label,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: palette.textMuted,
        letterSpacing: 0.2,
      ),
    );
  }
}
