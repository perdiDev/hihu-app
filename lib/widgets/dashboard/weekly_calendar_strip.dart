import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format_cache.dart';
import '../../utils/week_utils.dart';

/// Compact interactive 1-week calendar strip with today centered (index 3),
/// horizontal swipe support to switch weeks, and subtle dot indicators for
/// days that have scheduled todos, habits, events, or journals.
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

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _select(DateTime date) {
    HapticFeedback.selectionClick();
    onSelectDate(date);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final today = dateOnly(DateTime.now());
    final selected = dateOnly(selectedDate);
    final days = centeredWeekDays(selected, today);
    final monthLabel = DateFormatCache.format('MMMM yyyy', selected, locale);
    final isTodaySelected = _isSameDay(selected, today);
    final pillRadius = shape.chipRadius.clamp(10.0, 16.0);

    return GestureDetector(
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (velocity.abs() < 220) return;
        if (velocity < 0) {
          _select(selected.add(const Duration(days: 7)));
        } else {
          _select(selected.subtract(const Duration(days: 7)));
        }
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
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
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                if (!isTodaySelected)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Material(
                      color: palette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => _select(today),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            l10n.dashboardToday,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: palette.accent,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                _WeekArrowButton(
                  tooltip: l10n.dashboardPreviousWeek,
                  icon: LucideIcons.chevronLeft,
                  onPressed: () => _select(
                    selected.subtract(const Duration(days: 7)),
                  ),
                ),
                const SizedBox(width: 4),
                _WeekArrowButton(
                  tooltip: l10n.dashboardNextWeek,
                  icon: LucideIcons.chevronRight,
                  onPressed: () => _select(
                    selected.add(const Duration(days: 7)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: days.map((day) {
                final isSelected = _isSameDay(day, selected);
                final isToday = _isSameDay(day, today);
                final hasMarker = hasMarkerForDate(day);
                final weekdayLabel = DateFormatCache.format('E', day, locale);
                final shortLabel = weekdayLabel.length > 3
                    ? weekdayLabel.substring(0, 3)
                    : weekdayLabel;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(pillRadius),
                        onTap: () => _select(day),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? palette.accent
                                : isToday
                                    ? palette.accent.withValues(alpha: 0.10)
                                    : Colors.transparent,
                            borderRadius: BorderRadius.circular(pillRadius),
                            border: isToday && !isSelected
                                ? Border.all(
                                    color: palette.accent.withValues(alpha: 0.45),
                                    width: 1.2,
                                  )
                                : null,
                            boxShadow: isSelected && !palette.isDark
                                ? [
                                    BoxShadow(
                                      color: palette.accent.withValues(alpha: 0.24),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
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
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? palette.onAccent.withValues(alpha: 0.85)
                                      : isToday
                                          ? palette.accent
                                          : palette.textMuted,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: isSelected || isToday
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? palette.onAccent
                                      : palette.textPrimary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 5),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                width: hasMarker ? (isSelected ? 10 : 5) : 4,
                                height: 4,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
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
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekArrowButton extends StatelessWidget {
  const _WeekArrowButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    final radius = shape.chipRadius.clamp(6.0, 10.0);

    return Tooltip(
      message: tooltip,
      child: Material(
        color: palette.surfaceSubtle,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          borderRadius: BorderRadius.circular(radius),
          onTap: onPressed,
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              icon,
              size: 18,
              color: palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
