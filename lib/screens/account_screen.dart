import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/calendar_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';

/// Account profile, connected Google services, sync overview, and sign out.
class AccountScreen extends StatelessWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final tasks = context.watch<TasksController>();
    final calendar = context.watch<CalendarController>();
    final user = tasks.user;

    final displayName = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : 'Google Account';
    final email = user?.email ?? 'Not signed in';
    final initial = (displayName.isNotEmpty ? displayName : email)
        .substring(0, 1)
        .toUpperCase();

    final tasksSynced = tasks.lastSyncedAt != null
        ? 'Synced ${DateFormat('HH:mm').format(tasks.lastSyncedAt!)}'
        : 'Connected';
    final calendarStatus = calendar.needsPermission
        ? 'Permission needed'
        : calendar.lastSyncedAt != null
            ? 'Synced ${DateFormat('HH:mm').format(calendar.lastSyncedAt!)}'
            : '${calendar.calendars.length} calendar${calendar.calendars.length == 1 ? '' : 's'}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Account'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: palette.hairline),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.hairline),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: user?.photoUrl != null
                      ? Image.network(
                          user!.photoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Center(
                            child: Text(
                              initial,
                              style: theme.textTheme.titleMedium,
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            initial,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('CONNECTED SERVICES', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.hairline),
            ),
            child: Column(
              children: [
                _ServiceRow(
                  icon: Icons.check_circle_outline_rounded,
                  title: 'Google Tasks',
                  subtitle: tasksSynced,
                  statusColor: palette.success,
                  trailing: IconButton(
                    tooltip: 'Sync tasks',
                    icon: Icon(
                      Icons.sync_rounded,
                      size: 19,
                      color: palette.textSecondary,
                    ),
                    onPressed: tasks.isSyncing ? null : tasks.refreshAll,
                  ),
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                _ServiceRow(
                  icon: Icons.calendar_today_outlined,
                  title: 'Google Calendar',
                  subtitle: calendarStatus,
                  statusColor: calendar.needsPermission
                      ? palette.warning
                      : palette.success,
                  trailing: calendar.needsPermission
                      ? TextButton(
                          onPressed: calendar.isLoading
                              ? null
                              : calendar.grantCalendarAccess,
                          child: const Text('Connect'),
                        )
                      : IconButton(
                          tooltip: 'Sync calendar',
                          icon: Icon(
                            Icons.sync_rounded,
                            size: 19,
                            color: palette.textSecondary,
                          ),
                          onPressed:
                              calendar.isSyncing ? null : calendar.refresh,
                        ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('SYNC & PREFERENCES', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.hairline),
            ),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.schedule_rounded,
                  title: 'Background widget sync',
                  value: 'Every ${tasks.widgetConfig.syncIntervalMinutes} min',
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                _InfoRow(
                  icon: Icons.list_alt_rounded,
                  title: 'Task lists',
                  value: '${tasks.taskLists.length}',
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                _InfoRow(
                  icon: Icons.event_note_outlined,
                  title: 'Synced calendars',
                  value: '${calendar.calendars.length}',
                ),
              ],
            ),
          ),

          const SizedBox(height: 28),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.danger,
                side: BorderSide(color: palette.danger.withValues(alpha: 0.3)),
                backgroundColor: palette.dangerSurface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Sign out'),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Sign out?'),
                    content: const Text(
                      'Your Google Tasks and Calendar data will stop syncing until you sign in again.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.danger,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Sign out'),
                      ),
                    ],
                  ),
                );
                if (confirmed != true) return;
                calendar.clear();
                await tasks.signOut();
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceRow extends StatelessWidget {
  const _ServiceRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.statusColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color statusColor;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: palette.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        subtitle,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                          fontSize: 12,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: palette.surfaceSubtle,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 17, color: palette.textSecondary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textPrimary,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textSecondary,
              fontWeight: FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
