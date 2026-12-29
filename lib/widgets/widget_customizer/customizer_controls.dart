import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../l10n/app_localizations.dart';
import '../../models/task_item_model.dart';
import '../../models/widget_config.dart';
import '../../theme/app_theme.dart';

class CustomizerColorSwatch extends StatelessWidget {
  const CustomizerColorSwatch({
    super.key,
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

class CustomizerAutoBgSwatch extends StatelessWidget {
  const CustomizerAutoBgSwatch({
    super.key,
    required this.selected,
    required this.onTap,
  });

  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    return Tooltip(
      message: l10n.widgetCustomAutoFollowTheme,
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

class CustomizerCustomHexButton extends StatelessWidget {
  const CustomizerCustomHexButton({
    super.key,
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
            LucideIcons.pipette,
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

class CustomizerOpacityPresetButton extends StatelessWidget {
  const CustomizerOpacityPresetButton({
    super.key,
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
    final shape = context.shape;
    final radius = shape.borderRadiusOf(shape.buttonRadius.clamp(2, 10));
    return Material(
      color: selected ? palette.textPrimary : palette.surfaceSubtle,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: radius,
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

class CustomizerTimeNowFontButton extends StatelessWidget {
  const CustomizerTimeNowFontButton({
    super.key,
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
    final shape = context.shape;
    final radius = shape.borderRadiusOf(shape.buttonRadius.clamp(2, 12));
    final fgColor = selected ? palette.surface : palette.textPrimary;
    final labelColor = selected
        ? palette.surface.withValues(alpha: 0.85)
        : palette.textSecondary;
    return Material(
      color: selected ? palette.textPrimary : palette.surfaceSubtle,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            borderRadius: radius,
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

class CustomizerFocusTaskMenuItem extends StatelessWidget {
  const CustomizerFocusTaskMenuItem({super.key, required this.task});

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
            child: Text(
              AppLocalizations.of(context).widgetCustomUrgentBadge,
              style: const TextStyle(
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

class CustomizerSectionHeader extends StatelessWidget {
  const CustomizerSectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(text, style: Theme.of(context).textTheme.labelSmall),
    );
  }
}

class CustomizerSettingsCard extends StatelessWidget {
  const CustomizerSettingsCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final shape = context.shape;
    return Container(
      decoration: shape.cardDecoration(
        palette,
        radiusOverride: shape.cardRadius.clamp(4, 18),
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

class CustomizerToggleRow extends StatelessWidget {
  const CustomizerToggleRow({
    super.key,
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

class CustomizerQuietCustomTriggerInput extends StatefulWidget {
  const CustomizerQuietCustomTriggerInput({
    super.key,
    required this.minutes,
    required this.onChanged,
  });

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  State<CustomizerQuietCustomTriggerInput> createState() =>
      _CustomizerQuietCustomTriggerInputState();
}

class _CustomizerQuietCustomTriggerInputState
    extends State<CustomizerQuietCustomTriggerInput> {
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
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              isDense: true,
              hintText: _useHours
                  ? l10n.widgetCustomHoursBeforeDue
                  : l10n.widgetCustomMinutesBeforeDue,
            ),
            onSubmitted: _emit,
            onChanged: _emit,
          ),
        ),
        const SizedBox(width: 10),
        SegmentedButton<bool>(
          segments: [
            ButtonSegment<bool>(
              value: false,
              label: Text(l10n.widgetCustomUnitMin),
            ),
            ButtonSegment<bool>(
              value: true,
              label: Text(l10n.widgetCustomUnitHr),
            ),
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
