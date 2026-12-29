import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../models/widget_config.dart';
import '../providers/notes_controller.dart';
import '../providers/tasks_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/modern_dropdown_field.dart';
import '../widgets/widget_customizer/custom_color_dialog.dart';
import '../widgets/widget_customizer/customizer_controls.dart';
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
      builder: (_) => CustomColorDialog(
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
          const CustomizerSectionHeader('BACKGROUND'),
          const SizedBox(height: 8),
          CustomizerSettingsCard(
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
                        CustomizerAutoBgSwatch(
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
                            child: CustomizerColorSwatch(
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
                          child: CustomizerCustomHexButton(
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
                              child: CustomizerOpacityPresetButton(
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
          const CustomizerSectionHeader('APPEARANCE'),
          const SizedBox(height: 8),
          CustomizerSettingsCard(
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
                        return CustomizerColorSwatch(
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
            const CustomizerSectionHeader('QUIET FOCUS'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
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
                        CustomizerQuietCustomTriggerInput(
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
            const CustomizerSectionHeader('QUIET DISPLAY'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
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
                CustomizerToggleRow(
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
            const CustomizerSectionHeader('FOCUS PIN (AUTO-ADVANCE QUEUE)'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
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
                              labelWidget:
                                  CustomizerFocusTaskMenuItem(task: task),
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
            const CustomizerSectionHeader('TYPOGRAPHY'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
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
                          return CustomizerTimeNowFontButton(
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
            const CustomizerSectionHeader('SOURCE LIST'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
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
            const CustomizerSectionHeader('DISPLAY'),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                CustomizerToggleRow(
                  title: 'Compact density',
                  subtitle: 'Show more tasks in less space',
                  value: config.compactMode,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(compactMode: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
                  title: 'Due dates',
                  value: config.showDueDate,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showDueDate: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
                  title: 'Priority rings',
                  value: config.showPriority,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showPriority: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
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
          const CustomizerSectionHeader('SYNC INTERVAL'),
          const SizedBox(height: 8),
          CustomizerSettingsCard(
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
