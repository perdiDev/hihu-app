import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../providers/calendar_controller.dart';
import '../providers/habits_controller.dart';
import '../providers/journals_controller.dart';
import '../providers/locale_controller.dart';
import '../providers/nickname_controller.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../providers/theme_controller.dart';
import '../services/note_lock_service.dart';
import '../theme/app_theme.dart';
import '../widgets/font_picker_sheet.dart';
import '../widgets/nickname_prompt_sheet.dart';
import '../widgets/note_lock_dialog.dart';
import '../widgets/theme_preview_card.dart';
import 'active_sessions_screen.dart';
import 'alarm_settings_screen.dart';
import 'app_icon_settings_screen.dart';
import 'backup_screen.dart';
import 'integrations_screen.dart';
import 'navbar_settings_screen.dart';
import 'notification_sounds_screen.dart';
import 'onboarding_screen.dart';
import 'theme_settings_screen.dart';
import 'trash_screen.dart';
import 'widget_settings_screen.dart';
import 'wrapped_screen.dart';

/// Unified Settings screen organized into calm inset grouped sections:
/// Account, Appearance, General & Reminders, Sync & Services,
/// Security & Privacy, Data & Backup, and About & Help.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const String _appVersion = '1.0.0';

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
                    ? Icon(LucideIcons.check, color: palette.accent, size: 20)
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

  Future<void> _editNickname(
    BuildContext context,
    NicknameController nicknameController,
    TasksController tasks,
  ) async {
    final l10n = AppLocalizations.of(context);
    final suggested = tasks.isLocalGuest
        ? null
        : NicknameController.suggestFromDisplayName(
            tasks.user?.displayName ?? tasks.session?.displayName,
          );
    final result = await NicknamePromptSheet.show(
      context,
      initialNickname: nicknameController.nickname,
      suggestedName: suggested,
      isFirstTime: false,
    );
    if (result == null || !context.mounted) return;
    await nicknameController.setNickname(
      result.nickname,
      markPromptedForUserId: tasks.currentUserId,
      isLocalGuest: tasks.isLocalGuest,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result.nickname.trim().isEmpty
              ? l10n.nicknameClearedFeedback
              : l10n.nicknameSavedFeedback,
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(
    BuildContext context,
    TasksController tasks,
    CalendarController calendar,
  ) async {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;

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
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final tasks = context.watch<TasksController>();
    final calendar = context.watch<CalendarController>();
    final notes = context.watch<NotesController>();
    final habits = context.watch<HabitsController>();
    final journals = context.watch<JournalsController>();
    final totalTrashCount = tasks.trashedCount +
        notes.trashedCount +
        habits.trashedCount +
        journals.trashedCount;
    final localeController = context.watch<LocaleController>();
    final nicknameController = NicknameController.maybeOf(context);
    final themeController = context.watch<ThemeController>();
    final themeConfig = themeController.config;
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

    final alarmNeedsPerm = !tasks.alarmPermissions.allGranted;
    final alarmSubtitle = alarmNeedsPerm
        ? l10n.settingsPermissionNeeded
        : tasks.alarmConfig.enabled
            ? l10n.settingsAlarmsOnCount(tasks.scheduledAlarmCount)
            : l10n.settingsAlarmsOff;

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
          // Profile Header Card
          _ProfileCard(
            displayName: displayName,
            subtitle: tasks.isLocalGuest ? l10n.settingsLocalModeBadge : email,
            photoUrl: photoUrl,
            initial: initial,
            isLocalGuest: tasks.isLocalGuest,
            isLoading: tasks.isLoading,
            connectLabel: l10n.settingsConnectGoogle,
            onConnect: () => tasks.signIn(),
          ),

          // 1. APPEARANCE (single cohesive inset card)
          _SettingsSection(
            title: l10n.settingsAppearanceSection,
            children: [
              InkWell(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ThemeSettingsScreen(),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const _SettingsIconBadge(
                            icon: LucideIcons.palette,
                            tone: _IconBadgeTone.accent,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        l10n.settingsThemeTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: palette.textPrimary,
                                        ),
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
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(
                                          shape.chipRadius.clamp(4, 8),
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
                                  '${themeConfig.preset.badge} · '
                                  '${_modeLabel(l10n, themeConfig.themeMode)}'
                                  '${themeConfig.hasCustomColors ? ' · ${l10n.settingsThemeCustomColors}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: palette.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            LucideIcons.chevronRight,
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
              _SettingsTile(
                icon: LucideIcons.type,
                title: l10n.settingsFontTitle,
                valueText: FontPickerSheet.fontLabel(
                  l10n,
                  themeConfig.fontPreset,
                ),
                onTap: () async {
                  final picked = await FontPickerSheet.show(
                    context,
                    currentFont: themeConfig.fontPreset,
                  );
                  if (picked != null) {
                    await themeController.setFontPreset(picked);
                  }
                },
              ),
              _SettingsTile(
                icon: LucideIcons.layoutGrid,
                title: l10n.settingsAppIconTitle,
                subtitle: l10n.settingsAppIconSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AppIconSettingsScreen(),
                  ),
                ),
              ),
              _SettingsTile(
                icon: LucideIcons.columns3,
                title: l10n.navbarSettingsTitle,
                subtitle: l10n.navbarSettingsSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NavbarSettingsScreen(),
                  ),
                ),
              ),
              _SettingsTile(
                icon: LucideIcons.layoutGrid,
                title: l10n.settingsWidgetTitle,
                subtitle: l10n.settingsWidgetSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const WidgetSettingsScreen(),
                  ),
                ),
              ),
            ],
          ),

          // 2. GENERAL & REMINDERS
          _SettingsSection(
            title: l10n.settingsGeneralSection,
            children: [
              if (nicknameController != null)
                _SettingsTile(
                  icon: LucideIcons.badgeCheck,
                  iconTone: nicknameController.hasNickname
                      ? _IconBadgeTone.accent
                      : _IconBadgeTone.neutral,
                  title: l10n.nicknameEditTitle,
                  valueText: nicknameController.nickname ?? l10n.nicknameNotSet,
                  onTap: () =>
                      _editNickname(context, nicknameController, tasks),
                ),
              _SettingsTile(
                icon: LucideIcons.globe,
                title: l10n.languageTitle,
                valueText: _localeLabel(l10n, localeController.locale),
                onTap: () => _showLanguagePicker(context, localeController),
              ),
              _SettingsTile(
                icon: tasks.alarmConfig.enabled
                    ? LucideIcons.alarmClockCheck
                    : LucideIcons.alarmClockOff,
                iconTone: alarmNeedsPerm
                    ? _IconBadgeTone.warning
                    : tasks.alarmConfig.enabled
                        ? _IconBadgeTone.accent
                        : _IconBadgeTone.neutral,
                title: l10n.settingsAlarmsTitle,
                subtitle: alarmSubtitle,
                subtitleColor:
                    alarmNeedsPerm ? palette.warning : palette.textMuted,
                tabularSubtitle: true,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AlarmSettingsScreen(),
                  ),
                ),
              ),
              _SettingsTile(
                icon: LucideIcons.sparkles,
                iconTone: _IconBadgeTone.accent,
                title: l10n.wrappedTitle,
                subtitle: l10n.wrappedSettingsSubtitle,
                onTap: () => WrappedScreen.open(context),
              ),
              _SettingsTile(
                icon: LucideIcons.music,
                iconTone: _IconBadgeTone.accent,
                title: l10n.soundSettingsTitle,
                subtitle: l10n.soundSettingsSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NotificationSoundsScreen(),
                  ),
                ),
              ),
            ],
          ),

          // 3. SYNC & SERVICES (connected accounts + compact metrics)
          _SettingsSection(
            title: l10n.settingsSyncOverviewSection,
            banner: tasks.needsReauth
                ? _ReauthBanner(
                    message: l10n.settingsSessionExpired,
                    actionLabel: l10n.settingsReconnect,
                    onAction: tasks.isLoading ? null : tasks.signIn,
                  )
                : null,
            children: [
              _ServiceRow(
                icon: LucideIcons.circleCheck,
                title: 'Google Tasks',
                subtitle: tasksSynced,
                statusColor: palette.success,
                isSyncing: tasks.isSyncing,
                syncTooltip: l10n.settingsSyncTasksTooltip,
                onSync: tasks.refreshAll,
              ),
              _ServiceRow(
                icon: LucideIcons.calendar,
                title: 'Google Calendar',
                subtitle: calendarStatus,
                statusColor: calendar.needsPermission
                    ? palette.warning
                    : palette.success,
                isSyncing: calendar.isSyncing,
                syncTooltip: l10n.settingsSyncCalendarTooltip,
                onSync: calendar.needsPermission ? null : calendar.refresh,
                actionWidget: calendar.needsPermission
                    ? TextButton(
                        onPressed: calendar.isLoading
                            ? null
                            : calendar.grantCalendarAccess,
                        child: Text(l10n.settingsConnect),
                      )
                    : null,
              ),
              _SyncMetricsStrip(
                items: [
                  (
                    l10n.settingsSyncIntervalShort,
                    l10n.settingsMinutesShort(
                      tasks.widgetConfig.syncIntervalMinutes,
                    ),
                  ),
                  (
                    l10n.settingsListsShort,
                    '${tasks.taskLists.length}',
                  ),
                  (
                    l10n.settingsCalendarsShort,
                    '${calendar.calendars.length}',
                  ),
                ],
              ),
              if (tasks.pendingSyncCount > 0)
                _SettingsTile(
                  icon: LucideIcons.cloudUpload,
                  iconTone: _IconBadgeTone.warning,
                  title: l10n.settingsOfflineQueueTitle,
                  valueText: l10n.settingsPendingChanges(
                    tasks.pendingSyncCount,
                  ),
                  valueColor: palette.warning,
                  tabularValue: true,
                  showChevron: false,
                ),
            ],
          ),

          // 4. SECURITY & PRIVACY
          _SettingsSection(
            title: l10n.settingsSecuritySection,
            children: [
              const _NoteLockSettingsTile(),
              if (tasks.isBackendAuthEnabled)
                _SettingsTile(
                  icon: LucideIcons.monitorSmartphone,
                  title: l10n.settingsActiveDevicesTitle,
                  subtitle: l10n.settingsActiveDevicesSubtitle,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ActiveSessionsScreen(),
                    ),
                  ),
                ),
            ],
          ),

          // 5. DATA & BACKUP
          _SettingsSection(
            title: l10n.settingsDataBackupSection,
            children: [
              if (tasks.isBackendAuthEnabled)
                _SettingsTile(
                  icon: LucideIcons.plug,
                  title: 'Integrasi',
                  subtitle: 'Google Tasks & Google Calendar (opsional)',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const IntegrationsScreen(),
                    ),
                  ),
                ),
              _SettingsTile(
                icon: LucideIcons.cloudCheck,
                title: l10n.backupRestoreTitle,
                subtitle: l10n.backupRestoreSubtitle,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const BackupScreen(),
                  ),
                ),
              ),
              _SettingsTile(
                icon: LucideIcons.trash2,
                title: l10n.trashTitle,
                subtitle: l10n.trashSettingsSubtitle,
                valueText: totalTrashCount > 0
                    ? l10n.trashSettingsCount(totalTrashCount)
                    : l10n.trashSettingsEmpty,
                tabularValue: true,
                onTap: () => TrashScreen.open(context),
              ),
            ],
          ),

          // 6. ABOUT & HELP
          _SettingsSection(
            title: l10n.settingsAboutSection,
            children: [
              _SettingsTile(
                icon: LucideIcons.bookOpen,
                title: l10n.settingsViewOnboardingTitle,
                subtitle: l10n.settingsViewOnboardingSubtitle,
                onTap: () => OnboardingScreen.open(context),
              ),
              _SettingsTile(
                icon: LucideIcons.info,
                title: l10n.settingsAppVersionTitle,
                valueText: _appVersion,
                tabularValue: true,
                showChevron: false,
              ),
            ],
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
              icon: const Icon(LucideIcons.logOut, size: 18),
              label: Text(l10n.settingsSignOut),
              onPressed: () => _confirmSignOut(context, tasks, calendar),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.displayName,
    required this.subtitle,
    required this.photoUrl,
    required this.initial,
    required this.isLocalGuest,
    required this.isLoading,
    required this.connectLabel,
    required this.onConnect,
  });

  final String displayName;
  final String subtitle;
  final String? photoUrl;
  final String initial;
  final bool isLocalGuest;
  final bool isLoading;
  final String connectLabel;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: shape.cardDecoration(palette),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: shape.cardDecoration(
              palette,
              radiusOverride: shape.buttonRadius.clamp(6, 18),
              colorOverride: palette.surfaceSubtle,
              showShadow: false,
            ),
            clipBehavior: Clip.antiAlias,
            child: photoUrl != null && photoUrl!.isNotEmpty
                ? Image.network(
                    photoUrl!,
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
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (isLocalGuest) ...[
            const SizedBox(width: 12),
            FilledButton.tonal(
              onPressed: isLoading ? null : onConnect,
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                visualDensity: VisualDensity.compact,
              ),
              child: Text(connectLabel),
            ),
          ],
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({
    required this.title,
    required this.children,
    this.banner,
  });

  final String title;
  final List<Widget> children;
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    final dividedChildren = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        dividedChildren.add(
          Divider(height: 1, color: palette.hairline, indent: 60),
        );
      }
      dividedChildren.add(children[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.labelSmall,
          ),
        ),
        if (banner != null) ...[
          banner!,
          const SizedBox(height: 10),
        ],
        Container(
          decoration: shape.cardDecoration(palette),
          child: Material(
            type: MaterialType.transparency,
            shape: shape.outlinedBorder(shape.cardRadius),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: dividedChildren,
            ),
          ),
        ),
      ],
    );
  }
}

enum _IconBadgeTone { neutral, accent, warning }

class _SettingsIconBadge extends StatelessWidget {
  const _SettingsIconBadge({
    required this.icon,
    this.tone = _IconBadgeTone.neutral,
  });

  final IconData icon;
  final _IconBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;

    final Color bg;
    final Color fg;
    switch (tone) {
      case _IconBadgeTone.accent:
        bg = palette.accent.withValues(alpha: 0.12);
        fg = palette.accent;
      case _IconBadgeTone.warning:
        bg = palette.warning.withValues(alpha: 0.12);
        fg = palette.warning;
      case _IconBadgeTone.neutral:
        bg = palette.surfaceSubtle;
        fg = palette.textSecondary;
    }

    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(shape.chipRadius.clamp(4, 10)),
      ),
      child: Icon(icon, size: 18, color: fg),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    this.iconTone = _IconBadgeTone.neutral,
    this.subtitle,
    this.subtitleColor,
    this.tabularSubtitle = false,
    this.valueText,
    this.valueColor,
    this.tabularValue = false,
    this.showChevron = true,
    this.onTap,
  });

  final IconData icon;
  final _IconBadgeTone iconTone;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final bool tabularSubtitle;
  final String? valueText;
  final Color? valueColor;
  final bool tabularValue;
  final bool showChevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            _SettingsIconBadge(icon: icon, tone: iconTone),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: palette.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: subtitleColor ?? palette.textMuted,
                        fontSize: 12,
                        fontFeatures: tabularSubtitle
                            ? const [FontFeature.tabularFigures()]
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (valueText != null) ...[
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Text(
                  valueText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: valueColor ?? palette.textMuted,
                    fontWeight: FontWeight.w500,
                    fontFeatures: tabularValue
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ),
            ],
            if (showChevron) ...[
              const SizedBox(width: 4),
              Icon(
                LucideIcons.chevronRight,
                color: palette.textMuted,
                size: 20,
              ),
            ],
          ],
        ),
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}

class _ReauthBanner extends StatelessWidget {
  const _ReauthBanner({
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  final String message;
  final String actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: shape.cardDecoration(
        palette,
        colorOverride: palette.warning.withValues(alpha: 0.12),
        borderColorOverride: palette.warning.withValues(alpha: 0.35),
        showShadow: false,
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.triangleAlert,
            size: 20,
            color: palette.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          TextButton(
            onPressed: onAction,
            child: Text(actionLabel),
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
    required this.isSyncing,
    required this.syncTooltip,
    this.onSync,
    this.actionWidget,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color statusColor;
  final bool isSyncing;
  final String syncTooltip;
  final VoidCallback? onSync;
  final Widget? actionWidget;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 8, 11),
      child: Row(
        children: [
          _SettingsIconBadge(icon: icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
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
                        maxLines: 1,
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
          if (actionWidget != null)
            actionWidget!
          else
            IconButton(
              tooltip: syncTooltip,
              icon: isSyncing
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.accent,
                      ),
                    )
                  : Icon(
                      LucideIcons.refreshCw,
                      size: 19,
                      color: palette.textSecondary,
                    ),
              onPressed: isSyncing ? null : onSync,
            ),
        ],
      ),
    );
  }
}

class _SyncMetricsStrip extends StatelessWidget {
  const _SyncMetricsStrip({required this.items});

  final List<(String label, String value)> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0)
                VerticalDivider(
                  width: 16,
                  thickness: 1,
                  color: palette.hairline,
                ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      items[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: palette.textPrimary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].$1,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: palette.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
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
    final bioEnabled = enabled && await NoteLockService.isBiometricEnabled();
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

  Future<void> _onTapLock() async {
    final l10n = AppLocalizations.of(context);
    final isEnabled = await NoteLockService.isEnabled();
    if (!mounted) return;
    if (isEnabled) {
      final verified = await NoteLockDialog.promptVerifyPin(context);
      if (!verified || !mounted) return;
      await NoteLockService.disable();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noteLockDisabledMsg)),
      );
    } else {
      final saved = await NoteLockDialog.promptSetPin(context);
      if (!saved || !mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.noteLockEnabledMsg)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    final enabled = _enabled == true;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _SettingsTile(
          icon: enabled ? LucideIcons.lock : LucideIcons.lock,
          iconTone: enabled ? _IconBadgeTone.accent : _IconBadgeTone.neutral,
          title: l10n.noteLockTitle,
          subtitle: _enabled == null
              ? l10n.noteLockChecking
              : enabled
                  ? _biometricEnabled
                      ? l10n.noteLockActiveBio
                      : l10n.noteLockActivePin
                  : l10n.noteLockInactive,
          onTap: _onTapLock,
        ),
        if (enabled && _biometricAvailable) ...[
          Divider(height: 1, color: palette.hairline, indent: 60),
          InkWell(
            onTap: () => _toggleBiometric(!_biometricEnabled),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
              child: Row(
                children: [
                  _SettingsIconBadge(
                    icon: LucideIcons.fingerprint,
                    tone: _biometricEnabled
                        ? _IconBadgeTone.accent
                        : _IconBadgeTone.neutral,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.noteLockBioTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.noteLockBioSubtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: palette.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Switch(
                    value: _biometricEnabled,
                    onChanged: _toggleBiometric,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
