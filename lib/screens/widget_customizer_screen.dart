import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/task_item_model.dart';
import '../models/widget_config.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/modern_dropdown_field.dart';
import '../widgets/widget_preview_card.dart';

class WidgetCustomizerScreen extends StatefulWidget {
  const WidgetCustomizerScreen({
    super.key,
    required this.kind,
  });

  final WidgetKind kind;

  @override
  State<WidgetCustomizerScreen> createState() => _WidgetCustomizerScreenState();
}

class _WidgetCustomizerScreenState extends State<WidgetCustomizerScreen> {
  static const List<double> _opacityPresets = [0.0, 0.4, 0.65, 0.85, 1.0];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final controller = context.read<TasksController>();
      final focusListId = controller.focusTargetList?.id;
      if (focusListId != null) {
        controller.loadFocusListTasks(focusListId);
      }
    });
  }

  Future<void> _showCustomBackgroundDialog(
    TasksController controller,
    WidgetConfig config,
  ) async {
    final selectedHex = await showDialog<String>(
      context: context,
      builder: (_) => _CustomColorDialog(
        initialHex: config.backgroundColorHex ?? '#16181D',
      ),
    );
    if (selectedHex == null) return;
    await controller.updateWidgetConfig(
      config.copyWith(backgroundColorHex: selectedHex),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final controller = context.watch<TasksController>();
    final config = controller.widgetConfig;
    final kind = widget.kind;
    final lists = controller.taskLists;
    final targetList = controller.widgetTargetList;
    final focusList = controller.focusTargetList;
    final focusCandidates = controller.focusListTasks;
    final validFocusTaskId = focusCandidates.any(
      (t) => t.id == config.focusTaskId,
    )
        ? config.focusTaskId
        : null;
    final customBg = config.customBackgroundColor;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: Row(
          children: [
            Flexible(
              child: Text(
                kind.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: palette.surfaceSubtle,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: palette.hairline),
              ),
              child: Text(
                kind.sizeLabel,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.2,
                  color: palette.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Sync widget now',
            icon: const Icon(Icons.sync_rounded, size: 20),
            onPressed: () async {
              await controller.pushCurrentToWidget();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Widget synced')),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              kind.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: palette.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          WidgetPreviewCard(
            kind: kind,
            listTitle: targetList?.title ?? 'My Tasks',
            tasks: controller.allTasks,
            config: config,
            focusListTitle: focusList?.title ?? targetList?.title,
            focusTask: controller.focusTask,
            focusQueueCount: controller.focusQueue.length,
            quietFocusEntry: controller.quietFocusTopEntry,
            quietFocusCategoryTitle: controller.quietFocusCategoryTitle,
            notes: context.watch<NotesController>().allNotes,
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: FilledButton.icon(
              onPressed: () async {
                final supported = await controller.pinWidgetToHomeScreen(
                  kind: kind,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      supported == true
                          ? 'Follow the prompt to pin ${kind.title}.'
                          : 'Add "hihuu ${kind.title}" from your launcher widgets.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add_to_home_screen_rounded, size: 18),
              label: Text('Pin ${kind.title} to home screen'),
            ),
          ),
          const SizedBox(height: 24),
          const _SectionHeader('BACKGROUND'),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Background color',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (config.backgroundColorHex != null)
                          Text(
                            config.backgroundColorHex!.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textMuted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          )
                        else
                          Text(
                            'AUTO',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        _AutoBgSwatch(
                          selected: config.backgroundColorHex == null,
                          onTap: () => controller.updateWidgetConfig(
                            config.copyWith(clearBackgroundColor: true),
                          ),
                        ),
                        ...WidgetConfig.backgroundPresets.map((preset) {
                          final color =
                              WidgetConfig.tryParseHexColor(preset.hex) ??
                                  const Color(0xFF16181D);
                          final selected = config.backgroundColorHex
                                  ?.toUpperCase() ==
                              preset.hex.toUpperCase();
                          return Tooltip(
                            message: preset.name,
                            child: _ColorSwatch(
                              color: color,
                              selected: selected,
                              onTap: () => controller.updateWidgetConfig(
                                config.copyWith(backgroundColorHex: preset.hex),
                              ),
                            ),
                          );
                        }),
                        Tooltip(
                          message: 'Custom hex color',
                          child: _CustomHexButton(
                            active: customBg != null &&
                                !WidgetConfig.backgroundPresets.any(
                                  (p) =>
                                      p.hex.toUpperCase() ==
                                      config.backgroundColorHex?.toUpperCase(),
                                ),
                            color: customBg,
                            onTap: () =>
                                _showCustomBackgroundDialog(controller, config),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(color: palette.hairline),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Opacity',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        Text(
                          '${(config.backgroundOpacity * 100).round()}%',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: palette.textSecondary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 0.0,
                      max: 1.0,
                      divisions: 20,
                      value: config.backgroundOpacity.clamp(0.0, 1.0),
                      onChanged: (value) {
                        controller.updateWidgetConfig(
                          config.copyWith(backgroundOpacity: value),
                        );
                      },
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        for (final preset in _opacityPresets)
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: preset == _opacityPresets.last ? 0 : 6,
                              ),
                              child: _OpacityPresetButton(
                                label: '${(preset * 100).round()}%',
                                selected:
                                    (config.backgroundOpacity - preset).abs() <
                                        0.025,
                                onTap: () => controller.updateWidgetConfig(
                                  config.copyWith(backgroundOpacity: preset),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const _SectionHeader('APPEARANCE'),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Base theme',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (config.backgroundColorHex != null)
                          Text(
                            'Auto contrast active',
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: palette.textMuted,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<WidgetThemePreference>(
                      segments: WidgetThemePreference.values
                          .map(
                            (pref) => ButtonSegment<WidgetThemePreference>(
                              value: pref,
                              label: Text(pref.label),
                            ),
                          )
                          .toList(),
                      selected: {config.themePreference},
                      onSelectionChanged: (selection) {
                        controller.updateWidgetConfig(
                          config.copyWith(
                            themePreference: selection.first,
                            clearBackgroundColor: true,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              Divider(color: palette.hairline),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Accent color',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: WidgetConfig.accentPresets.map((hex) {
                        final color =
                            WidgetConfig.tryParseHexColor(hex) ??
                                const Color(0xFF4F8CFF);
                        final selected = config.accentColorHex.toUpperCase() ==
                            hex.toUpperCase();
                        return _ColorSwatch(
                          color: color,
                          selected: selected,
                          onTap: () {
                            controller.updateWidgetConfig(
                              config.copyWith(accentColorHex: hex),
                            );
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (kind == WidgetKind.quietFocus) ...[
            const SizedBox(height: 22),
            const _SectionHeader('QUIET FOCUS'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Category',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: 'Category',
                        value: lists.any(
                          (l) => l.id == config.quietFocusCategoryId,
                        )
                            ? config.quietFocusCategoryId
                            : null,
                        options: [
                          const AppDropdownOption<String?>(
                            value: null,
                            label: 'All Categories',
                          ),
                          ...lists.map(
                            (list) => AppDropdownOption<String?>(
                              value: list.id,
                              label: list.title,
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          controller.updateWidgetConfig(
                            value == null
                                ? config.copyWith(clearQuietFocusCategory: true)
                                : config.copyWith(quietFocusCategoryId: value),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Countdown trigger',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<QuietCountdownTrigger>(
                        sheetTitle: 'Countdown trigger',
                        value: config.quietCountdownTrigger,
                        options: QuietCountdownTrigger.values
                            .map(
                              (rule) =>
                                  AppDropdownOption<QuietCountdownTrigger>(
                                value: rule,
                                label: rule.label,
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          controller.updateWidgetConfig(
                            config.copyWith(quietCountdownTrigger: value),
                          );
                        },
                      ),
                      if (config.quietCountdownTrigger ==
                          QuietCountdownTrigger.custom) ...[
                        const SizedBox(height: 10),
                        _QuietCustomTriggerInput(
                          minutes: config.quietCustomTriggerMinutes,
                          onChanged: (mins) => controller.updateWidgetConfig(
                            config.copyWith(quietCustomTriggerMinutes: mins),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Divider(color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Countdown format',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<QuietCountdownFormat>(
                        segments: QuietCountdownFormat.values
                            .map(
                              (fmt) => ButtonSegment<QuietCountdownFormat>(
                                value: fmt,
                                label: Text(fmt.label),
                              ),
                            )
                            .toList(),
                        selected: {config.quietCountdownFormat},
                        onSelectionChanged: (selection) {
                          controller.updateWidgetConfig(
                            config.copyWith(
                              quietCountdownFormat: selection.first,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            const _SectionHeader('QUIET DISPLAY'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Alignment',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<QuietTextAlignment>(
                        segments: QuietTextAlignment.values
                            .map(
                              (align) => ButtonSegment<QuietTextAlignment>(
                                value: align,
                                label: Text(align.label),
                              ),
                            )
                            .toList(),
                        selected: {config.quietAlignment},
                        onSelectionChanged: (selection) {
                          controller.updateWidgetConfig(
                            config.copyWith(quietAlignment: selection.first),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Typography',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SegmentedButton<QuietTypography>(
                        segments: QuietTypography.values
                            .map(
                              (typo) => ButtonSegment<QuietTypography>(
                                value: typo,
                                label: Text(typo.label),
                              ),
                            )
                            .toList(),
                        selected: {config.quietTypography},
                        onSelectionChanged: (selection) {
                          controller.updateWidgetConfig(
                            config.copyWith(quietTypography: selection.first),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.hairline),
                _ToggleRow(
                  title: 'Show category label',
                  subtitle: 'Display list name next to the countdown',
                  value: config.quietShowCategoryLabel,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(quietShowCategoryLabel: value),
                  ),
                ),
              ],
            ),
          ] else if (kind == WidgetKind.focusTask) ...[
            const SizedBox(height: 22),
            const _SectionHeader('FOCUS PIN (AUTO-ADVANCE QUEUE)'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'List to monitor',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: 'List to monitor',
                        value: focusList?.id,
                        options: lists
                            .map(
                              (list) => AppDropdownOption<String?>(
                                value: list.id,
                                label: list.title,
                              ),
                            )
                            .toList(),
                        onChanged: (value) async {
                          if (value == null) return;
                          await controller.loadFocusListTasks(value);
                          await controller.updateWidgetConfig(
                            config.copyWith(
                              focusTaskListId: value,
                              clearFocusTaskId: true,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: palette.hairline),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pinned task (shows urgent red when overdue)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: 'Pinned task',
                        value: validFocusTaskId,
                        options: [
                          const AppDropdownOption<String?>(
                            value: null,
                            label: 'None selected',
                          ),
                          ...focusCandidates.map(
                            (task) => AppDropdownOption<String?>(
                              value: task.id,
                              label: task.title,
                              labelWidget: _FocusTaskMenuItem(task: task),
                            ),
                          ),
                        ],
                        onChanged: (value) {
                          controller.updateWidgetConfig(
                            value == null
                                ? config.copyWith(clearFocusTaskId: true)
                                : config.copyWith(
                                    focusTaskListId: focusList?.id,
                                    focusTaskId: value,
                                  ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else if (kind == WidgetKind.timeNow ||
              kind == WidgetKind.timeNowSquare) ...[
            const SizedBox(height: 22),
            const _SectionHeader('TYPOGRAPHY'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Clock font',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            config.timeNowFont.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: TimeNowFont.values.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          mainAxisExtent: 58,
                        ),
                        itemBuilder: (_, index) {
                          final font = TimeNowFont.values[index];
                          return _TimeNowFontButton(
                            font: font,
                            selected: config.timeNowFont == font,
                            onTap: () => controller.updateWidgetConfig(
                              config.copyWith(timeNowFont: font),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ] else ...[
            const SizedBox(height: 22),
            const _SectionHeader('SOURCE LIST'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ModernDropdownField<String?>(
                    sheetTitle: 'Source list',
                    value: config.selectedTaskListId,
                    options: [
                      const AppDropdownOption<String?>(
                        value: null,
                        label: 'Follow active list',
                      ),
                      ...lists.map(
                        (list) => AppDropdownOption<String?>(
                          value: list.id,
                          label: list.title,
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
                ),
              ],
            ),
          ],
          if (kind != WidgetKind.quietFocus &&
              kind != WidgetKind.timeNow &&
              kind != WidgetKind.timeNowSquare) ...[
            const SizedBox(height: 22),
            const _SectionHeader('DISPLAY'),
            const SizedBox(height: 8),
            _SettingsCard(
              children: [
                _ToggleRow(
                  title: 'Compact density',
                  subtitle: 'Show more tasks in less space',
                  value: config.compactMode,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(compactMode: value),
                  ),
                ),
                Divider(color: palette.hairline),
                _ToggleRow(
                  title: 'Due dates',
                  value: config.showDueDate,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showDueDate: value),
                  ),
                ),
                Divider(color: palette.hairline),
                _ToggleRow(
                  title: 'Priority rings',
                  value: config.showPriority,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showPriority: value),
                  ),
                ),
                Divider(color: palette.hairline),
                _ToggleRow(
                  title: 'Completed tasks',
                  value: config.showCompleted,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showCompleted: value),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          const _SectionHeader('SYNC INTERVAL'),
          const SizedBox(height: 8),
          _SettingsCard(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: SegmentedButton<int>(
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
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: 36,
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? palette.textPrimary : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: palette.hairline,
              width: 0.9,
            ),
          ),
        ),
      ),
    );
  }
}

class _AutoBgSwatch extends StatelessWidget {
  const _AutoBgSwatch({
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Tooltip(
      message: 'Auto (follow base theme)',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          width: 36,
          height: 36,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? palette.textPrimary : Colors.transparent,
              width: 1.8,
            ),
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Row(
                  children: [
                    Expanded(child: ColoredBox(color: Color(0xFF16181D))),
                    Expanded(child: ColoredBox(color: Color(0xFFFFFFFF))),
                  ],
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.hairline, width: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CustomHexButton extends StatelessWidget {
  const _CustomHexButton({
    required this.active,
    required this.color,
    required this.onTap,
  });

  final bool active;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: 36,
        height: 36,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: active ? palette.textPrimary : Colors.transparent,
            width: 1.8,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: active && color != null ? color : palette.surfaceSubtle,
            shape: BoxShape.circle,
            border: Border.all(color: palette.hairline, width: 0.9),
          ),
          child: Icon(
            Icons.colorize_rounded,
            size: 15,
            color: active && color != null
                ? (color!.computeLuminance() < 0.45
                    ? Colors.white
                    : const Color(0xFF151514))
                : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _OpacityPresetButton extends StatelessWidget {
  const _OpacityPresetButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: selected ? palette.textPrimary : palette.surfaceSubtle,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selected ? palette.textPrimary : palette.hairline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: selected ? palette.surface : palette.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeNowFontButton extends StatelessWidget {
  const _TimeNowFontButton({
    required this.font,
    required this.selected,
    required this.onTap,
  });

  final TimeNowFont font;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fgColor = selected ? palette.surface : palette.textPrimary;
    final labelColor = selected
        ? palette.surface.withValues(alpha: 0.85)
        : palette.textSecondary;
    return Material(
      color: selected ? palette.textPrimary : palette.surfaceSubtle,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? palette.textPrimary : palette.hairline,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '09:42',
                maxLines: 1,
                style: TextStyle(
                  fontFamily: font.flutterFontFamily,
                  fontSize: 15,
                  fontWeight: font.flutterFontWeight,
                  fontStyle: font.flutterFontStyle,
                  letterSpacing: -0.4 * font.clockLetterSpacingFactor,
                  height: 1.05,
                  color: fgColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 3),
              Text(
                font.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomColorDialog extends StatefulWidget {
  const _CustomColorDialog({required this.initialHex});

  final String initialHex;

  @override
  State<_CustomColorDialog> createState() => _CustomColorDialogState();
}

class _CustomColorDialogState extends State<_CustomColorDialog> {
  late final TextEditingController _hexController;
  late double _r;
  late double _g;
  late double _b;

  @override
  void initState() {
    super.initState();
    final initial = WidgetConfig.tryParseHexColor(widget.initialHex) ??
        const Color(0xFF16181D);
    _r = (initial.r * 255).roundToDouble();
    _g = (initial.g * 255).roundToDouble();
    _b = (initial.b * 255).roundToDouble();
    _hexController = TextEditingController(text: _currentHex);
  }

  String get _currentHex {
    final r = _r.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = _g.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = _b.round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${r.toUpperCase()}${g.toUpperCase()}${b.toUpperCase()}';
  }

  Color get _currentColor =>
      Color.fromARGB(255, _r.round(), _g.round(), _b.round());

  void _syncHexField() {
    final hex = _currentHex;
    if (_hexController.text.toUpperCase() != hex) {
      _hexController.text = hex;
      _hexController.selection = TextSelection.collapsed(offset: hex.length);
    }
  }

  void _onHexChanged(String value) {
    final parsed = WidgetConfig.tryParseHexColor(value);
    if (parsed == null) return;
    setState(() {
      _r = (parsed.r * 255).roundToDouble();
      _g = (parsed.g * 255).roundToDouble();
      _b = (parsed.b * 255).roundToDouble();
    });
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final preview = _currentColor;
    final textOnPreview =
        preview.computeLuminance() < 0.45 ? Colors.white : const Color(0xFF151514);

    return AlertDialog(
      title: const Text('Custom background'),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 60,
              decoration: BoxDecoration(
                color: preview,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.hairline),
              ),
              alignment: Alignment.center,
              child: Text(
                _currentHex,
                style: TextStyle(
                  color: textOnPreview,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  letterSpacing: 0.8,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _hexController,
              decoration: const InputDecoration(
                labelText: 'Hex color',
                hintText: '#16181D',
                isDense: true,
              ),
              textCapitalization: TextCapitalization.characters,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[#0-9a-fA-F]')),
                LengthLimitingTextInputFormatter(7),
              ],
              onChanged: _onHexChanged,
            ),
            const SizedBox(height: 12),
            _RgbSlider(
              label: 'R',
              value: _r,
              activeColor: const Color(0xFFEF4444),
              onChanged: (v) {
                setState(() => _r = v);
                _syncHexField();
              },
            ),
            _RgbSlider(
              label: 'G',
              value: _g,
              activeColor: const Color(0xFF10B981),
              onChanged: (v) {
                setState(() => _g = v);
                _syncHexField();
              },
            ),
            _RgbSlider(
              label: 'B',
              value: _b,
              activeColor: const Color(0xFF3B82F6),
              onChanged: (v) {
                setState(() => _b = v);
                _syncHexField();
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_currentHex),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}

class _RgbSlider extends StatelessWidget {
  const _RgbSlider({
    required this.label,
    required this.value,
    required this.activeColor,
    required this.onChanged,
  });

  final String label;
  final double value;
  final Color activeColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        SizedBox(
          width: 18,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: palette.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: activeColor,
              overlayColor: activeColor.withValues(alpha: 0.12),
            ),
            child: Slider(
              min: 0,
              max: 255,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '${value.round()}',
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: 12,
              color: palette.textMuted,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _FocusTaskMenuItem extends StatelessWidget {
  const _FocusTaskMenuItem({required this.task});

  final TaskItemModel task;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Text(
            task.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              decoration:
                  task.isCompleted ? TextDecoration.lineThrough : null,
              color: task.isCompleted ? palette.textMuted : null,
            ),
          ),
        ),
        if (!task.isCompleted && task.isOverdue) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'URGENT',
              style: TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Switch(
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuietCustomTriggerInput extends StatefulWidget {
  const _QuietCustomTriggerInput({
    required this.minutes,
    required this.onChanged,
  });

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  State<_QuietCustomTriggerInput> createState() =>
      _QuietCustomTriggerInputState();
}

class _QuietCustomTriggerInputState extends State<_QuietCustomTriggerInput> {
  late bool _useHours;
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _useHours = widget.minutes >= 60 && widget.minutes % 60 == 0;
    final initialValue = _useHours ? widget.minutes ~/ 60 : widget.minutes;
    _controller = TextEditingController(text: initialValue.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _emit(String raw) {
    final parsed = int.tryParse(raw.trim());
    if (parsed == null || parsed <= 0) return;
    final mins = (_useHours ? parsed * 60 : parsed).clamp(1, 10080);
    widget.onChanged(mins);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              isDense: true,
              hintText: _useHours ? 'Hours before due' : 'Minutes before due',
            ),
            onSubmitted: _emit,
            onChanged: _emit,
          ),
        ),
        const SizedBox(width: 10),
        SegmentedButton<bool>(
          segments: const [
            ButtonSegment<bool>(value: false, label: Text('min')),
            ButtonSegment<bool>(value: true, label: Text('hr')),
          ],
          selected: {_useHours},
          onSelectionChanged: (selection) {
            final nextHours = selection.first;
            if (nextHours == _useHours) return;
            setState(() {
              _useHours = nextHours;
              final current = int.tryParse(_controller.text.trim()) ?? 45;
              final nextDisplay = nextHours
                  ? (current / 60).ceil().clamp(1, 168)
                  : (current * 60).clamp(1, 10080);
              _controller.text = nextDisplay.toString();
            });
            _emit(_controller.text);
          },
        ),
      ],
    );
  }
}
