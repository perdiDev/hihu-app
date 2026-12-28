import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/task_alarm_config.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';

class AlarmSettingsScreen extends StatefulWidget {
  const AlarmSettingsScreen({super.key});

  @override
  State<AlarmSettingsScreen> createState() => _AlarmSettingsScreenState();
}

class _AlarmSettingsScreenState extends State<AlarmSettingsScreen> {
  static const _leadPresets = [
    (minutes: 0, label: 'At time'),
    (minutes: 15, label: '15m'),
    (minutes: 30, label: '30m'),
    (minutes: 60, label: '1h'),
  ];

  static const _snoozePresets = [
    (minutes: 5, label: '5m'),
    (minutes: 10, label: '10m'),
    (minutes: 15, label: '15m'),
    (minutes: 30, label: '30m'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<TasksController>().refreshAlarmPermissions();
      }
    });
  }

  Future<void> _pickDefaultTime(
    BuildContext context,
    TasksController controller,
  ) async {
    final config = controller.alarmConfig;
    final picked = await showTimePicker(
      context: context,
      initialTime: config.defaultTime,
    );
    if (picked == null || !mounted) return;
    await controller.updateAlarmConfig(
      config.copyWith(defaultHour: picked.hour, defaultMinute: picked.minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final controller = context.watch<TasksController>();
    final config = controller.alarmConfig;
    final perms = controller.alarmPermissions;
    final upcoming = controller.scheduledAlarms;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Alarms & reminders'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
        children: [
          if (!perms.allGranted) ...[
            _PermissionBanner(
              permissions: perms,
              onRequestNotifications: () async {
                final granted = await controller.requestNotificationPermission();
                if (!granted && context.mounted) {
                  await controller.openNotificationSettings();
                }
              },
              onOpenExactAlarm: controller.openExactAlarmSettings,
            ),
            const SizedBox(height: 16),
          ],

          // Master toggle card
          Container(
            decoration: shape.cardDecoration(palette),
            padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: config.enabled
                        ? palette.accent.withValues(alpha: 0.14)
                        : palette.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    config.enabled
                        ? Icons.alarm_on_rounded
                        : Icons.alarm_off_rounded,
                    size: 19,
                    color: config.enabled ? palette.accent : palette.textMuted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Task alarms',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        config.enabled
                            ? '${upcoming.length} upcoming scheduled'
                            : 'Paused',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: config.enabled,
                  onChanged: (value) async {
                    if (value && !perms.notificationsGranted) {
                      await controller.requestNotificationPermission();
                    }
                    await controller.updateAlarmConfig(
                      config.copyWith(enabled: value),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text('SCHEDULE DEFAULTS', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Notify before deadline',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _SegmentedRow(
                        options: _leadPresets,
                        selectedValue: config.defaultRemindBeforeMinutes,
                        onSelected: (minutes) => controller.updateAlarmConfig(
                          config.copyWith(defaultRemindBeforeMinutes: minutes),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.hairline),
                InkWell(
                  onTap: () => _pickDefaultTime(context, controller),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'All-day task alarm time',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: palette.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Used for tasks with a due date and no time',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          config.defaultTimeFormatted,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: palette.accent,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: palette.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Only tasks with time',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Skip date-only tasks',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: config.onlyTimedTasks,
                        onChanged: (value) => controller.updateAlarmConfig(
                          config.copyWith(onlyTimedTasks: value),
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
            child: Text('BEHAVIOR', style: theme.textTheme.labelSmall),
          ),
          Container(
            decoration: shape.cardDecoration(palette),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Snooze duration',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: palette.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _SegmentedRow(
                        options: _snoozePresets,
                        selectedValue: config.snoozeMinutes,
                        onSelected: (minutes) => controller.updateAlarmConfig(
                          config.copyWith(snoozeMinutes: minutes),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Exact alarm clock mode',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: palette.textPrimary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Wakes device reliably during Doze',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: palette.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch.adaptive(
                        value: config.useAlarmClock,
                        onChanged: (value) => controller.updateAlarmConfig(
                          config.copyWith(useAlarmClock: value),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: palette.hairline),
                InkWell(
                  onTap: () async {
                    await controller.sendTestAlarm();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Test alarm notification sent'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                          color: palette.accent,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          'Send test alarm',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: palette.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (upcoming.isNotEmpty) ...[
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Text(
                'UPCOMING (${upcoming.length})',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            Container(
              decoration: shape.cardDecoration(palette),
              child: Column(
                children: [
                  for (var i = 0; i < upcoming.take(8).length; i++) ...[
                    if (i > 0) Divider(height: 1, color: palette.hairline),
                    _UpcomingAlarmRow(alarm: upcoming[i]),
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

class _PermissionBanner extends StatelessWidget {
  const _PermissionBanner({
    required this.permissions,
    required this.onRequestNotifications,
    required this.onOpenExactAlarm,
  });

  final AlarmPermissionStatus permissions;
  final VoidCallback onRequestNotifications;
  final VoidCallback onOpenExactAlarm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final shape = context.shape;
    final missingNotif = !permissions.notificationsGranted;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: shape.cardDecoration(
        palette,
        colorOverride: palette.warning.withValues(alpha: 0.1),
        borderColorOverride: palette.warning.withValues(alpha: 0.35),
        showShadow: false,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.warning_amber_rounded,
            size: 20,
            color: palette.warning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  missingNotif
                      ? 'Notification permission required'
                      : 'Exact alarm permission needed',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  missingNotif
                      ? 'Allow notifications so task reminders can alert you.'
                      : 'Allow exact alarms so reminders ring on time.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    backgroundColor: palette.surface,
                    minimumSize: const Size(0, 34),
                  ),
                  onPressed:
                      missingNotif ? onRequestNotifications : onOpenExactAlarm,
                  child: Text(missingNotif ? 'Allow' : 'Open settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  const _SegmentedRow({
    required this.options,
    required this.selectedValue,
    required this.onSelected,
  });

  final List<({int minutes, String label})> options;
  final int selectedValue;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: options.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        final selected = item.minutes == selectedValue;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == options.length - 1 ? 0 : 6),
            child: GestureDetector(
              onTap: () => onSelected(item.minutes),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutCubic,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? palette.accent.withValues(alpha: 0.14)
                      : palette.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? palette.accent : palette.hairline,
                  ),
                ),
                child: Text(
                  item.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: selected ? palette.accent : palette.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _UpcomingAlarmRow extends StatelessWidget {
  const _UpcomingAlarmRow({required this.alarm});

  final ScheduledTaskAlarm alarm;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final formatted = DateFormat('EEE, d MMM · HH:mm').format(alarm.triggerAt);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            size: 16,
            color: palette.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              alarm.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: palette.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(
            formatted,
            style: theme.textTheme.bodySmall?.copyWith(
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
