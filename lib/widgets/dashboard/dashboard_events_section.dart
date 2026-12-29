import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../l10n/app_localizations.dart';
import '../../models/calendar_event_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/calendar_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../calendar_event_sheet.dart';

/// Displays Google Calendar events scheduled for [selectedDate] on Beranda.
class DashboardEventsSection extends StatelessWidget {
  const DashboardEventsSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  static const int _maxVisible = 4;

  Future<void> _openEvent(
    BuildContext context,
    CalendarController calController,
    CalendarEventModel event,
  ) async {
    final available = event.isReadOnly
        ? calController.calendars
        : calController.writableCalendars;
    if (available.isEmpty) return;

    final result = await CalendarEventSheet.show(
      context,
      calendars: available,
      initialDate: selectedDate,
      existingEvent: event,
    );
    if (result == null) return;

    if (result.action == CalendarSheetAction.delete) {
      await calController.deleteEvent(event);
      return;
    }

    await calController.updateEvent(
      event.copyWith(
        title: result.title,
        start: result.start,
        end: result.end,
        isAllDay: result.isAllDay,
        description: result.description,
        location: result.location,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final theme = Theme.of(context);
    final cal = context.watch<CalendarController>();

    final events = cal.eventsForDay(selectedDate);
    final shown = events.take(_maxVisible).toList();
    final remaining = events.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              l10n.navCalendar,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: palette.textPrimary,
              ),
            ),
            if (events.isNotEmpty) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${events.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
              ),
            ],
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () =>
                  MainShell.switchToTab(context, AppNavTab.calendar),
              child: Text(
                l10n.dashboardSeeAll,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: palette.accent,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: cal.needsPermission
              ? Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 20,
                        color: palette.textMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.calendarConnectTitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed:
                            cal.isLoading ? null : cal.grantCalendarAccess,
                        child: Text(
                          l10n.dashboardConnectCalendar,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : shown.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_available_outlined,
                            size: 20,
                            color: palette.textMuted,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n.dashboardNoEvents,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (var i = 0; i < shown.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: 1,
                              indent: 14,
                              endIndent: 14,
                              color: palette.hairline,
                            ),
                          _CompactEventRow(
                            event: shown[i],
                            onTap: () => _openEvent(context, cal, shown[i]),
                          ),
                        ],
                        if (remaining > 0) ...[
                          Divider(height: 1, color: palette.hairline),
                          InkWell(
                            onTap: () => MainShell.switchToTab(
                              context,
                              AppNavTab.calendar,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                child: Text(
                                  l10n.dashboardMoreItems(remaining),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: palette.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
        ),
      ],
    );
  }
}

class _CompactEventRow extends StatelessWidget {
  const _CompactEventRow({
    required this.event,
    required this.onTap,
  });

  final CalendarEventModel event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    final timeLabel = event.isAllDay
        ? 'ALL DAY'
        : DateFormat('HH:mm').format(event.start);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 22,
              decoration: BoxDecoration(
                color: event.accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (event.location.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      event.location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: palette.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              timeLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: event.isAllDay ? 9.5 : 11.5,
                fontWeight: event.isAllDay ? FontWeight.w700 : FontWeight.w600,
                color: palette.textMuted,
                letterSpacing: event.isAllDay ? 0.5 : 0,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
