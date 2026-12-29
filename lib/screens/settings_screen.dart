import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../l10n/app_localizations.dart';
import '../providers/calendar_controller.dart';
import '../providers/locale_controller.dart';
import '../providers/tasks_controller.dart';
import '../providers/theme_controller.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../widgets/note_lock_dialog.dart';
import '../widgets/theme_preview_card.dart';
import 'active_sessions_screen.dart';
import 'alarm_settings_screen.dart';
import 'app_icon_settings_screen.dart';
import 'backup_screen.dart';
import 'navbar_settings_screen.dart';
import 'onboarding_screen.dart';
import 'theme_settings_screen.dart';
import 'widget_settings_screen.dart';

/// Unified Settings screen: theme & appearance preview, account profile,
/// connected Google services, sync overview, and sign out.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  String _modeLabel(AppLocalizations l10n, ThemeMode mode) {
    switch (mode) {
      case ThemeMode.system:
        return l10n.settingsThemeModeSystem;
      case ThemeMode.light:
        return l10n.settingsThemeModeLight;
      case ThemeMode.dark:
        return l10n.settingsThemeModeDark;
    }
  }

  String _localeLabel(AppLocalizations l10n, Locale? locale) {
    switch (locale?.languageCode) {
      case 'en':
        return l10n.languageEnglish;
      case 'id':
        return l10n.languageIndonesian;
      default:
        return l10n.languageSystem;
    }
  }

  Future<void> _showLanguagePicker(
    BuildContext context,
    LocaleController localeController,
  ) async {
    final l10n = AppLocalizations.of(context);
    final options = <(Locale?, String)>[
      (null, l10n.languageSystem),
      (const Locale('en'), l10n.languageEnglish),
      (const Locale('id'), l10n.languageIndonesian),
    ];
    final current = localeController.locale?.languageCode;

    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final palette = dialogContext.palette;
        return AlertDialog(
          title: Text(l10n.languagePickerTitle),
          contentPadding: const EdgeInsets.only(top: 12, bottom: 8),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: options.map((entry) {
              final locale = entry.$1;
              final label = entry.$2;
              final value = locale?.languageCode ?? 'system';
              final isSelected = (current ?? 'system') == value;
              return ListTile(
                onTap: () => Navigator.of(dialogContext).pop(value),
                title: Text(
                  label,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    color: isSelected ? palette.accent : palette.textPrimary,
                  ),
                ),
                trailing: isSelected
                    ? Icon(Icons.check_rounded, color: palette.accent, size: 20)
                    : null,
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.commonCancel),
            ),
          ],
        );
      },
    );

    if (selected == null) return;
    await localeController.setLocale(
      selected == 'system' ? null : Locale(selected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final tasks = context.watch<TasksController>();
    final calendar = context.watch<CalendarController>();
    final localeController = context.watch<LocaleController>();
    final themeConfig = context.watch<ThemeController>().config;
    final user = tasks.user;
    final session = tasks.session;

    final displayName = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : (session != null
            ? session.effectiveDisplayName
            : l10n.settingsGoogleAccount);
    final email = user?.email ?? session?.email ?? l10n.settingsNotSignedIn;
    final photoUrl = user?.photoUrl ?? session?.photoUrl;
    final initial = (displayName.isNotEmpty ? displayName : email)
        .substring(0, 1)
        .toUpperCase();

    final tasksSynced = tasks.lastSyncedAt != null
        ? l10n.syncSyncedAt(DateFormat('HH:mm').format(tasks.lastSyncedAt!))
        : l10n.settingsConnected;
    final calendarStatus = calendar.needsPermission
        ? l10n.settingsPermissionNeeded
        : calendar.lastSyncedAt != null
            ? l10n.syncSyncedAt(
                DateFormat('HH:mm').format(calendar.lastSyncedAt!),
              )
            : calendar.calendars.length == 1
                ? l10n.settingsCalendarCount(calendar.calendars.length)
                : l10n.settingsCalendarsCount(calendar.calendars.length);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          MediaQuery.paddingOf(context).bottom + 32,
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
                        tasks.isLocalGuest ? l10n.settingsLocalModeBadge : email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (tasks.isLocalGuest)
                  FilledButton.tonal(
                    onPressed: tasks.isLoading ? null : () => tasks.signIn(),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l10n.settingsConnectGoogle),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.settingsAppearanceSection,
              style: theme.textTheme.labelSmall,
            ),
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
                                      l10n.settingsThemeTitle,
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
                                  '${themeConfig.preset.badge} · ${_modeLabel(l10n, themeConfig.themeMode)}'
                                  '${themeConfig.hasCustomColors ? ' · ${l10n.settingsThemeCustomColors}' : ''}',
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
                      builder: (_) => const NavbarSettingsScreen(),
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
                          Icons.view_week_outlined,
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
                              l10n.navbarSettingsTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.navbarSettingsSubtitle,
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
                onTap: () => _showLanguagePicker(context, localeController),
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
                          Icons.language_rounded,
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
                              l10n.languageTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _localeLabel(l10n, localeController.locale),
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
                              l10n.settingsAppIconTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.settingsAppIconSubtitle,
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
                              l10n.settingsWidgetTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                color: palette.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              l10n.settingsWidgetSubtitle,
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
            child: Text(
              l10n.settingsConnectedServicesSection,
              style: theme.textTheme.labelSmall,
            ),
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
                      l10n.settingsSessionExpired,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: tasks.isLoading ? null : tasks.signIn,
                    child: Text(l10n.settingsReconnect),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  _ServiceRow(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Google Tasks',
                    subtitle: tasksSynced,
                    statusColor: palette.success,
                    trailing: IconButton(
                      tooltip: l10n.settingsSyncTasksTooltip,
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
                            child: Text(l10n.settingsConnect),
                          )
                        : IconButton(
                            tooltip: l10n.settingsSyncCalendarTooltip,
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
                      title: Text(l10n.settingsActiveDevicesTitle),
                      subtitle: Text(l10n.settingsActiveDevicesSubtitle),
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
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.settingsRemindersSection,
              style: theme.textTheme.labelSmall,
            ),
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
                              l10n.settingsAlarmsTitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              !tasks.alarmPermissions.allGranted
                                  ? l10n.settingsPermissionNeeded
                                  : tasks.alarmConfig.enabled
                                      ? l10n.settingsAlarmsOnCount(
                                          tasks.scheduledAlarmCount,
                                        )
                                      : l10n.settingsAlarmsOff,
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
            child: Text(
              l10n.settingsSyncSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.schedule_rounded,
                  title: l10n.settingsBackgroundSyncTitle,
                  value: l10n.settingsEveryMinutes(
                    tasks.widgetConfig.syncIntervalMinutes,
                  ),
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                _InfoRow(
                  icon: Icons.list_alt_rounded,
                  title: l10n.settingsTaskListsTitle,
                  value: '${tasks.taskLists.length}',
                ),
                Divider(height: 1, color: palette.hairline, indent: 54),
                _InfoRow(
                  icon: Icons.event_note_outlined,
                  title: l10n.settingsSyncedCalendarsTitle,
                  value: '${calendar.calendars.length}',
                ),
                if (tasks.pendingSyncCount > 0) ...[
                  Divider(height: 1, color: palette.hairline, indent: 54),
                  _InfoRow(
                    icon: Icons.cloud_upload_outlined,
                    title: l10n.settingsOfflineQueueTitle,
                    value: l10n.settingsPendingChanges(tasks.pendingSyncCount),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              l10n.settingsDataBackupSection,
              style: theme.textTheme.labelSmall,
            ),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Material(
              type: MaterialType.transparency,
              shape: shape.outlinedBorder(shape.cardRadius),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.cloud_done_outlined,
                      size: 20,
                      color: palette.textSecondary,
                    ),
                    title: Text(l10n.backupRestoreTitle),
                    subtitle: Text(l10n.backupRestoreSubtitle),
                    trailing: Icon(
                      Icons.chevron_right_rounded,
                      color: palette.textMuted,
                      size: 20,
                    ),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BackupScreen(),
                        ),
                      );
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
                    title: Text(l10n.settingsViewOnboardingTitle),
                    subtitle: Text(l10n.settingsViewOnboardingSubtitle),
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
              label: Text(l10n.settingsSignOut),
              onPressed: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(l10n.settingsSignOutTitle),
                    content: Text(l10n.settingsSignOutMessage),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: Text(l10n.commonCancel),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.danger,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(l10n.settingsSignOut),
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
    final l10n = AppLocalizations.of(context);
    if (nextValue) {
      final verified = await NoteLockService.authenticateWithBiometrics(
        reason: l10n.noteLockBioReason,
        requireEnabled: false,
      );
      if (!verified) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.noteLockBioFailed)),
        );
        return;
      }
    }
    await NoteLockService.setBiometricEnabled(nextValue);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextValue ? l10n.noteLockBioEnabled : l10n.noteLockBioDisabled,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
          title: Text(l10n.noteLockTitle),
          subtitle: Text(
            _enabled == null
                ? l10n.noteLockChecking
                : enabled
                    ? _biometricEnabled
                        ? l10n.noteLockActiveBio
                        : l10n.noteLockActivePin
                    : l10n.noteLockInactive,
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
                SnackBar(content: Text(l10n.noteLockDisabledMsg)),
              );
            } else {
              final saved = await NoteLockDialog.promptSetPin(context);
              if (!saved || !context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.noteLockEnabledMsg)),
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
            title: Text(l10n.noteLockBioTitle),
            subtitle: Text(l10n.noteLockBioSubtitle),
            value: _biometricEnabled,
            onChanged: _toggleBiometric,
          ),
        ],
      ],
    );
  }
}

