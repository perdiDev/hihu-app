import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/calendar_controller.dart';
import '../providers/focus_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../providers/theme_controller.dart';
import '../services/backend_auth_client.dart';
import '../services/backup_service.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../widgets/note_lock_dialog.dart';
import '../widgets/theme_preview_card.dart';
import 'active_sessions_screen.dart';
import 'alarm_settings_screen.dart';
import 'app_icon_settings_screen.dart';
import 'onboarding_screen.dart';
import 'theme_settings_screen.dart';
import 'widget_settings_screen.dart';

/// Unified Settings screen: theme & appearance preview, account profile,
/// connected Google services, sync overview, and sign out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _modeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return 'System';
      case ThemeMode.light:
        return 'Light';
      case ThemeMode.dark:
        return 'Dark';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final tasks = context.watch<TasksController>();
    final calendar = context.watch<CalendarController>();
    final themeConfig = context.watch<ThemeController>().config;
    final user = tasks.user;
    final session = tasks.session;

    final displayName = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : (session != null ? session.effectiveDisplayName : 'Google Account');
    final email = user?.email ?? session?.email ?? 'Not signed in';
    final photoUrl = user?.photoUrl ?? session?.photoUrl;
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
        title: const Text('Setting'),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          shape.navHeight + 36,
        ),
        children: [
          // Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: shape.cardDecoration(palette),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: shape.cardDecoration(
                    palette,
                    radiusOverride: shape.buttonRadius.clamp(4, 18),
                    colorOverride: palette.surfaceSubtle,
                    showShadow: false,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: photoUrl != null && photoUrl.isNotEmpty
                      ? Image.network(
                          photoUrl,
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
            child: Text('APPEARANCE', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ThemeSettingsScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: shape.cardDecoration(
                              palette,
                              radiusOverride: shape.chipRadius.clamp(3, 12),
                              colorOverride:
                                  palette.accent.withValues(alpha: 0.14),
                              borderColorOverride:
                                  palette.accent.withValues(alpha: 0.3),
                              showShadow: false,
                            ),
                            child: Icon(
                              Icons.palette_outlined,
                              size: 18,
                              color: palette.accent,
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
                                      'Theme',
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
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
                                        color: palette.accent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(
                                          shape.chipRadius,
                                        ),
                                      ),
                                      child: Text(
                                        themeConfig.preset.name,
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                          color: palette.accent,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${themeConfig.preset.badge} · ${_modeLabel(themeConfig.themeMode)}'
                                  '${themeConfig.hasCustomColors ? ' · Custom colors' : ''}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: palette.textMuted,
                            size: 20,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      IgnorePointer(
                        child: ThemeMiniAppPreview(
                          palette: palette,
                          shape: shape,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AppIconSettingsScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: shape.cardDecoration(
                          palette,
                          radiusOverride: shape.chipRadius.clamp(3, 12),
                          colorOverride: palette.accent.withValues(alpha: 0.14),
                          borderColorOverride:
                              palette.accent.withValues(alpha: 0.3),
                          showShadow: false,
                        ),
                        child: Icon(
                          Icons.apps_rounded,
                          size: 18,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'App icon',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pilih 9 variasi icon dino',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const WidgetSettingsScreen(),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: shape.cardDecoration(
                          palette,
                          radiusOverride: shape.chipRadius.clamp(3, 12),
                          colorOverride: palette.accent.withValues(alpha: 0.14),
                          borderColorOverride:
                              palette.accent.withValues(alpha: 0.3),
                          showShadow: false,
                        ),
                        child: Icon(
                          Icons.widgets_outlined,
                          size: 18,
                          color: palette.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Widget',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Atur tampilan dan ukuran widget layar utama',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('CONNECTED SERVICES', style: theme.textTheme.labelSmall),
          ),
          if (tasks.needsReauth) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: shape.cardDecoration(
                palette,
                colorOverride: palette.warning.withValues(alpha: 0.12),
                borderColorOverride: palette.warning.withValues(alpha: 0.35),
                showShadow: false,
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 20,
                    color: palette.warning,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Google session expired. Reconnect to resume sync.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: tasks.isLoading ? null : tasks.signIn,
                    child: const Text('Reconnect'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: shape.cardDecoration(palette),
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
                if (tasks.isBackendAuthEnabled) ...[
                  Divider(height: 1, color: palette.hairline, indent: 54),
                  ListTile(
                    leading: Icon(
                      Icons.devices_rounded,
                      size: 20,
                      color: palette.textSecondary,
                    ),
                    title: const Text('Perangkat aktif'),
                    subtitle: const Text('Kelola & cabut sesi login perangkat lain'),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: palette.textMuted,
                      size: 20,
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ActiveSessionsScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('REMINDERS & ALARMS', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              color: Colors.transparent,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AlarmSettingsScreen(),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: tasks.alarmConfig.enabled
                              ? palette.accent.withValues(alpha: 0.14)
                              : palette.surfaceSubtle,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(
                          tasks.alarmConfig.enabled
                              ? Icons.alarm_on_rounded
                              : Icons.alarm_off_rounded,
                          size: 18,
                          color: tasks.alarmConfig.enabled
                              ? palette.accent
                              : palette.textMuted,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Alarms & reminders',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              !tasks.alarmPermissions.allGranted
                                  ? 'Permission needed'
                                  : tasks.alarmConfig.enabled
                                      ? 'On · ${tasks.scheduledAlarmCount} upcoming'
                                      : 'Off',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: !tasks.alarmPermissions.allGranted
                                    ? palette.warning
                                    : palette.textMuted,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: palette.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('SYNC & PREFERENCES', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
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
                if (tasks.pendingSyncCount > 0) ...[
                  Divider(height: 1, color: palette.hairline, indent: 54),
                  _InfoRow(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Antrean sync offline',
                    value: '${tasks.pendingSyncCount} perubahan',
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('DATA & BACKUP', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                const _CloudBackupSettingsTile(),
                Divider(height: 1, color: palette.hairline, indent: 54),
                ListTile(
                  leading: Icon(
                    Icons.upload_file_rounded,
                    size: 20,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Export backup (JSON)'),
                  subtitle: const Text('Salin backup notes & sesi fokus'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: () async {
                    final uid = tasks.currentUserId;
                    if (uid == null) return;
                    final jsonStr =
                        await BackupService().exportBackupJson(uid);
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Backup JSON disalin ke clipboard.'),
                      ),
                    );
                  },
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                ListTile(
                  leading: Icon(
                    Icons.download_rounded,
                    size: 20,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Import backup (JSON)'),
                  subtitle: const Text('Pulihkan dari teks JSON'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: () async {
                    final uid = tasks.currentUserId;
                    if (uid == null) return;
                    final ctrl = TextEditingController();
                    final raw = await showDialog<String>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Import Backup JSON'),
                        content: TextField(
                          controller: ctrl,
                          maxLines: 6,
                          decoration: const InputDecoration(
                            hintText: 'Tempel JSON backup di sini...',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            child: const Text('Batal'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(ctx).pop(ctrl.text.trim()),
                            child: const Text('Import'),
                          ),
                        ],
                      ),
                    );
                    ctrl.dispose();
                    if (raw == null || raw.isEmpty) return;
                    try {
                      final result =
                          await BackupService().importBackupJson(uid, raw);
                      if (!context.mounted) return;
                      await context
                          .read<NotesController>()
                          .initializeIfNeeded(userId: uid);
                      if (!context.mounted) return;
                      await context.read<FocusController>().refreshStats();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Berhasil import ${result.notesCount} note & ${result.focusSessionsCount} sesi fokus.',
                          ),
                        ),
                      );
                    } catch (e) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Gagal import backup: $e')),
                      );
                    }
                  },
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                const _NoteLockSettingsTile(),
                Divider(height: 1, color: palette.hairline, indent: 54),
                ListTile(
                  leading: Icon(
                    Icons.auto_stories_outlined,
                    size: 20,
                    color: palette.textSecondary,
                  ),
                  title: const Text('Lihat Onboarding'),
                  subtitle: const Text('Panduan singkat fitur aplikasi'),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: palette.textMuted,
                    size: 20,
                  ),
                  onTap: () => OnboardingScreen.open(context),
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
                side: BorderSide(
                  color: palette.danger.withValues(alpha: 0.35),
                  width: shape.borderWidth,
                ),
                backgroundColor: palette.dangerSurface,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: shape.outlinedBorder(shape.buttonRadius.clamp(2, 24)),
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
    final shape = context.shape;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.chipRadius.clamp(3, 12),
              colorOverride: palette.surfaceSubtle,
              showShadow: false,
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
    final shape = context.shape;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.chipRadius.clamp(3, 12),
              colorOverride: palette.surfaceSubtle,
              showShadow: false,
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

class _NoteLockSettingsTile extends StatefulWidget {
  const _NoteLockSettingsTile();

  @override
  State<_NoteLockSettingsTile> createState() => _NoteLockSettingsTileState();
}

class _NoteLockSettingsTileState extends State<_NoteLockSettingsTile> {
  bool? _enabled;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;

  @override
  void initState() {
    super.initState();
    NoteLockService.stateVersion.addListener(_loadStatus);
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final enabled = await NoteLockService.isEnabled();
    final bioAvailable = await NoteLockService.isBiometricAvailable();
    final bioEnabled =
        enabled && await NoteLockService.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _biometricAvailable = bioAvailable;
      _biometricEnabled = bioEnabled;
    });
  }

  @override
  void dispose() {
    NoteLockService.stateVersion.removeListener(_loadStatus);
    super.dispose();
  }

  Future<void> _toggleBiometric(bool nextValue) async {
    if (nextValue) {
      final verified = await NoteLockService.authenticateWithBiometrics(
        reason: 'Verifikasi biometrik untuk mengaktifkan fitur ini',
        requireEnabled: false,
      );
      if (!verified) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Verifikasi biometrik dibatalkan atau gagal.'),
          ),
        );
        return;
      }
    }
    await NoteLockService.setBiometricEnabled(nextValue);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextValue
              ? 'Buka Notes dengan biometrik diaktifkan.'
              : 'Buka Notes dengan biometrik dinonaktifkan.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = _enabled == true;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: Icon(
            enabled ? Icons.lock_rounded : Icons.lock_outline_rounded,
            size: 20,
            color: enabled ? palette.accent : palette.textSecondary,
          ),
          title: const Text('PIN Lock Notes'),
          subtitle: Text(
            _enabled == null
                ? 'Memeriksa status...'
                : enabled
                    ? _biometricEnabled
                        ? 'Aktif · PIN & Biometrik'
                        : 'Aktif · Catatan pribadi terlindungi PIN'
                    : 'Nonaktif · Kunci catatan pribadi dengan PIN',
          ),
          trailing: Icon(
            Icons.chevron_right_rounded,
            color: palette.textMuted,
            size: 20,
          ),
          onTap: () async {
            final isEnabled = await NoteLockService.isEnabled();
            if (!context.mounted) return;
            if (isEnabled) {
              final verified = await NoteLockDialog.promptVerifyPin(context);
              if (!verified || !context.mounted) return;
              await NoteLockService.disable();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN Lock Notes dinonaktifkan.'),
                ),
              );
            } else {
              final saved = await NoteLockDialog.promptSetPin(context);
              if (!saved || !context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('PIN Lock Notes berhasil diaktifkan.'),
                ),
              );
            }
          },
        ),
        if (enabled && _biometricAvailable) ...[
          Divider(height: 1, color: palette.hairline, indent: 54),
          SwitchListTile(
            secondary: Icon(
              Icons.fingerprint_rounded,
              size: 20,
              color: _biometricEnabled ? palette.accent : palette.textSecondary,
            ),
            title: const Text('Buka dengan Biometrik'),
            subtitle: const Text('Sidik jari / wajah (PIN tetap sebagai cadangan)'),
            value: _biometricEnabled,
            onChanged: _toggleBiometric,
          ),
        ],
      ],
    );
  }
}

class _CloudBackupSettingsTile extends StatefulWidget {
  const _CloudBackupSettingsTile();

  @override
  State<_CloudBackupSettingsTile> createState() =>
      _CloudBackupSettingsTileState();
}

class _CloudBackupSettingsTileState extends State<_CloudBackupSettingsTile> {
  CloudBackupMetadata? _meta;
  bool _loadingMeta = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadMetadata();
    });
  }

  Future<void> _loadMetadata() async {
    final tasks = context.read<TasksController>();
    if (!tasks.isBackendAuthEnabled || !tasks.isSignedIn) return;
    setState(() {
      _loadingMeta = true;
      _error = null;
    });
    try {
      final meta = await tasks.getCloudBackupMetadata();
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _loadingMeta = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is BackendAuthException ? e.message : e.toString();
        _loadingMeta = false;
      });
    }
  }

  Future<void> _upload() async {
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _busy) return;
    setState(() => _busy = true);
    try {
      final payloadJson = await BackupService().exportBackupJson(uid);
      final parsed = BackupService.parseAndValidateBackupJson(uid, payloadJson);
      final meta = await tasks.uploadCloudBackup(
        payloadJson: payloadJson,
        version: BackupService.formatVersion,
        notesCount: parsed.notes.length,
        focusSessionsCount: parsed.focusSessions.length,
      );
      if (!mounted) return;
      setState(() {
        _meta = meta;
        _error = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Backup terenkripsi tersimpan di Cloudflare (${meta.notesCount} note, ${meta.formattedSize}).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal upload backup cloud: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    final tasks = context.read<TasksController>();
    final uid = tasks.currentUserId;
    if (uid == null || _busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pulihkan dari Cloudflare?'),
        content: const Text(
          'Notes dan sesi fokus dari backup cloud akan digabungkan ke perangkat ini.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Pulihkan'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final data = await tasks.downloadCloudBackup();
      final result = await BackupService().importBackupJson(uid, data.payload);
      if (!mounted) return;
      setState(() => _meta = data.metadata);
      await context.read<NotesController>().initializeIfNeeded(userId: uid);
      if (!mounted) return;
      await context.read<FocusController>().refreshStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Berhasil pulihkan ${result.notesCount} note & ${result.focusSessionsCount} sesi fokus.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memulihkan backup cloud: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final tasks = context.read<TasksController>();
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus backup cloud?'),
        content: const Text(
          'Salinan backup di Cloudflare Worker akan dihapus permanen. Data lokal tetap aman.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await tasks.deleteCloudBackup();
      if (!mounted) return;
      setState(() => _meta = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup cloud dihapus.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus backup cloud: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks = context.watch<TasksController>();
    final palette = context.palette;

    if (!tasks.isBackendAuthEnabled) {
      return ListTile(
        leading: Icon(
          Icons.cloud_off_rounded,
          size: 20,
          color: palette.textMuted,
        ),
        title: const Text('Backup Cloud (Cloudflare)'),
        subtitle: const Text('Backend Cloudflare belum dikonfigurasi'),
      );
    }

    final meta = _meta;
    final String subtitle;
    if (_loadingMeta) {
      subtitle = 'Memeriksa backup cloud...';
    } else if (_error != null) {
      subtitle = _error!;
    } else if (meta != null) {
      final localTime = DateFormat('d MMM, HH:mm').format(meta.updatedAt.toLocal());
      subtitle =
          'Terakhir: $localTime · ${meta.notesCount} note · ${meta.formattedSize}';
    } else {
      subtitle = 'Belum ada backup terenkripsi di Cloudflare';
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          leading: Icon(
            Icons.cloud_done_outlined,
            size: 20,
            color: meta != null ? palette.accent : palette.textSecondary,
          ),
          title: const Text('Backup Cloud (Cloudflare)'),
          subtitle: Text(subtitle),
          trailing: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : IconButton(
                  tooltip: 'Segarkan status backup',
                  icon: Icon(
                    Icons.refresh_rounded,
                    size: 18,
                    color: palette.textSecondary,
                  ),
                  onPressed: _loadingMeta ? null : _loadMetadata,
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(54, 0, 14, 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              FilledButton.tonalIcon(
                onPressed: _busy ? null : _upload,
                icon: const Icon(Icons.cloud_upload_outlined, size: 16),
                label: const Text('Backup'),
              ),
              OutlinedButton.icon(
                onPressed: (_busy || meta == null) ? null : _restore,
                icon: const Icon(Icons.cloud_download_outlined, size: 16),
                label: const Text('Pulihkan'),
              ),
              if (meta != null)
                TextButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: palette.danger,
                  ),
                  label: Text(
                    'Hapus',
                    style: TextStyle(color: palette.danger),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
