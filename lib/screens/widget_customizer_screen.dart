import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../l10n/app_localizations.dart';
import '../models/widget_config.dart';
import '../providers/focus_controller.dart';
import '../providers/habits_controller.dart';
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
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<TasksController>();
    final habitsController = context.watch<HabitsController>();
    final focusController = context.read<FocusController>();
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
            tooltip: l10n.widgetCustomSyncTooltip,
            icon: const Icon(LucideIcons.refreshCw),
            onPressed: () async {
              await controller.pushCurrentToWidget();
              await habitsController.syncHabitsWidget();
              await focusController.syncFocusWidget();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.widgetCustomSynced)),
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
          if (kind == WidgetKind.focusTimer || kind == WidgetKind.dailyBrief)
            Selector<
                FocusController,
                ({
                  int todayFocusMinutes,
                  bool isRunning,
                  int remainingSeconds,
                  String? activeTaskTitle,
                })>(
              selector: (_, f) => (
                todayFocusMinutes: f.stats.todayFocusMinutes,
                isRunning: f.isRunning,
                remainingSeconds: kind == WidgetKind.focusTimer
                    ? f.remainingSeconds
                    : 0,
                activeTaskTitle: f.activeTaskTitle,
              ),
              builder: (context, _, __) => WidgetPreviewCard(
                kind: kind,
                listTitle: targetList?.title ?? l10n.widgetDefaultListTitle,
                tasks: controller.allTasks,
                config: config,
                focusListTitle: focusList?.title ?? targetList?.title,
                focusTask: controller.focusTask,
                focusQueueCount: controller.focusQueue.length,
                quietFocusEntry: controller.quietFocusTopEntry,
                quietFocusCategoryTitle: controller.quietFocusCategoryTitle,
                notes: context.watch<NotesController>().unlockedNotes,
                habitsController: habitsController,
                focusController: focusController,
              ),
            )
          else
            WidgetPreviewCard(
              kind: kind,
              listTitle: targetList?.title ?? l10n.widgetDefaultListTitle,
              tasks: controller.allTasks,
              config: config,
              focusListTitle: focusList?.title ?? targetList?.title,
              focusTask: controller.focusTask,
              focusQueueCount: controller.focusQueue.length,
              quietFocusEntry: controller.quietFocusTopEntry,
              quietFocusCategoryTitle: controller.quietFocusCategoryTitle,
              notes: context.watch<NotesController>().unlockedNotes,
              habitsController: habitsController,
              focusController: focusController,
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
                          ? l10n.widgetCustomPinPrompt(kind.title)
                          : l10n.widgetCustomPinFallback(kind.title),
                    ),
                  ),
                );
              },
              icon: const Icon(LucideIcons.smartphone, size: 18),
              label: Text(l10n.widgetCustomPinButton(kind.title)),
            ),
          ),
          const SizedBox(height: 24),
          CustomizerSectionHeader(l10n.widgetCustomBgSection),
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
                          l10n.widgetCustomBgColor,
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
                            l10n.widgetCustomBgAuto,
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
                          message: l10n.widgetCustomHexTooltip,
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
                          l10n.widgetCustomOpacity,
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
          CustomizerSectionHeader(l10n.widgetCustomAppearanceSection),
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
                          l10n.widgetCustomBaseTheme,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (config.backgroundColorHex != null)
                          Text(
                            l10n.widgetCustomAutoContrast,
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
                      l10n.widgetCustomAccentColor,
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
            CustomizerSectionHeader(l10n.widgetCustomQuietFocusSection),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.widgetCustomCategory,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: l10n.widgetCustomCategory,
                        value: lists.any(
                          (l) => l.id == config.quietFocusCategoryId,
                        )
                            ? config.quietFocusCategoryId
                            : null,
                        options: [
                          AppDropdownOption<String?>(
                            value: null,
                            label: l10n.widgetCustomAllCategories,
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
                        l10n.widgetCustomCountdownTrigger,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<QuietCountdownTrigger>(
                        sheetTitle: l10n.widgetCustomCountdownTrigger,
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
                        l10n.widgetCustomCountdownFormat,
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
            CustomizerSectionHeader(l10n.widgetCustomQuietDisplaySection),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.widgetCustomAlignment,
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
                        l10n.widgetCustomTypography,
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
                  title: l10n.widgetCustomShowCategoryTitle,
                  subtitle: l10n.widgetCustomShowCategorySubtitle,
                  value: config.quietShowCategoryLabel,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(quietShowCategoryLabel: value),
                  ),
                ),
              ],
            ),
          ] else if (kind == WidgetKind.focusTask) ...[
            const SizedBox(height: 22),
            CustomizerSectionHeader(l10n.widgetCustomFocusPinSection),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.widgetCustomListToMonitor,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: l10n.widgetCustomListToMonitor,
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
                        l10n.widgetCustomPinnedTaskLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: palette.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ModernDropdownField<String?>(
                        sheetTitle: l10n.widgetCustomPinnedTaskSheet,
                        value: validFocusTaskId,
                        options: [
                          AppDropdownOption<String?>(
                            value: null,
                            label: l10n.widgetCustomNoneSelected,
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
            CustomizerSectionHeader(l10n.widgetCustomTypographySection),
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
                            l10n.widgetCustomClockFont,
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
            CustomizerSectionHeader(l10n.widgetCustomSourceListSection),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: ModernDropdownField<String?>(
                    sheetTitle: l10n.widgetCustomSourceListSheet,
                    value: config.selectedTaskListId,
                    options: [
                      AppDropdownOption<String?>(
                        value: null,
                        label: l10n.widgetCustomFollowActiveList,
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
            CustomizerSectionHeader(l10n.widgetCustomDisplaySection),
            const SizedBox(height: 8),
            CustomizerSettingsCard(
              children: [
                CustomizerToggleRow(
                  title: l10n.widgetCustomCompactTitle,
                  subtitle: l10n.widgetCustomCompactSubtitle,
                  value: config.compactMode,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(compactMode: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
                  title: l10n.widgetCustomDueDates,
                  value: config.showDueDate,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showDueDate: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
                  title: l10n.widgetCustomPriorityRings,
                  value: config.showPriority,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showPriority: value),
                  ),
                ),
                Divider(color: palette.hairline),
                CustomizerToggleRow(
                  title: l10n.widgetCustomCompletedTasks,
                  value: config.showCompleted,
                  onChanged: (value) => controller.updateWidgetConfig(
                    config.copyWith(showCompleted: value),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 22),
          const CustomizerSectionHeader('Mascot'),
          const SizedBox(height: 8),
          CustomizerSettingsCard(
            children: [
              Builder(
                builder: (context) {
                  final themeHasMascot =
                      context.shape.preset.hasCharacterMascot;
                  final effectiveShowMascot =
                      config.resolveShowMascot(themeHasMascot);
                  return Column(
                    children: [
                      CustomizerToggleRow(
                        title: 'Show mascot on widget',
                        subtitle: config.showMascot == null
                            ? (themeHasMascot
                                ? 'On by default for this theme'
                                : 'Off by default for this theme')
                            : 'Overridden for this widget',
                        value: effectiveShowMascot,
                        onChanged: (value) => controller.updateWidgetConfig(
                          config.copyWith(showMascot: value),
                        ),
                      ),
                      if (effectiveShowMascot) ...[
                        Divider(color: palette.hairline),
                        CustomizerToggleRow(
                          title: 'Misa walking',
                          subtitle:
                              'Let Misa walk across this phone widget',
                          value: config.mascotWalkEnabled,
                          onChanged: (value) => controller.updateWidgetConfig(
                            config.copyWith(mascotWalkEnabled: value),
                          ),
                        ),
                      ],
                    ],
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 22),
          CustomizerSectionHeader(l10n.widgetCustomSyncIntervalSection),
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
