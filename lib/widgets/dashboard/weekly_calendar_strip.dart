import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';

/// Compact interactive 1-week calendar strip (Mon–Sun) with subtle dot
/// indicators for days that have scheduled todos, habits, or events.
class WeeklyCalendarStrip extends StatelessWidget {
  const WeeklyCalendarStrip({
    super.key,
    required this.selectedDate,
    required this.onSelectDate,
    required this.hasMarkerForDate,
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onSelectDate;
  final bool Function(DateTime date) hasMarkerForDate;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final today = _dateOnly(DateTime.now());
    final selected = _dateOnly(selectedDate);
    final weekStart = selected.subtract(Duration(days: selected.weekday - 1));
    final days = List<DateTime>.generate(
      7,
      (i) => weekStart.add(Duration(days: i)),
    );
    final monthLabel = DateFormat('MMMM yyyy', locale).format(selected);
    final isTodaySelected = _isSameDay(selected, today);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: shape.cardDecoration(palette),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  monthLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              if (!isTodaySelected)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => onSelectDate(today),
                    child: Text(
                      l10n.dashboardToday,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: palette.accent,
                      ),
                    ),
                  ),
                ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.dashboardPreviousWeek,
                icon: Icon(
                  Icons.chevron_left_rounded,
                  size: 20,
                  color: palette.textSecondary,
                ),
                onPressed: () => onSelectDate(
                  selected.subtract(const Duration(days: 7)),
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.dashboardNextWeek,
                icon: Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: palette.textSecondary,
                ),
                onPressed: () => onSelectDate(
                  selected.add(const Duration(days: 7)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: days.map((day) {
              final isSelected = _isSameDay(day, selected);
              final isToday = _isSameDay(day, today);
              final hasMarker = hasMarkerForDate(day);
              final weekdayLabel = DateFormat('E', locale).format(day);
              final shortLabel = weekdayLabel.length > 3
                  ? weekdayLabel.substring(0, 3)
                  : weekdayLabel;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(shape.chipRadius),
                    onTap: () => onSelectDate(day),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? palette.accent
                            : isToday
                                ? palette.accent.withValues(alpha: 0.12)
                                : Colors.transparent,
                        borderRadius: BorderRadius.circular(shape.chipRadius),
                        border: isToday && !isSelected
                            ? Border.all(
                                color: palette.accent.withValues(alpha: 0.4),
                              )
                            : null,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            shortLabel,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w500,
                              color: isSelected
                                  ? palette.onAccent.withValues(alpha: 0.85)
                                  : palette.textMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected || isToday
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? palette.onAccent
                                  : palette.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 4,
                            height: 4,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: hasMarker
                                  ? (isSelected
                                      ? palette.onAccent
                                      : palette.accent)
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
