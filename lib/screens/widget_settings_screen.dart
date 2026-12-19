import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/widget_config.dart';
import '../providers/tasks_controller.dart';
import '../widgets/widget_preview_card.dart';

class WidgetSettingsScreen extends StatelessWidget {
  const WidgetSettingsScreen({super.key});

  Color _hexToColor(String hex) {
    final clean = hex.replaceFirst('#', '');
    final value = int.tryParse(clean, radix: 16) ?? 0x4F8CFF;
    return Color(0xFF000000 | value);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.watch<TasksController>();
    final config = controller.widgetConfig;
    final lists = controller.taskLists;
    final targetList = controller.widgetTargetList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Widget Customization'),
        actions: [
          IconButton(
            tooltip: 'Sync widget now',
            icon: const Icon(Icons.sync_rounded),
            onPressed: () async {
              await controller.pushCurrentToWidget();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Widget synced with Google Tasks')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          WidgetPreviewCard(
            listTitle: targetList?.title ?? 'My Tasks',
            tasks: controller.pendingTasks,
            config: config,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    final supported = await controller.pinWidgetToHomeScreen();
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          supported == true
                              ? 'Follow the launcher prompt to pin the widget.'
                              : 'Add "GTask Widget" manually from your home screen widgets.',
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.add_to_home_screen_rounded),
                  label: const Text('Pin to Home Screen'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const _SectionTitle('Task List on Widget'),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            initialValue: config.selectedTaskListId,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Follow active list in app'),
              ),
              ...lists.map(
                (list) => DropdownMenuItem<String?>(
                  value: list.id,
                  child: Text(list.title),
                ),
              ),
            ],
            onChanged: (value) {
              controller.updateWidgetConfig(
                value == null
                    ? config.copyWith(clearSelectedTaskList: true)
                    : config.copyWith(selectedTaskListId: value),
              );
            },
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Theme'),
          const SizedBox(height: 8),
          SegmentedButton<WidgetThemePreference>(
            segments: WidgetThemePreference.values
                .map(
                  (pref) => ButtonSegment<WidgetThemePreference>(
                    value: pref,
                    label: Text(pref.label),
                    icon: Icon(
                      switch (pref) {
                        WidgetThemePreference.dark => Icons.dark_mode_rounded,
                        WidgetThemePreference.light => Icons.light_mode_rounded,
                        WidgetThemePreference.system =>
                          Icons.brightness_auto_rounded,
                      },
                      size: 18,
                    ),
                  ),
                )
                .toList(),
            selected: {config.themePreference},
            onSelectionChanged: (selection) {
              controller.updateWidgetConfig(
                config.copyWith(themePreference: selection.first),
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const _SectionTitle('Background Opacity'),
              Text(
                '${(config.backgroundOpacity * 100).round()}%',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            min: 0.25,
            max: 1.0,
            divisions: 15,
            value: config.backgroundOpacity,
            onChanged: (value) {
              controller.updateWidgetConfig(
                config.copyWith(backgroundOpacity: value),
              );
            },
          ),
          const SizedBox(height: 12),
          const _SectionTitle('Accent Color'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: WidgetConfig.accentPresets.map((hex) {
              final color = _hexToColor(hex);
              final selected =
                  config.accentColorHex.toUpperCase() == hex.toUpperCase();
              return InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  controller.updateWidgetConfig(
                    config.copyWith(accentColorHex: hex),
                  );
                },
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: selected
                        ? Border.all(
                            color: theme.colorScheme.onSurface,
                            width: 3,
                          )
                        : null,
                  ),
                  child: selected
                      ? const Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: Colors.white,
                        )
                      : null,
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          const _SectionTitle('Display Options'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Compact mode'),
            subtitle: const Text('Fit more tasks on the widget'),
            value: config.compactMode,
            onChanged: (value) => controller.updateWidgetConfig(
              config.copyWith(compactMode: value),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show due dates'),
            value: config.showDueDate,
            onChanged: (value) => controller.updateWidgetConfig(
              config.copyWith(showDueDate: value),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show priority indicators'),
            value: config.showPriority,
            onChanged: (value) => controller.updateWidgetConfig(
              config.copyWith(showPriority: value),
            ),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show completed tasks'),
            value: config.showCompleted,
            onChanged: (value) => controller.updateWidgetConfig(
              config.copyWith(showCompleted: value),
            ),
          ),
          const SizedBox(height: 12),
          const _SectionTitle('Background Sync Interval'),
          const SizedBox(height: 8),
          SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 15, label: Text('15m')),
              ButtonSegment(value: 30, label: Text('30m')),
              ButtonSegment(value: 60, label: Text('60m')),
            ],
            selected: {config.syncIntervalMinutes},
            onSelectionChanged: (selection) {
              controller.updateWidgetConfig(
                config.copyWith(syncIntervalMinutes: selection.first),
                rescheduleSync: true,
              );
            },
          ),
          const SizedBox(height: 28),
          const Divider(),
          const SizedBox(height: 8),
          if (controller.user != null)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Text(
                  (controller.user!.displayName ?? controller.user!.email)
                      .substring(0, 1)
                      .toUpperCase(),
                ),
              ),
              title: Text(controller.user!.displayName ?? 'Google Account'),
              subtitle: Text(controller.user!.email),
              trailing: TextButton.icon(
                onPressed: () async {
                  await controller.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text('Sign out'),
              ),
            ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
    );
  }
}
