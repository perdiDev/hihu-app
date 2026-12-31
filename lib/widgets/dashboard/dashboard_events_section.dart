import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/calendar_event_model.dart';
import '../../models/nav_tab.dart';
import '../../providers/calendar_controller.dart';
import '../../screens/main_shell.dart';
import '../../theme/app_theme.dart';
import '../../utils/date_format_cache.dart';
import '../app_feedback.dart';
import '../calendar_event_sheet.dart';
import 'dashboard_section_header.dart';

/// Displays Google Calendar events scheduled for [selectedDate] on Beranda.
class DashboardEventsSection extends StatelessWidget {
  const DashboardEventsSection({
    super.key,
    required this.selectedDate,
  });

  final DateTime selectedDate;

  static const int _maxVisible = 4;

  Future<void> _createEvent(
    BuildContext context,
    CalendarController calController,
  ) async {
    final l10n = AppLocalizations.of(context);
    if (calController.needsPermission) {
      AppFeedback.showInfo(context, l10n.calendarPermissionNeededForEvent);
      await calController.grantCalendarAccess();
      return;
    }
    final writable = calController.writableCalendars;
    if (writable.isEmpty) {
      AppFeedback.showInfo(context, l10n.calendarNoWritable);
      return;
    }
    final result = await CalendarEventSheet.show(
      context,
      calendars: writable,
      initialDate: selectedDate,
    );
    if (result == null) return;
    await calController.createEvent(
      calendarId: result.calendarId,
      title: result.title,
      start: result.start,
      end: result.end,
      isAllDay: result.isAllDay,
      description: result.description,
      location: result.location,
    );
  }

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
    final cal = context.watch<CalendarController>();

    final events = cal.eventsForDay(selectedDate);
    final shown = events.take(_maxVisible).toList();
    final remaining = events.length - shown.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DashboardSectionHeader(
          icon: LucideIcons.calendar,
          title: l10n.navCalendar,
          badgeText: events.isNotEmpty ? '${events.length}' : null,
          onAdd: cal.needsPermission ? null : () => _createEvent(context, cal),
          addTooltip: l10n.dashboardSpeedDialEvent,
          actionLabel: l10n.dashboardSeeAll,
          onAction: () => MainShell.switchToTab(context, AppNavTab.calendar),
        ),
        const SizedBox(height: 10),
        Container(
          decoration: shape.cardDecoration(palette),
          clipBehavior: Clip.antiAlias,
          child: cal.needsPermission
              ? DashboardEmptyState(
                  icon: LucideIcons.calendar,
                  message: l10n.calendarConnectTitle,
                  actionLabel: l10n.dashboardConnectCalendar,
                  onAction: cal.isLoading ? null : cal.grantCalendarAccess,
                )
              : shown.isEmpty
                  ? DashboardEmptyState(
                      icon: LucideIcons.calendarCheck,
                      message: l10n.dashboardNoEvents,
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
    final shape = context.shape;
    final theme = Theme.of(context);
    final timeLabel = event.isAllDay
        ? 'ALL DAY'
        : DateFormatCache.format('HH:mm', event.start);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Container(
              width: 3.5,
              height: event.location.isNotEmpty ? 32 : 22,
              decoration: BoxDecoration(
                color: event.accentColor,
                borderRadius: BorderRadius.circular(999),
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
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (event.location.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(
                          LucideIcons.mapPin,
                          size: 12,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            event.location,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: palette.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(shape.chipRadius.clamp(6, 10)),
              ),
              child: Text(
                timeLabel,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: event.isAllDay ? 9.5 : 11.5,
                  fontWeight: FontWeight.w700,
                  color: palette.textSecondary,
                  letterSpacing: event.isAllDay ? 0.5 : 0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
